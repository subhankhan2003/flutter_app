"""
Indexing service: creates diary chunks and embeddings from diary entries.
- Indexes new entries automatically (called after entry creation)
- Provides a retry mechanism for failed embeddings
- Tracks which entries have been indexed to avoid duplicates
- Handles empty text, missing values, and unsupported entry types safely
"""

import logging
from typing import Optional
from datetime import datetime

from database import entry_collection, chunk_collection
from config import settings
from embedding_service import embedding_service, EmbeddingError
from chunking_service import chunking_service

logger = logging.getLogger("rag.indexing")


class IndexingError(Exception):
    """Raised when indexing fails."""
    pass


class IndexingService:
    """Manages the lifecycle of diary chunks and their embeddings."""

    async def index_entry(
        self,
        entry_id: str,
        user_id: str,
        text: Optional[str],
        entry_date,
        entry_type: str = "text",
        overall_emotion: str = "neutral",
        tags: Optional[list] = None,
    ) -> int:
        """
        Index a single diary entry: create chunks + embeddings.
        Returns the number of chunks created.
        Skips entries with no searchable text.
        Handles duplicate-indexing attempts by cleaning up old chunks first.
        """
        if not text or not text.strip():
            logger.info("Skipping entry %s: no textContent", entry_id)
            return 0

        # Remove any existing chunks for this entry (re-indexing case)
        await chunk_collection.delete_many({"entry_id": entry_id})

        # Step 1: Create chunks
        chunks = chunking_service.create_chunks_for_entry(
            entry_id=entry_id,
            user_id=user_id,
            text=text,
            entry_date=entry_date,
            entry_type=entry_type,
            overall_emotion=overall_emotion,
            tags=tags or [],
        )

        if not chunks:
            logger.info("No chunks created for entry %s", entry_id)
            return 0

        # Step 2: Generate embeddings for each chunk
        chunk_texts = [c["text"] for c in chunks]
        try:
            embeddings = embedding_service.embed_batch(chunk_texts)
        except EmbeddingError as e:
            # Save chunks WITHOUT embeddings so they can be retried later.
            # The chunks are still useful for future re-embedding.
            logger.error(
                "Embedding failed for entry %s, saving chunks without embeddings: %s",
                entry_id, type(e).__name__,
            )
            for c in chunks:
                c["embedding"] = None
                c["embedding_error"] = str(e)[:200]
                c["indexed"] = False
            await chunk_collection.insert_many(chunks)
            raise IndexingError(f"Embedding generation failed: {e}") from e

        # Step 3: Attach embeddings and save
        for i, chunk in enumerate(chunks):
            if i < len(embeddings) and embeddings[i]:
                chunk["embedding"] = embeddings[i]
                chunk["indexed"] = True
                chunk["embedding_error"] = None
            else:
                chunk["indexed"] = False
                chunk["embedding_error"] = "Empty embedding result"

        await chunk_collection.insert_many(chunks)
        logger.info(
            "Indexed entry %s: %d chunks created with embeddings",
            entry_id, len(chunks),
        )
        return len(chunks)

    async def retry_unindexed_chunks(self, user_id: Optional[str] = None) -> int:
        """
        Retry embedding generation for chunks that failed previously.
        Returns the number of chunks successfully re-embedded.
        """
        query = {"indexed": False}
        if user_id:
            query["user_id"] = user_id

        cursor = chunk_collection.find(query)
        retried = 0
        async for chunk in cursor:
            try:
                text = chunk.get("text", "")
                if not text.strip():
                    continue
                embedding = embedding_service.embed_text(text)
                await chunk_collection.update_one(
                    {"chunk_id": chunk["chunk_id"]},
                    {
                        "$set": {
                            "embedding": embedding,
                            "indexed": True,
                            "embedding_error": None,
                        }
                    },
                )
                retried += 1
            except EmbeddingError as e:
                logger.error(
                    "Retry failed for chunk %s: %s",
                    chunk.get("chunk_id", "?"), type(e).__name__,
                )
                continue
    async def delete_entry_chunks(self, entry_id: str, user_id: str) -> int:
        """
        Delete all chunks for a diary entry.
        Maintains vector index consistency when a user deletes a diary entry.
        """
        result = await chunk_collection.delete_many({
            "entry_id": entry_id,
            "user_id": user_id,
        })
        logger.info(
            "Deleted %d chunks for entry %s (user %s)",
            result.deleted_count, entry_id, user_id[:8],
        )
        return result.deleted_count

    async def is_entry_indexed(self, entry_id: str) -> bool:
        """Check if an entry already has indexed chunks with embeddings."""
        count = await chunk_collection.count_documents({
            "entry_id": entry_id,
            "indexed": True,
        })
        return count > 0

    async def index_all_entries(
        self,
        user_id: Optional[str] = None,
        dry_run: bool = False,
        force_reindex: bool = False,
    ) -> dict:
        """
        Backfill indexing for existing diary entries.
        Processes entries in batches, skipping already-indexed ones.
        Returns a summary dict.
        """
        query = {}
        if user_id:
            query["userID"] = user_id

        total_entries = 0
        indexed = 0
        skipped = 0
        failed = 0

        cursor = entry_collection.find(query).sort("entryDate", 1)
        async for doc in cursor:
            total_entries += 1
            entry_id = doc.get("entryID", "")
            text = doc.get("textContent", "")
            uid = doc.get("userID", "")
            entry_date = doc.get("entryDate")
            entry_type = doc.get("entryType", "text")
            emotion = doc.get("overallEmotion", "neutral")
            tags = doc.get("tags", [])

            if not text or not text.strip():
                skipped += 1
                continue

            if not force_reindex and await self.is_entry_indexed(entry_id):
                skipped += 1
                continue

            if dry_run:
                indexed += 1
                continue

            try:
                count = await self.index_entry(
                    entry_id=entry_id,
                    user_id=uid,
                    text=text,
                    entry_date=entry_date,
                    entry_type=entry_type,
                    overall_emotion=emotion,
                    tags=tags,
                )
                if count > 0:
                    indexed += 1
            except (IndexingError, EmbeddingError) as e:
                failed += 1
                logger.error(
                    "Failed to index entry %s: %s",
                    entry_id, type(e).__name__,
                )

        result = {
            "total_entries": total_entries,
            "indexed": indexed,
            "skipped": skipped,
            "failed": failed,
            "dry_run": dry_run,
        }
        logger.info("Indexing summary: %s", result)
        return result


# Singleton
indexing_service = IndexingService()
