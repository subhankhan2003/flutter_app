from fastapi import FastAPI, Depends, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from typing import List, Optional
from datetime import datetime, timedelta
from collections import Counter
import logging
import time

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
    RAGChatRequest,
    RAGChatResponse,
    RAGSourceRef,
    RAGSearchRequest,
    RAGSearchResponse,
    RAGSearchItem,
)
from auth import verify_user
from config import validate_rag_config
from embedding_service import EmbeddingError
from retrieval_service import retrieval_service, RetrievalError
from prompt_service import prompt_service
from llm_service import llm_service, LLMError
from indexing_service import indexing_service, IndexingError

# Configure structured logging
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(name)s] %(levelname)s: %(message)s",
)
logger = logging.getLogger("rag.main")

app = FastAPI(title="My Emotional Buddy API")

# Enable CORS for Flutter frontend connectivity.
# NOTE: allow_origins=["*"] + allow_credentials=True is rejected by browsers
# (CORS spec forbids wildcard origin with credentials). Use a regex that
# matches localhost on any port so the middleware echoes back the exact origin.
# Allow Flutter clients (including hosted Flutter web) to call the API.
# Bearer tokens are explicitly supplied in the Authorization header, so the
# service does not need cookie credentials for browser CORS.
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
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
    saved_clean = clean_doc(saved)

    # Auto-index the new entry for RAG search (non-blocking on failure)
    text_content = saved_clean.get("textContent", "")
    entry_id = saved_clean.get("entryID", "")
    if text_content and text_content.strip():
        try:
            await indexing_service.index_entry(
                entry_id=entry_id,
                user_id=uid,
                text=text_content,
                entry_date=saved_clean.get("entryDate"),
                entry_type=saved_clean.get("entryType", "text"),
                overall_emotion=saved_clean.get("overallEmotion", "neutral"),
                tags=saved_clean.get("tags", []),
            )
            logger.info("Auto-indexed new entry %s for user %s", entry_id, uid[:8])
        except (IndexingError, EmbeddingError) as e:
            # Don't fail the entry creation — chunks saved without embeddings
            # can be retried later via the retry mechanism.
            logger.error(
                "Auto-indexing FAILED for entry %s (entry saved successfully): %s",
                entry_id, type(e).__name__,
            )

    return DiaryEntrySchema(**saved_clean)


@app.get("/entries", response_model=List[DiaryEntrySchema])
async def get_entries(uid: str = Depends(verify_user)):
    entries = []
    cursor = entry_collection.find({"userID": uid}).sort("entryDate", -1)
    async for doc in cursor:
        entries.append(DiaryEntrySchema(**clean_doc(doc)))
    return entries


@app.delete("/entries/{entry_id}")
async def delete_entry(entry_id: str, uid: str = Depends(verify_user)):
    """
    Deletes a diary entry and purges its vector index chunks from MongoDB Atlas.
    Maintains complete data consistency between stored entries and RAG memory.
    """
    result = await entry_collection.delete_one({"entryID": entry_id, "userID": uid})
    if result.deleted_count == 0:
        raise HTTPException(status_code=404, detail="Entry not found")

    # Clean up associated vector chunks
    deleted_chunks = await indexing_service.delete_entry_chunks(entry_id, uid)
    logger.info(
        "Deleted entry %s and %d vector chunks for user %s",
        entry_id, deleted_chunks, uid[:8],
    )

    return {
        "message": "Entry and associated memory chunks deleted",
        "deleted_chunks": deleted_chunks,
    }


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


# --- ANALYTICS ENDPOINT (Python data processing) ---

POSITIVE_EMOTIONS = {"happy", "calm", "confident", "peaceful", "excited"}
NEGATIVE_EMOTIONS = {"sad", "stressed", "anxious", "angry", "lonely"}


