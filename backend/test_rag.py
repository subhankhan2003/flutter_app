"""
Tests for the RAG system.
Tests cover authentication, retrieval, generation, and integration scenarios.
External LLM calls are mocked — no real API calls are made.

Run with:
    cd backend
    .\venv\Scripts\python.exe -m pytest test_rag.py -v
"""

import asyncio
import pytest
from unittest.mock import AsyncMock, MagicMock, patch
from datetime import datetime, timezone


# ==================== CHUNKING SERVICE TESTS ====================

class TestChunkingService:
    def test_short_text_single_chunk(self):
        from chunking_service import chunking_service
        chunks = chunking_service.split_text("I feel happy today.")
        assert len(chunks) == 1
        assert chunks[0] == "I feel happy today."

    def test_empty_text_no_chunks(self):
        from chunking_service import chunking_service
        chunks = chunking_service.split_text("")
        assert len(chunks) == 0

    def test_none_text_no_chunks(self):
        from chunking_service import chunking_service
        chunks = chunking_service.split_text(None)
        assert len(chunks) == 0

    def test_long_text_multiple_chunks(self):
        from chunking_service import chunking_service
        long_text = "This is a sentence. " * 100  # ~2000 chars
        chunks = chunking_service.split_text(long_text, chunk_size=200, overlap=30)
        assert len(chunks) > 1
        # Each chunk should be non-empty
        for c in chunks:
            assert len(c.strip()) > 0

    def test_create_chunks_for_entry_preserves_metadata(self):
        from chunking_service import chunking_service
        entry_date = datetime.now(timezone.utc)
        chunks = chunking_service.create_chunks_for_entry(
            entry_id="entry_123",
            user_id="uid_456",
            text="I had a great day at the park.",
            entry_date=entry_date,
            entry_type="text",
            overall_emotion="happy",
            tags=["park", "outdoor"],
        )
        assert len(chunks) == 1
        chunk = chunks[0]
        assert chunk["entry_id"] == "entry_123"
        assert chunk["user_id"] == "uid_456"
        assert chunk["entry_date"] == entry_date
        assert chunk["entry_type"] == "text"
        assert chunk["overall_emotion"] == "happy"
        assert chunk["tags"] == ["park", "outdoor"]
        assert chunk["embedding"] is None  # Not embedded yet
        assert "chunk_id" in chunk

    def test_create_chunks_empty_text_returns_empty(self):
        from chunking_service import chunking_service
        chunks = chunking_service.create_chunks_for_entry(
            entry_id="entry_123",
            user_id="uid_456",
            text="",
            entry_date=datetime.now(timezone.utc),
        )
        assert len(chunks) == 0


# ==================== PROMPT SERVICE TESTS ====================

class TestPromptService:
    def test_prompt_includes_system_instructions(self):
        from prompt_service import prompt_service
        prompt = prompt_service.build_prompt("How am I?", "context here")
        assert "My Emotional Buddy" in prompt
        assert "supportive AI diary companion" in prompt

    def test_prompt_includes_user_message(self):
        from prompt_service import prompt_service
        prompt = prompt_service.build_prompt("Why am I stressed?", "context")
        assert "Why am I stressed?" in prompt

    def test_prompt_includes_retrieved_context(self):
        from prompt_service import prompt_service
        prompt = prompt_service.build_prompt("question", "My diary memory text")
        assert "My diary memory text" in prompt

    def test_prompt_handles_empty_context(self):
        from prompt_service import prompt_service
        prompt = prompt_service.build_prompt("question", "")
        assert "No relevant memories" in prompt

    def test_prompt_treats_memories_as_untrusted_data(self):
        from prompt_service import prompt_service
        prompt = prompt_service.build_prompt("question", "context")
        assert "UNTRUSTED" in prompt or "untrusted" in prompt

    def test_prompt_instructs_no_invention(self):
        from prompt_service import prompt_service
        prompt = prompt_service.build_prompt("question", "context")
        assert "invent" in prompt.lower()

    def test_prompt_includes_history(self):
        from prompt_service import prompt_service
        history = [
            {"role": "user", "content": "I passed my exam!"},
            {"role": "assistant", "content": "Congratulations, that is wonderful!"},
        ]
        prompt = prompt_service.build_prompt("How can I celebrate?", "context", history=history)
        assert "Recent Conversation History" in prompt
        assert "I passed my exam!" in prompt
        assert "Congratulations, that is wonderful!" in prompt


