"""
Embedding service using Google Gemini's text-embedding-004 model.
Generates 768-dimensional vectors for semantic search.

Uses the same API key as the LLM provider (Gemini).
Handles batch embedding, query embedding, and model errors safely.
"""

import logging
from typing import List
from google import genai
from google.genai.types import EmbedContentConfig

from config import settings

logger = logging.getLogger("rag.embedding")


class EmbeddingError(Exception):
    """Raised when embedding generation fails."""
    pass


class EmbeddingService:
    """Wraps Gemini embedding API for consistent query and document embedding."""

    def __init__(self):
        self._initialized = False
        self._client = None

    def _ensure_initialized(self):
        if self._initialized:
            return
        if not settings.GEMINI_API_KEY:
            raise EmbeddingError(
                "GEMINI_API_KEY is not configured. "
                "Add it to backend/.env (get a free key from aistudio.google.com/apikey)"
            )
        self._client = genai.Client(api_key=settings.GEMINI_API_KEY)
        self._initialized = True
        logger.info(
            "EmbeddingService initialized: model=%s, dims=%d",
            settings.EMBEDDING_MODEL, settings.EMBEDDING_DIMENSIONS,
        )

    def _embed(self, text: str, task_type: str) -> List[float]:
        self._ensure_initialized()
        try:
            response = self._client.models.embed_content(
                model=settings.EMBEDDING_MODEL,
                contents=text.strip(),
                config=EmbedContentConfig(
                    task_type=task_type,
                    output_dimensionality=settings.EMBEDDING_DIMENSIONS,
                ),
            )
            return response.embeddings[0].values
        except Exception as e:
            logger.error("Embedding generation failed: %s", type(e).__name__)
            raise EmbeddingError(f"Embedding API error: {e}") from e

    def embed_text(self, text: str) -> List[float]:
        """Embed a single text string. Raises EmbeddingError on failure."""
        if not text or not text.strip():
            raise EmbeddingError("Cannot embed empty text")
        return self._embed(text, task_type="RETRIEVAL_DOCUMENT")

    def embed_query(self, query: str) -> List[float]:
        """Embed a user query for semantic search (uses retrieval_query task type)."""
        if not query or not query.strip():
            raise EmbeddingError("Cannot embed empty query")
        return self._embed(query, task_type="RETRIEVAL_QUERY")

    def embed_batch(self, texts: List[str]) -> List[List[float]]:
        """
        Embed multiple texts sequentially. Each text is embedded independently.
        Returns a list of embedding vectors in the same order as input.
        """
        self._ensure_initialized()
        embeddings: List[List[float]] = []
        for i, text in enumerate(texts):
            if not text or not text.strip():
                embeddings.append([])
                continue
            try:
                embeddings.append(self._embed(text, task_type="RETRIEVAL_DOCUMENT"))
            except Exception as e:
                logger.error(
                    "Batch embedding failed at index %d: %s", i, type(e).__name__
                )
                raise EmbeddingError(f"Batch embedding error at index {i}: {e}") from e
        return embeddings


# Singleton
embedding_service = EmbeddingService()
