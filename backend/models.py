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