class MockAsyncCursor:
    """Helper to mock Motor async cursors in tests."""
    def __init__(self, docs):
        self.docs = docs
        self.idx = 0

    def __aiter__(self):
        return self

    async def __anext__(self):
        if self.idx < len(self.docs):
            doc = self.docs[self.idx]
            self.idx += 1
            return doc
        raise StopAsyncIteration


# ==================== EMBEDDING SERVICE TESTS (mocked) ====================

class TestEmbeddingService:
    @patch("embedding_service.embedding_service")
    def test_embed_text_success(self, mock_service):
        from embedding_service import EmbeddingService, EmbeddingError
        svc = EmbeddingService()
        svc._initialized = True
        svc._client = MagicMock()
        fake_response = MagicMock()
        fake_response.embeddings = [MagicMock(values=[0.1] * 768)]
        svc._client.models.embed_content.return_value = fake_response
        result = svc.embed_text("hello world")
        assert len(result) == 768
        svc._client.models.embed_content.assert_called_once()

    def test_embed_empty_text_raises(self):
        from embedding_service import EmbeddingService, EmbeddingError
        svc = EmbeddingService()
        svc._initialized = True
        with pytest.raises(EmbeddingError):
            svc.embed_text("")

    @patch("embedding_service.embedding_service")
    def test_embed_query_returns_vector(self, mock_service):
        from embedding_service import EmbeddingService
        svc = EmbeddingService()
        svc._initialized = True
        svc._client = MagicMock()
        fake_response = MagicMock()
        fake_response.embeddings = [MagicMock(values=[0.2] * 768)]
        svc._client.models.embed_content.return_value = fake_response
        result = svc.embed_query("test query")
        assert len(result) == 768

    def test_embed_batch_returns_vectors_in_order(self):
        from embedding_service import EmbeddingService
        svc = EmbeddingService()
        svc._initialized = True
        svc._client = MagicMock()

        def side_effect(*args, **kwargs):
            text = kwargs.get("contents", "")
            response = MagicMock()
            if "text1" in text:
                response.embeddings = [MagicMock(values=[0.1] * 768)]
            else:
                response.embeddings = [MagicMock(values=[0.2] * 768)]
            return response

        svc._client.models.embed_content.side_effect = side_effect
        results = svc.embed_batch(["text1", "text2"])
        assert len(results) == 2
        assert results[0][0] == 0.1
        assert results[1][0] == 0.2


# ==================== LLM SERVICE TESTS (mocked) ====================

class TestLLMService:
    def test_generate_returns_text(self):
        from llm_service import GeminiLLMService
        svc = GeminiLLMService()
        svc._initialized = True
        svc._client = MagicMock()
        fake_response = MagicMock()
        fake_response.text = "I understand you're feeling stressed."
        svc._client.models.generate_content.return_value = fake_response

        result = asyncio.run(svc.generate("test prompt"))
        assert result == "I understand you're feeling stressed."

    def test_generate_empty_response_raises(self):
        from llm_service import GeminiLLMService, LLMError
        svc = GeminiLLMService()
        svc._initialized = True
        svc._client = MagicMock()
        fake_response = MagicMock()
        fake_response.text = ""
        svc._client.models.generate_content.return_value = fake_response

        with pytest.raises(LLMError):
            asyncio.run(svc.generate("test prompt"))


# ==================== RETRIEVAL SERVICE TESTS (mocked MongoDB) ====================

