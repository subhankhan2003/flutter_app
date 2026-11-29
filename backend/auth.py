import os
import firebase_admin
from firebase_admin import credentials, auth
from fastapi import HTTPException, Security
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials

from firebase_creds_loader import get_firebase_credentials_path

# Set MOCK_AUTH=true only for local development. Render is detected via
# the RENDER environment variable and always uses Firebase verification.
MOCK_AUTH = (
    os.getenv("MOCK_AUTH", "false").lower() == "true"
    and not os.getenv("RENDER")
)

# Initialize Firebase Admin using credentials from env var (Render) or local file.
FIREBASE_ENABLED = False
creds_path = get_firebase_credentials_path()

try:
    if creds_path:
        cred = credentials.Certificate(creds_path)
        firebase_admin.initialize_app(cred)
        FIREBASE_ENABLED = True
        print("[auth] Firebase Admin SDK initialized successfully.")
    else:
        print(
            "[auth] WARNING: No Firebase credentials found. "
            "Firebase auth is mocked for development."
        )
except Exception as e:
    print(
        f"[auth] WARNING: Failed to initialize Firebase Admin SDK ({e}). "
        "Firebase auth is mocked."
    )
    FIREBASE_ENABLED = False

security = HTTPBearer()

# Dev-only mock token table. Enabled when MOCK_AUTH=true or Firebase is unavailable.
MOCK_TOKENS = {
    "mock_token_123": "mock_user_123",
}


async def verify_user(credentials: HTTPAuthorizationCredentials = Security(security)):
    """Verifies Firebase token (or explicitly enabled local mock token)."""
    token = credentials.credentials

    if MOCK_AUTH:
        if token in MOCK_TOKENS:
            return MOCK_TOKENS[token]
        raise HTTPException(status_code=401, detail="Invalid Authentication Token (Mock)")

    if not FIREBASE_ENABLED:
        if os.getenv("RENDER"):
            raise HTTPException(
                status_code=503,
                detail="Firebase Admin authentication is unavailable on the server",
            )
        raise HTTPException(status_code=401, detail="Invalid Authentication Token")

    try:
        decoded_token = auth.verify_id_token(token)
        uid = decoded_token["uid"]
        return uid
    except Exception as e:
        print(f"[auth] Token verification FAILED: {e}")
        raise HTTPException(
            status_code=401, detail="Invalid Authentication Token"
        )
