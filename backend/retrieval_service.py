"""
Retrieval service using MongoDB Atlas Vector Search.
Performs semantic search over the diary_chunks collection,
restricted to the authenticated user's data.
"""

import logging
from typing import List, Optional
from datetime import datetime

from database import chunk_collection
from config import settings
from embedding_service import embedding_service, EmbeddingError

logger = logging.getLogger("rag.retrieval")


class RetrievalError(Exception):
    """Raised when vector search fails."""
    pass


class RetrievalService:
    """Semantic retrieval of diary chunks via MongoDB Atlas Vector Search."""

    def __init__(self):
        self._index_name = settings.VECTOR_INDEX_NAME
        self._search_path = settings.VECTOR_SEARCH_PATH
        self._filter_path = settings.VECTOR_SEARCH_FILTER_PATH

    async def search(
        self,
        query: str,
        user_id: str,
        top_k: int = None,
    ) -> List[dict]:
        """
        Search for semantically similar diary chunks for the given user.

        Returns a list of dicts with keys:
          - chunk_id, entry_id, text, entry_date, entry_type,
            overall_emotion, tags, score
        """
        top_k = top_k or settings.RAG_TOP_K

        # Step 1: Embed the query
        try:
            query_embedding = embedding_service.embed_query(query)
        except EmbeddingError as e:
            raise RetrievalError(f"Failed to embed query: {e}") from e

        # Step 2: Build the $vectorSearch aggregation pipeline
        # Filter by user_id inside the vector search itself (not post-filter)
        # to ensure user data isolation at the retrieval level.
        pipeline = [
            {
                "$vectorSearch": {
                    "index": self._index_name,
                    "path": self._search_path,
                    "queryVector": query_embedding,
                    "numCandidates": max(top_k * 10, 50),
                    "limit": top_k,
                    "filter": {
                        self._filter_path: {"$eq": user_id}
                    },
                }
            },
            {
                "$project": {
                    "_id": 0,
                    "chunk_id": 1,
                    "entry_id": 1,
                    "text": 1,
                    "entry_date": 1,
                    "entry_type": 1,
                    "overall_emotion": 1,
                    "tags": 1,
                    "score": {"$meta": "vectorSearchScore"},
                }
            },
        ]

        try:
            results = []
            async for doc in chunk_collection.aggregate(pipeline):
                # Parse entry_date if it's a datetime
                entry_date = doc.get("entry_date")
                results.append(doc)
            logger.info(
                "Vector search for user %s: query='%s...', retrieved %d chunks",
                user_id[:8] + "...", query[:30], len(results),
            )
            return results
        except Exception as e:
            error_str = str(e).lower()
            if "index" in error_str and (
                "not found" in error_str or "does not exist" in error_str
            ):
                raise RetrievalError(
                    f"Vector search index '{self._index_name}' not found. "
                    f"Please create it in MongoDB Atlas (see setup instructions)."
                ) from e
            logger.error("Vector search failed: %s", type(e).__name__)
            raise RetrievalError(f"Vector search error: {e}") from e

    async def search_with_context(
        self,
        query: str,
        user_id: str,
        top_k: int = None,
        max_context_chars: int = None,
    ) -> dict:
        """
        Search and return both the raw chunks and a formatted context string
        for the LLM prompt. Handles deduplication of near-identical passages.
        """
        results = await self.search(query, user_id, top_k)

        if not results:
            return {
                "chunks": [],
                "context_text": "",
                "source_refs": [],
            }

        # Deduplicate by entry_id (keep highest scoring chunk per entry)
        seen_entries = {}
        for chunk in results:
            eid = chunk.get("entry_id")
            if eid not in seen_entries:
                seen_entries[eid] = chunk

        deduped = list(seen_entries.values())
        max_context_chars = max_context_chars or settings.RAG_MAX_CONTEXT_CHARS

        # Build context text with source references
        context_parts = []
        source_refs = []
        total_chars = 0
        for i, chunk in enumerate(deduped, 1):
            text = chunk.get("text", "")
            entry_date = chunk.get("entry_date")
            entry_id = chunk.get("entry_id")
            overall_emotion = chunk.get("overall_emotion") or "neutral"
            entry_type = chunk.get("entry_type") or "text"

            # Format date for the prompt
            if isinstance(entry_date, datetime):
                date_str = entry_date.strftime("%Y-%m-%d")
            elif isinstance(entry_date, str):
                date_str = entry_date[:10]
            else:
                date_str = "unknown date"

            part = f"[Memory {i} — {date_str} (Emotion: {overall_emotion}, Type: {entry_type})]: {text}"
            if total_chars + len(part) > max_context_chars:
                break
            context_parts.append(part)
            source_refs.append({
                "entry_id": entry_id,
                "entry_date": date_str,
                "overall_emotion": overall_emotion,
            })
            total_chars += len(part)

        return {
            "chunks": deduped[:len(context_parts)],
            "context_text": "\n\n".join(context_parts),
            "source_refs": source_refs,
        }


# Singleton
retrieval_service = RetrievalService()
