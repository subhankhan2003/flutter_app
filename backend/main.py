from fastapi import FastAPI, Depends, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from typing import List
from datetime import datetime

from database import (
    user_collection,
    entry_collection,
    profile_collection,
    trend_collection,
    query_collection,
    caregiver_collection,
)
from models import (
    UserSchema,
    DiaryEntrySchema,
    EmotionalProfileSchema,
    TrendDataSchema,
    MemoryQuerySchema,
    CaregiverSchema,
)
from auth import verify_user

app = FastAPI(title="My Emotional Buddy API")

# Enable CORS for Flutter frontend connectivity.
# NOTE: allow_origins=["*"] + allow_credentials=True is rejected by browsers
# (CORS spec forbids wildcard origin with credentials). Use a regex that
# matches localhost on any port so the middleware echoes back the exact origin.
app.add_middleware(
    CORSMiddleware,
    allow_origin_regex=r"https?://(localhost|127\.0\.0\.1|\[::1\])(:\d+)?",
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


def clean_doc(doc: dict) -> dict:
    """Remove MongoDB's internal _id before returning to clients."""
    if doc and "_id" in doc:
        doc.pop("_id")
    return doc


@app.get("/")
async def root():
    return {"message": "My Emotional Buddy Backend is running securely on MongoDB Atlas!"}


# --- USER ENDPOINTS ---

@app.post("/users", response_model=UserSchema)
async def create_or_update_user(user: UserSchema, uid: str = Depends(verify_user)):
    if user.userID != uid:
        raise HTTPException(status_code=403, detail="Cannot modify other users' data")

    user_dict = user.model_dump()
    user_dict["lastLogin"] = datetime.utcnow()

    # createdAt should only be set on insert to avoid MongoDB update conflicts.
    created_at = user_dict.pop("createdAt", datetime.utcnow())

    await user_collection.update_one(
        {"userID": uid},
        {
            "$set": user_dict,
            "$setOnInsert": {"createdAt": created_at},
        },
        upsert=True,
    )
    return user


@app.get("/users/me", response_model=UserSchema)
async def get_user_profile(uid: str = Depends(verify_user)):
    user = await user_collection.find_one({"userID": uid})
    if user:
        return UserSchema(**clean_doc(user))
    raise HTTPException(status_code=404, detail="User not found")


# --- DIARY ENTRY ENDPOINTS ---

@app.post("/entries", response_model=DiaryEntrySchema)
async def create_entry(entry: DiaryEntrySchema, uid: str = Depends(verify_user)):
    entry_dict = entry.model_dump()
    entry_dict["userID"] = uid  # Enforce data isolation

    result = await entry_collection.insert_one(entry_dict)
    saved = await entry_collection.find_one({"_id": result.inserted_id})
    return DiaryEntrySchema(**clean_doc(saved))


@app.get("/entries", response_model=List[DiaryEntrySchema])
async def get_entries(uid: str = Depends(verify_user)):
    entries = []
    cursor = entry_collection.find({"userID": uid}).sort("entryDate", -1)
    async for doc in cursor:
        entries.append(DiaryEntrySchema(**clean_doc(doc)))
    return entries


# --- EMOTIONAL PROFILE ENDPOINTS ---

@app.post("/emotional-profiles", response_model=EmotionalProfileSchema)
async def save_profile(profile: EmotionalProfileSchema, uid: str = Depends(verify_user)):
    profile_dict = profile.model_dump()
    profile_dict["userID"] = uid

    result = await profile_collection.insert_one(profile_dict)
    saved = await profile_collection.find_one({"_id": result.inserted_id})
    return EmotionalProfileSchema(**clean_doc(saved))


@app.get("/entries/{entry_id}/profile", response_model=EmotionalProfileSchema)
async def get_profile_for_entry(entry_id: str, uid: str = Depends(verify_user)):
    profile = await profile_collection.find_one({"entryID": entry_id, "userID": uid})
    if profile:
        return EmotionalProfileSchema(**clean_doc(profile))
    raise HTTPException(status_code=404, detail="Profile not found")


# --- TREND DATA ENDPOINTS ---

@app.post("/trends", response_model=TrendDataSchema)
async def save_trend(trend: TrendDataSchema, uid: str = Depends(verify_user)):
    trend_dict = trend.model_dump()
    trend_dict["userID"] = uid
    result = await trend_collection.insert_one(trend_dict)
    saved = await trend_collection.find_one({"_id": result.inserted_id})
    return TrendDataSchema(**clean_doc(saved))


@app.get("/trends", response_model=List[TrendDataSchema])
async def get_trends(period: str = Query(...), uid: str = Depends(verify_user)):
    trends = []
    cursor = trend_collection.find({"userID": uid, "period": period}).sort("startDate", -1)
    async for doc in cursor:
        trends.append(TrendDataSchema(**clean_doc(doc)))
    return trends


# --- MEMORY QUERY ENDPOINTS ---

@app.post("/memory-queries", response_model=MemoryQuerySchema)
async def save_query(query: MemoryQuerySchema, uid: str = Depends(verify_user)):
    query_dict = query.model_dump()
    query_dict["userID"] = uid
    result = await query_collection.insert_one(query_dict)
    saved = await query_collection.find_one({"_id": result.inserted_id})
    return MemoryQuerySchema(**clean_doc(saved))


@app.get("/memory-queries", response_model=List[MemoryQuerySchema])
async def get_queries(uid: str = Depends(verify_user)):
    queries = []
    cursor = query_collection.find({"userID": uid}).sort("timestamp", -1)
    async for doc in cursor:
        queries.append(MemoryQuerySchema(**clean_doc(doc)))
    return queries


# --- CAREGIVER ENDPOINTS ---

@app.post("/caregiver", response_model=CaregiverSchema)
async def save_caregiver(caregiver: CaregiverSchema, uid: str = Depends(verify_user)):
    cg_dict = caregiver.model_dump()
    cg_dict["userID"] = uid
    await caregiver_collection.update_one(
        {"userID": uid},
        {"$set": cg_dict},
        upsert=True,
    )
    saved = await caregiver_collection.find_one({"userID": uid})
    return CaregiverSchema(**clean_doc(saved))


@app.get("/caregiver", response_model=CaregiverSchema)
async def get_caregiver(uid: str = Depends(verify_user)):
    caregiver = await caregiver_collection.find_one({"userID": uid})
    if caregiver:
        return CaregiverSchema(**clean_doc(caregiver))
    raise HTTPException(status_code=404, detail="Caregiver not found")