@app.get("/analytics")
async def get_analytics(days: int = Query(7, ge=1, le=90), uid: str = Depends(verify_user)):
    """
    Computes real-time emotional analytics for the authenticated user using
    Python. Aggregates the user's diary entries over the requested period and
    returns:
      - emotionDistribution: percentage breakdown of each emotion
      - dailyMoodTrend: avg mood score per day for the chart
      - summary: total entries, positive/negative/neutral counts, dominant emotion
      - growthScore: 0-100 wellness score derived from positivity ratio + consistency
      - insight: human-readable summary message
    """
    cutoff = datetime.utcnow() - timedelta(days=days)
    cursor = entry_collection.find(
        {"userID": uid, "entryDate": {"$gte": cutoff}}
    ).sort("entryDate", 1)

    entries = []
    async for doc in cursor:
        entries.append(clean_doc(doc))

    if not entries:
        return {
            "emotionDistribution": [],
            "dailyMoodTrend": [],
            "summary": {
                "totalEntries": 0,
                "positiveCount": 0,
                "negativeCount": 0,
                "neutralCount": 0,
                "dominantEmotion": "neutral",
                "avgMood": 0.0,
            },
            "growthScore": 0,
            "insight": "No entries yet. Start journaling to see your emotional trends!",
            "periodDays": days,
        }

    # --- Emotion distribution (percentage) ---
    emotion_counter = Counter()
    for e in entries:
        emotion = (e.get("overallEmotion") or "neutral").lower()
        emotion_counter[emotion] += 1
    total = sum(emotion_counter.values())
    emotion_distribution = [
        {"emotion": emo, "percentage": round(count / total * 100, 1)}
        for emo, count in emotion_counter.most_common()
    ]

    # --- Daily mood trend (avg score per day) ---
    daily_scores = {}  # date_str -> [scores]
    for e in entries:
        entry_date = e.get("entryDate")
        if isinstance(entry_date, datetime):
            day_key = entry_date.strftime("%Y-%m-%d")
        elif isinstance(entry_date, str):
            day_key = entry_date[:10]
        else:
            continue
        score = e.get("emotionScore")
        if score is None:
            score = 0.5
        daily_scores.setdefault(day_key, []).append(float(score))

    daily_mood_trend = []
    for day_key in sorted(daily_scores.keys()):
        scores = daily_scores[day_key]
        avg = sum(scores) / len(scores)
        daily_mood_trend.append({
            "date": day_key,
            "score": round(avg * 100, 1),  # 0-100 scale for the chart
            "label": datetime.strptime(day_key, "%Y-%m-%d").strftime("%a"),
        })

    # --- Summary counts ---
    positive_count = sum(1 for e in entries if (e.get("overallEmotion") or "").lower() in POSITIVE_EMOTIONS)
    negative_count = sum(1 for e in entries if (e.get("overallEmotion") or "").lower() in NEGATIVE_EMOTIONS)
    neutral_count = total - positive_count - negative_count
    dominant_emotion = emotion_counter.most_common(1)[0][0] if emotion_counter else "neutral"
    avg_mood = round(sum(float(e.get("emotionScore", 0.5)) for e in entries) / total * 100, 1)

    # --- Growth score (0-100) ---
    # Positivity ratio weighted 70%, consistency (days active / period) weighted 30%
    positivity_ratio = positive_count / total if total else 0
    active_days = len(daily_scores)
    consistency = min(active_days / days, 1.0) if days > 0 else 0
    growth_score = round((positivity_ratio * 70 + consistency * 30), 1)

    # --- Insight message ---
    if growth_score >= 75:
        insight = "You're showing exceptional emotional awareness and resilience. Keep up the incredible work!"
    elif growth_score >= 50:
        insight = "You're making steady progress. Continue journaling to build deeper emotional insight."
    else:
        insight = "It seems you've been facing some challenges. Remember, every entry is a step toward better self-understanding."

    return {
        "emotionDistribution": emotion_distribution,
        "dailyMoodTrend": daily_mood_trend,
        "summary": {
            "totalEntries": total,
            "positiveCount": positive_count,
            "negativeCount": negative_count,
            "neutralCount": neutral_count,
            "dominantEmotion": dominant_emotion,
            "avgMood": avg_mood,
        },
        "growthScore": growth_score,
        "insight": insight,
        "periodDays": days,
    }


# --- RAG CHAT ENDPOINT ---

