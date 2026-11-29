import os
from motor.motor_asyncio import AsyncIOMotorClient
from dotenv import load_dotenv

load_dotenv()

MONGO_URI = os.getenv("MONGO_URI")
DB_NAME = os.getenv("DB_NAME", "MyEmotionalBuddy")

client = AsyncIOMotorClient(MONGO_URI)
db = client[DB_NAME]

# Collections mapping to the ERD
user_collection = db.get_collection("users")
entry_collection = db.get_collection("diary_entries")
profile_collection = db.get_collection("emotional_profiles")
trend_collection = db.get_collection("trend_data")
query_collection = db.get_collection("memory_queries")
caregiver_collection = db.get_collection("caregivers")
chunk_collection = db.get_collection("diary_chunks")
