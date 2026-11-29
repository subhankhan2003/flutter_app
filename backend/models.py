from pydantic import BaseModel, Field, ConfigDict
from typing import Optional, List
from datetime import datetime


class UserSchema(BaseModel):
    userID: str
    name: str
    email: str
    passwordHash: Optional[str] = None  # Optional: Firebase handles auth
    dateOfBirth: Optional[str] = None   # Kept as ISO date string from Flutter
    profilePicture: Optional[str] = None
    createdAt: datetime = Field(default_factory=datetime.utcnow)
    lastLogin: Optional[datetime] = None
    isActive: bool = True

    model_config = ConfigDict(populate_by_name=True)


class DiaryEntrySchema(BaseModel):
    entryID: str
    userID: Optional[str] = None  # Set by the backend from the auth token
    entryDate: datetime
    textContent: Optional[str] = None
    imagePath: Optional[str] = None
    audioPath: Optional[str] = None
    overallEmotion: str
    emotionScore: float
    # Extended fields required by the Flutter UI (not in the original ERD but needed for functionality)
    aiInsight: Optional[str] = None
    tags: Optional[List[str]] = []
    entryType: Optional[str] = "text"
    createdAt: datetime = Field(default_factory=datetime.utcnow)

    model_config = ConfigDict(populate_by_name=True)


class EmotionalProfileSchema(BaseModel):
    profileID: str
    entryID: str
    userID: Optional[str] = None  # Set by the backend from the auth token
    textEmotion: Optional[str] = None
    textConfidence: Optional[float] = None
    faceEmotion: Optional[str] = None
    faceConfidence: Optional[float] = None
    voiceEmotion: Optional[str] = None
    voiceConfidence: Optional[float] = None
    fusedEmotion: str
    timestamp: datetime = Field(default_factory=datetime.utcnow)

    model_config = ConfigDict(populate_by_name=True)


class TrendDataSchema(BaseModel):
    trendID: str
    userID: Optional[str] = None  # Set by the backend from the auth token
    period: str
    dominantEmotion: str
    positiveCount: int
    negativeCount: int
    neutralCount: int
    startDate: datetime
    endDate: datetime
    generatedAt: datetime = Field(default_factory=datetime.utcnow)

    model_config = ConfigDict(populate_by_name=True)


class MemoryQuerySchema(BaseModel):
    queryID: str
    userID: Optional[str] = None  # Set by the backend from the auth token
    queryText: str
    queryEmbedding: Optional[List[float]] = None
    retrievedEntryIDs: str
    aiResponse: str
    responseTime: float
    timestamp: datetime = Field(default_factory=datetime.utcnow)

    model_config = ConfigDict(populate_by_name=True)


class CaregiverSchema(BaseModel):
    caregiverID: str
    userID: Optional[str] = None  # Set by the backend from the auth token
    name: str
    email: str
    relationship: str
    accessLevel: str
    notificationsEnabled: bool = False

    model_config = ConfigDict(populate_by_name=True)


class DiaryChunkSchema(BaseModel):
    """Retrieval-oriented chunk of a diary entry, with embedding vector."""
    chunk_id: str
    user_id: str  # Firebase UID (always set from auth token)
    entry_id: str  # Original diary entry's entryID
    text: str
    embedding: Optional[List[float]] = None
    entry_date: Optional[datetime] = None
    entry_type: Optional[str] = "text"
    overall_emotion: Optional[str] = "neutral"
    tags: Optional[List[str]] = []
    embedding_model: Optional[str] = None
    indexed: bool = False
    embedding_error: Optional[str] = None
    created_at: datetime = Field(default_factory=datetime.utcnow)

    model_config = ConfigDict(populate_by_name=True)


class RAGChatMessage(BaseModel):
    """Represents a message in the chat conversation history."""
    role: str  # "user" or "assistant"
    content: str

    model_config = ConfigDict(populate_by_name=True)


class RAGChatRequest(BaseModel):
    """Request body for the RAG chat endpoint."""
    message: str
    history: Optional[List[RAGChatMessage]] = []

    model_config = ConfigDict(populate_by_name=True)


class RAGSourceRef(BaseModel):
    """Source reference returned to the client."""
    entry_id: str
    entry_date: str
    overall_emotion: Optional[str] = "neutral"

    model_config = ConfigDict(populate_by_name=True)


class RAGChatResponse(BaseModel):
    """Response from the RAG chat endpoint."""
    answer: str
    sources: List[RAGSourceRef] = []
    retrieval_count: int = 0

    model_config = ConfigDict(populate_by_name=True)


class RAGSearchRequest(BaseModel):
    """Request body for semantic memory search."""
    query: str
    top_k: Optional[int] = 5

    model_config = ConfigDict(populate_by_name=True)


class RAGSearchItem(BaseModel):
    """Single result from semantic memory search."""
    entry_id: str
    text: str
    entry_date: Optional[str] = None
    overall_emotion: Optional[str] = "neutral"
    entry_type: Optional[str] = "text"
    tags: Optional[List[str]] = []
    score: Optional[float] = 0.0

    model_config = ConfigDict(populate_by_name=True)


class RAGSearchResponse(BaseModel):
    """Response containing semantically retrieved memory entries."""
    query: str
    results: List[RAGSearchItem] = []
    count: int = 0

    model_config = ConfigDict(populate_by_name=True)