@app.post("/api/rag/chat", response_model=RAGChatResponse)
async def rag_chat(request: RAGChatRequest, uid: str = Depends(verify_user)):
    """
    RAG chat endpoint: retrieves relevant diary memories for the authenticated
    user, constructs a context-aware prompt, calls Gemini LLM, and returns
    the generated answer with source references.

    Security: user_id is always derived from the verified Firebase token (uid),
    never from the request body. Retrieval is filtered by uid inside the
    vector search itself.
    """
    # Validate configuration
    config_errors = validate_rag_config()
    if config_errors:
        raise HTTPException(
            status_code=503,
            detail=f"RAG system not configured: {config_errors[0]}",
        )

    message = request.message.strip()
    if not message:
        raise HTTPException(status_code=400, detail="Message cannot be empty")

    start_time = time.time()
    request_id = f"rag_{int(start_time * 1000)}"

    logger.info("RAG request %s: user=%s, query=%s...",
                request_id, uid[:8] + "...", message[:50])

    # Step 1: Retrieve relevant diary memories
    try:
        retrieval_result = await retrieval_service.search_with_context(
            query=message,
            user_id=uid,
        )
    except RetrievalError as e:
        logger.error("RAG %s retrieval failed: %s", request_id, type(e).__name__)
        raise HTTPException(
            status_code=503,
            detail=f"Memory retrieval unavailable: {e}",
        )

    context_text = retrieval_result["context_text"]
    source_refs = retrieval_result["source_refs"]
    chunks = retrieval_result["chunks"]

    logger.info("RAG %s: retrieved %d chunks, %d sources",
                request_id, len(chunks), len(source_refs))

    # Step 2: Construct the RAG prompt
    prompt = prompt_service.build_prompt(
        user_message=message,
        context_text=context_text,
        history=request.history,
    )

    # Step 3: Call the LLM
    try:
        answer = await llm_service.generate(prompt)
    except LLMError as e:
        logger.error("RAG %s LLM failed: %s", request_id, type(e).__name__)
        # If LLM fails but we have retrieved memories, return a helpful
        # message indicating the memories were found but AI is unavailable.
        if chunks:
            raise HTTPException(
                status_code=503,
                detail=f"AI response unavailable: {e}. "
                f"Found {len(chunks)} relevant memories but could not generate a response.",
            )
        raise HTTPException(
            status_code=503,
            detail=f"AI response unavailable: {e}",
        )

    elapsed = time.time() - start_time
    logger.info("RAG %s completed in %.2fs: answer=%d chars",
                request_id, elapsed, len(answer))

    # Step 4: Log the memory query for history (non-blocking on failure)
    try:
        import uuid
        query_doc = {
            "queryID": f"query_{uuid.uuid4().hex[:16]}",
            "userID": uid,
            "queryText": message,
            "queryEmbedding": None,  # Not stored for privacy/size
            "retrievedEntryIDs": ",".join(s["entry_id"] for s in source_refs),
            "aiResponse": answer,
            "responseTime": round(elapsed, 3),
            "timestamp": datetime.utcnow(),
        }
        await query_collection.insert_one(query_doc)
    except Exception as e:
        logger.error("RAG %s: failed to log memory query: %s",
                     request_id, type(e).__name__)

    return RAGChatResponse(
        answer=answer,
        sources=[RAGSourceRef(**s) for s in source_refs],
        retrieval_count=len(source_refs),
    )


@app.post("/api/rag/search", response_model=RAGSearchResponse)
async def rag_semantic_search(request: RAGSearchRequest, uid: str = Depends(verify_user)):
    """
    Direct semantic search over diary memories using MongoDB Atlas Vector Search.
    Returns ranked memory snippets with semantic similarity scores and metadata.
    """
    config_errors = validate_rag_config()
    if config_errors:
        raise HTTPException(
            status_code=503,
            detail=f"RAG system not configured: {config_errors[0]}",
        )

    query = request.query.strip()
    if not query:
        raise HTTPException(status_code=400, detail="Query cannot be empty")

    top_k = min(max(request.top_k or 5, 1), 20)

    try:
        chunks = await retrieval_service.search(query=query, user_id=uid, top_k=top_k)
    except RetrievalError as e:
        logger.error("Semantic search failed for user %s: %s", uid[:8], type(e).__name__)
        raise HTTPException(
            status_code=503,
            detail=f"Semantic memory search unavailable: {e}",
        )

    # Deduplicate by entry_id, preserving the most relevant chunk per entry
    items = []
    seen = set()
    for c in chunks:
        eid = c.get("entry_id")
        if eid and eid not in seen:
            seen.add(eid)
            entry_date = c.get("entry_date")
            if isinstance(entry_date, datetime):
                date_str = entry_date.strftime("%Y-%m-%d")
            elif isinstance(entry_date, str):
                date_str = entry_date[:10]
            else:
                date_str = None

            items.append(
                RAGSearchItem(
                    entry_id=eid,
                    text=c.get("text", ""),
                    entry_date=date_str,
                    overall_emotion=c.get("overall_emotion", "neutral"),
                    entry_type=c.get("entry_type", "text"),
                    tags=c.get("tags", []),
                    score=float(c.get("score", 0.0)),
                )
            )

    return RAGSearchResponse(
        query=query,
        results=items,
        count=len(items),
    )


@app.post("/api/rag/retry-indexing")
async def retry_failed_indexing(uid: str = Depends(verify_user)):
    """
    Retry embedding generation for chunks that failed previously.
    Restricted to the authenticated user's chunks only.
    """
    try:
        count = await indexing_service.retry_unindexed_chunks(user_id=uid)
        return {"retry_count": count, "message": f"Re-embedded {count} chunks"}
    except EmbeddingError as e:
        raise HTTPException(
            status_code=503,
            detail=f"Embedding service unavailable: {e}",
        )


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
