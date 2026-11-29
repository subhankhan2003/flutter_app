"""
LLM provider abstraction using Google Gemini.
Generates empathetic, context-aware responses using the RAG prompt.
Designed so the provider can be swapped without changing retrieval or API routes.
"""

import logging
from typing import Optional
from google import genai

from config import settings

logger = logging.getLogger("rag.llm")


class LLMError(Exception):
    """Raised when LLM generation fails."""
    pass


class GeminiLLMService:
    """LLM provider using Google Gemini API."""

    def __init__(self):
        self._initialized = False
        self._client = None

    def _ensure_initialized(self):
        if self._initialized:
            return
        if not settings.GEMINI_API_KEY:
            raise LLMError(
                "GEMINI_API_KEY is not configured. "
                "Add it to backend/.env (get a free key from aistudio.google.com/apikey)"
            )
        self._client = genai.Client(api_key=settings.GEMINI_API_KEY)
        self._initialized = True
        logger.info("LLMService initialized: model=%s", settings.LLM_MODEL)

    async def generate(self, prompt: str) -> str:
        """
        Generate a response from the LLM given the full prompt.
        Handles timeouts and provider errors safely.
        Returns the generated text.
        """
        self._ensure_initialized()

        try:
            import asyncio
            response = await asyncio.wait_for(
                self._generate_sync(prompt),
                timeout=settings.LLM_TIMEOUT_SECONDS,
            )
            return response
        except asyncio.TimeoutError:
            raise LLMError(
                f"LLM timed out after {settings.LLM_TIMEOUT_SECONDS}s"
            )
        except Exception as e:
            error_str = str(e).lower()
            if "api_key" in error_str or "permission" in error_str:
                raise LLMError("LLM API key error. Check GEMINI_API_KEY in .env") from e
            raise LLMError(f"LLM generation error: {e}") from e

    async def _generate_sync(self, prompt: str) -> str:
        """Synchronous Gemini generation call."""
        try:
            response = self._client.models.generate_content(
                model=settings.LLM_MODEL,
                contents=prompt,
                config={
                    "temperature": 0.7,
                    "top_p": 0.95,
                    "max_output_tokens": 1024,
                },
            )
            text = response.text
            if not text:
                raise LLMError("LLM returned empty response")
            return text
        except LLMError:
            raise
        except Exception as e:
            raise LLMError(f"Gemini API error: {e}") from e


# Singleton
llm_service = GeminiLLMService()
