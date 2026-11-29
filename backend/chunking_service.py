"""
Text chunking service for RAG retrieval.
Splits long diary entries into meaningful chunks with configurable size and overlap.
Short, self-contained entries remain a single chunk.
"""

import logging
from typing import List, Optional
from datetime import datetime, timezone
import uuid

from config import settings

logger = logging.getLogger("rag.chunking")


class ChunkingService:
    """Splits text into retrieval-friendly chunks."""

    def split_text(self, text: str, chunk_size: int = None, overlap: int = None) -> List[str]:
        """
        Split text into overlapping chunks.
        - If text is shorter than chunk_size, it's returned as a single chunk.
        - Splits at sentence boundaries where possible to preserve meaning.
        """
        if not text or not text.strip():
            return []

        chunk_size = chunk_size or settings.RAG_CHUNK_SIZE
        overlap = overlap or settings.RAG_CHUNK_OVERLAP
        text = text.strip()

        if len(text) <= chunk_size:
            return [text]

        chunks = []
        start = 0
        while start < len(text):
            end = start + chunk_size
            # Try to find a sentence boundary near the end
            if end < len(text):
                # Look for . ! ? in the last 20% of the chunk
                search_start = start + int(chunk_size * 0.8)
                for i in range(end, search_start, -1):
                    if i < len(text) and text[i - 1] in ".!?\n":
                        end = i
                        break
            chunk = text[start:end].strip()
            if chunk:
                chunks.append(chunk)
            start = end - overlap
            if start >= len(text):
                break
        return chunks

    def create_chunks_for_entry(
        self,
        entry_id: str,
        user_id: str,
        text: str,
        entry_date,
        entry_type: str = "text",
        overall_emotion: str = "neutral",
        tags: Optional[List[str]] = None,
    ) -> List[dict]:
        """
        Create chunk documents for a diary entry, ready for insertion into diary_chunks.
        Does NOT include embeddings — those are generated separately by the indexing service.
        """
        if not text or not text.strip():
            return []

        text_pieces = self.split_text(text)
        tags = tags or []
        chunks = []
        for piece in text_pieces:
            chunk_doc = {
                "chunk_id": f"chunk_{uuid.uuid4().hex[:16]}",
                "user_id": user_id,
                "entry_id": entry_id,
                "text": piece,
                "embedding": None,  # Filled by indexing service
                "entry_date": entry_date,
                "entry_type": entry_type,
                "overall_emotion": overall_emotion,
                "tags": tags,
                "embedding_model": settings.EMBEDDING_MODEL,
                "created_at": datetime.now(timezone.utc),
            }
            chunks.append(chunk_doc)
        return chunks


# Singleton
chunking_service = ChunkingService()