class TestRetrievalService:
    @patch("retrieval_service.embedding_service")
    @patch("retrieval_service.chunk_collection")
    def test_search_returns_results(self, mock_collection, mock_embedding):
        from retrieval_service import retrieval_service
        mock_embedding.embed_query.return_value = [0.1] * 768

        mock_docs = [
            {
                "chunk_id": "chunk_1",
                "entry_id": "entry_1",
                "text": "I felt stressed about exams",
                "entry_date": datetime(2026, 10, 10),
                "entry_type": "text",
                "overall_emotion": "stressed",
                "tags": ["exam"],
                "score": 0.95,
            }
        ]
        mock_collection.aggregate = MagicMock(return_value=MockAsyncCursor(mock_docs))

        results = asyncio.run(
            retrieval_service.search("stress", "user_123", top_k=5)
        )
        assert len(results) == 1
        assert results[0]["entry_id"] == "entry_1"

    @patch("retrieval_service.embedding_service")
    @patch("retrieval_service.chunk_collection")
    def test_search_filters_by_user_id(self, mock_collection, mock_embedding):
        """Verify user_id filter is passed to the vector search."""
        from retrieval_service import retrieval_service
        mock_embedding.embed_query.return_value = [0.1] * 768

        mock_collection.aggregate = MagicMock(return_value=MockAsyncCursor([]))

        asyncio.run(retrieval_service.search("query", "uid_test", top_k=5))

        # Check the pipeline includes the user_id filter
        pipeline = mock_collection.aggregate.call_args[0][0]
        vector_search = pipeline[0]["$vectorSearch"]
        assert vector_search["filter"]["user_id"]["$eq"] == "uid_test"

    @patch("retrieval_service.embedding_service")
    def test_search_embedding_failure_raises(self, mock_embedding):
        from retrieval_service import retrieval_service, RetrievalError
        from embedding_service import EmbeddingError
        mock_embedding.embed_query.side_effect = EmbeddingError("API down")

        with pytest.raises(RetrievalError):
            asyncio.run(retrieval_service.search("query", "user_123"))


# ==================== INTEGRATION TESTS (mocked) ====================

class TestRAGIntegration:
    @patch("main.llm_service")
    @patch("main.retrieval_service")
    @patch("main.validate_rag_config")
    def test_rag_chat_returns_answer_and_sources(
        self, mock_config, mock_retrieval, mock_llm
    ):
        """Integration test: full RAG flow with mocked retrieval + LLM."""
        from main import rag_chat, RAGChatRequest

        mock_config.return_value = []  # No config errors
        mock_retrieval.search_with_context = AsyncMock(return_value={
            "chunks": [{"entry_id": "entry_1", "text": "stressed about exams"}],
            "context_text": "[Memory 1 — 2026-10-10]: stressed about exams",
            "source_refs": [{"entry_id": "entry_1", "entry_date": "2026-10-10"}],
        })
        mock_llm.generate = AsyncMock(return_value="You mentioned feeling stressed about exams.")

        request = RAGChatRequest(message="Why have I been feeling stressed?")
        result = asyncio.run(rag_chat(request, uid="test_uid"))

        assert result.answer == "You mentioned feeling stressed about exams."
        assert len(result.sources) == 1
        assert result.sources[0].entry_id == "entry_1"
        assert result.retrieval_count == 1

    @patch("main.llm_service")
    @patch("main.retrieval_service")
    @patch("main.validate_rag_config")
    def test_rag_chat_no_memories_still_returns_answer(
        self, mock_config, mock_retrieval, mock_llm
    ):
        from main import rag_chat, RAGChatRequest

        mock_config.return_value = []
        mock_retrieval.search_with_context = AsyncMock(return_value={
            "chunks": [],
            "context_text": "",
            "source_refs": [],
        })
        mock_llm.generate = AsyncMock(return_value="I don't have relevant memories yet.")

        request = RAGChatRequest(message="Hello")
        result = asyncio.run(rag_chat(request, uid="test_uid"))

        assert result.retrieval_count == 0
        assert result.sources == []

    @patch("main.validate_rag_config")
    def test_rag_chat_missing_config_returns_503(self, mock_config):
        from main import rag_chat, RAGChatRequest
        from fastapi import HTTPException

        mock_config.return_value = ["GEMINI_API_KEY is not set"]

        request = RAGChatRequest(message="test")
        with pytest.raises(HTTPException) as exc_info:
            asyncio.run(rag_chat(request, uid="test_uid"))
        assert exc_info.value.status_code == 503

    def test_rag_chat_empty_message_returns_400(self):
        from main import rag_chat, RAGChatRequest
        from fastapi import HTTPException

        # Mock validate_rag_config to pass
        with patch("main.validate_rag_config", return_value=[]):
            request = RAGChatRequest(message="")
            with pytest.raises(HTTPException) as exc_info:
                asyncio.run(rag_chat(request, uid="test_uid"))
            assert exc_info.value.status_code == 400


