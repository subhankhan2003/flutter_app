"""
Centralized configuration for the RAG system.
All values are read from environment variables with sensible defaults.
Never hardcode secrets, API keys, or model dimensions here.
"""

import os
from dotenv import load_dotenv

# Safe if .env is missing (Render uses dashboard env vars instead).
load_dotenv()


class Settings:
    # --- Existing ---
    MONGO_URI: str = os.getenv("MONGO_URI", "")
    DB_NAME: str = os.getenv("DB_NAME", "MyEmotionalBuddy")
    MOCK_AUTH: bool = os.getenv("MOCK_AUTH", "false").lower() == "true"

    # --- Gemini API ---
    # Get a free key from https://aistudio.google.com/apikey
    GEMINI_API_KEY: str = os.getenv("GEMINI_API_KEY", "")

    # --- Embedding ---
    EMBEDDING_MODEL: str = os.getenv("EMBEDDING_MODEL", "gemini-embedding-001")
    EMBEDDING_DIMENSIONS: int = int(os.getenv("EMBEDDING_DIMENSIONS", "768"))

    # --- LLM ---
    LLM_PROVIDER: str = os.getenv("LLM_PROVIDER", "gemini")
    LLM_MODEL: str = os.getenv("LLM_MODEL", "gemini-2.5-flash")
    LLM_TIMEOUT_SECONDS: int = int(os.getenv("LLM_TIMEOUT_SECONDS", "30"))

    # --- RAG ---
    RAG_TOP_K: int = int(os.getenv("RAG_TOP_K", "5"))
    RAG_CHUNK_SIZE: int = int(os.getenv("RAG_CHUNK_SIZE", "500"))
    RAG_CHUNK_OVERLAP: int = int(os.getenv("RAG_CHUNK_OVERLAP", "50"))
    RAG_MAX_CONTEXT_CHARS: int = int(os.getenv("RAG_MAX_CONTEXT_CHARS", "3000"))

    # --- Vector Search Index ---
    VECTOR_INDEX_NAME: str = os.getenv("VECTOR_INDEX_NAME", "diary_vector_index")
    VECTOR_SEARCH_PATH: str = os.getenv("VECTOR_SEARCH_PATH", "embedding")
    VECTOR_SEARCH_FILTER_PATH: str = os.getenv("VECTOR_SEARCH_FILTER_PATH", "user_id")


settings = Settings()


def validate_rag_config() -> list[str]:
    """Returns a list of missing-required-config error messages. Empty = OK."""
    errors = []
    if not settings.GEMINI_API_KEY:
        errors.append(
            "GEMINI_API_KEY is not set. Get a free key from "
            "https://aistudio.google.com/apikey and add it to backend/.env"
        )
    return errors
