import os
import firebase_admin
from firebase_admin import credentials, auth
from fastapi import HTTPException, Security
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials

# Set MOCK_AUTH=true in .env to bypass Firebase verification for development tokens.
MOCK_AUTH = os.getenv("MOCK_AUTH", "false").lower() == "true"

# Initialize Firebase Admin using default app if credentials file exists, else placeholder.
try:
    cred = credentials.Certificate("firebase_credentials.json")
    firebase_admin.initialize_app(cred)
    FIREBASE_ENABLED = True
    print("[auth] Firebase Admin SDK initialized successfully.")
except Exception as e:
    print(
        f"[auth] WARNING: firebase_credentials.json not found or invalid ({e}). "
        "Firebase auth is mocked for development."
    )
    FIREBASE_ENABLED = False

security = HTTPBearer()

# Dev-only mock token table. Enabled when MOCK_AUTH=true or Firebase is unavailable.
MOCK_TOKENS = {
    "mock_token_123": "mock_user_123",
}


async def verify_user(credentials: HTTPAuthorizationCredentials = Security(security)):
    """Verifies Firebase token (or mock token in dev mode) and returns the userID."""
    token = credentials.credentials

    if MOCK_AUTH or not FIREBASE_ENABLED:
        if token in MOCK_TOKENS:
            return MOCK_TOKENS[token]
        raise HTTPException(status_code=401, detail="Invalid Authentication Token (Mock)")

    try:
        decoded_token = auth.verify_id_token(token)
        uid = decoded_token["uid"]  # userID from the ERD
        return uid
    except Exception as e:
        print(f"[auth] Token verification FAILED: {e}")
        raise HTTPException(
            status_code=401, detail=f"Invalid Authentication Token: {str(e)}"
        )