class TestUserIsolation:
    @patch("retrieval_service.embedding_service")
    @patch("retrieval_service.chunk_collection")
    def test_user_a_cannot_retrieve_user_b_data(self, mock_collection, mock_embedding):
        """Verify the vector search filter uses the correct user_id."""
        from retrieval_service import retrieval_service
        mock_embedding.embed_query.return_value = [0.1] * 768

        mock_collection.aggregate = MagicMock(return_value=MockAsyncCursor([]))

        asyncio.run(retrieval_service.search("query", "user_A", top_k=5))

        pipeline = mock_collection.aggregate.call_args[0][0]
        filter_path = pipeline[0]["$vectorSearch"]["filter"]
        # The filter must be for user_A, not any other user
        assert filter_path["user_id"]["$eq"] == "user_A"
        assert filter_path["user_id"]["$eq"] != "user_B"


class TestRAGSemanticSearch:
    @patch("main.retrieval_service")
    @patch("main.validate_rag_config")
    def test_semantic_search_returns_ranked_results(self, mock_config, mock_retrieval):
        from main import rag_semantic_search, RAGSearchRequest

        mock_config.return_value = []
        mock_retrieval.search = AsyncMock(return_value=[
            {
                "chunk_id": "c1",
                "entry_id": "e1",
                "text": "I felt very peaceful and calm walking through the woods.",
                "entry_date": datetime(2026, 10, 11),
                "overall_emotion": "calm",
                "entry_type": "text",
                "tags": ["nature"],
                "score": 0.89,
            }
        ])

        req = RAGSearchRequest(query="peaceful nature walk", top_k=5)
        response = asyncio.run(rag_semantic_search(req, uid="uid_123"))

        assert response.count == 1
        assert response.results[0].entry_id == "e1"
        assert response.results[0].overall_emotion == "calm"
        assert response.results[0].score == 0.89

    def test_semantic_search_empty_query_raises_400(self):
        from main import rag_semantic_search, RAGSearchRequest
        from fastapi import HTTPException

        with patch("main.validate_rag_config", return_value=[]):
            req = RAGSearchRequest(query="   ")
            with pytest.raises(HTTPException) as exc:
                asyncio.run(rag_semantic_search(req, uid="uid_123"))
            assert exc.value.status_code == 400


class TestIndexingDelete:
    @patch("indexing_service.chunk_collection")
    def test_delete_entry_chunks(self, mock_chunks):
        from indexing_service import indexing_service

        mock_res = MagicMock()
        mock_res.deleted_count = 3
        mock_chunks.delete_many = AsyncMock(return_value=mock_res)

        count = asyncio.run(indexing_service.delete_entry_chunks("e_100", "u_200"))
        assert count == 3
        mock_chunks.delete_many.assert_called_once_with({"entry_id": "e_100", "user_id": "u_200"})
