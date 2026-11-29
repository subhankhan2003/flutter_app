# My Emotional Buddy — Backend Hosting & Version Control Plan

## 1. Backend Hosting on Render.com (Free Plan)

### Why Render Free?
- Free forever tier for Web Services
- Auto-deploys from GitHub on every push to `main`
- HTTPS automatically enabled
- 512 MB RAM / 0.1 CPU (enough for FastAPI backend with Gemini API calls)
- Sleeping after 15 minutes of inactivity (cold start ~5–10 seconds)

### Important: Render Free Limitations
- Service sleeps after 15 min idle → first request after sleep has a cold start
- Not suitable for long-running ML models in memory (but this backend uses Gemini APIs, so OK)
- 512 MB RAM may limit TensorFlow/PyTorch in future → upgrade if adding on-device models

---

## 2. Files to Create / Update for Render

### 2.1 `render.yaml` (optional but recommended)

Create this file in `flutter_app/backend/render.yaml`:

```yaml
services:
  - type: web
    name: my-emotional-buddy-api
    env: python
    buildCommand: "pip install -r requirements.txt"
    startCommand: "uvicorn main:app --host 0.0.0.0 --port $PORT"
    envVars:
      - key: PYTHON_VERSION
        value: 3.10.7
      - key: MONGO_URI
        sync: false  # Set manually in Render dashboard
      - key: DB_NAME
        value: MyEmotionalBuddy
      - key: GEMINI_API_KEY
        sync: false  # Set manually in Render dashboard
      - key: EMBEDDING_MODEL
        value: gemini-embedding-001
      - key: EMBEDDING_DIMENSIONS
        value: 768
      - key: LLM_PROVIDER
        value: gemini
      - key: LLM_MODEL
        value: gemini-2.5-flash
      - key: LLM_TIMEOUT_SECONDS
        value: 30
      - key: RAG_TOP_K
        value: 5
      - key: RAG_CHUNK_SIZE
        value: 500
      - key: RAG_CHUNK_OVERLAP
        value: 50
      - key: RAG_MAX_CONTEXT_CHARS
        value: 3000
      - key: VECTOR_INDEX_NAME
        value: diary_vector_index
      - key: VECTOR_SEARCH_PATH
        value: embedding
      - key: VECTOR_SEARCH_FILTER_PATH
        value: user_id
```

### 2.2 `backend/.gitignore`

Create `flutter_app/backend/.gitignore` if not exists:

```gitignore
# Virtual environment
venv/
.venv/
env/

# Python cache
__pycache__/
*.py[cod]
*$py.class
*.so
.pytest_cache/

# Environment variables
.env
.env.local
.env.production

# Firebase credentials (NEVER push this to public GitHub)
firebase_credentials.json

# Local test outputs
integration_test_results.json
test_db_conn.py

# Editor / OS
.vscode/
.idea/
*.swp
.DS_Store
Thumbs.db
```

### 2.3 Flutter `.gitignore`

Ensure `flutter_app/.gitignore` exists and includes:

```gitignore
# Flutter/Dart specific
.dart_tool/
.packages
build/
*.lock
*.g.dart
*.freezed.dart

# Android / iOS
.android/
.ios/
.gradle/
**/android/.gradle
**/ios/Pods/

# Web
.web/

# IDE
.vscode/
.idea/
*.iml

# OS
.DS_Store
Thumbs.db
```

### 2.4 Update `config.py` for Production

No code changes needed — `config.py` already reads from environment variables. Just make sure `load_dotenv()` does not fail if `.env` is missing.

Current `config.py` already handles this. Keep as-is.

---

## 3. Firebase Credentials on Render

### Problem
`auth.py` reads `firebase_credentials.json` from disk. Render does not allow uploading files directly — only environment variables.

### Solution: Convert JSON credentials to an environment variable

#### Step 1: Create a script to load credentials from env var

Create `flutter_app/backend/firebase_creds_loader.py`:

```python
import os
import json
import tempfile


def get_firebase_credentials_path():
    """
    Returns the path to Firebase credentials.
    Priority:
      1. FIREBASE_CREDENTIALS_JSON env var (Render production)
      2. firebase_credentials.json file (local development)
    """
    creds_json = os.getenv("FIREBASE_CREDENTIALS_JSON")
    if creds_json:
        # Write to a temporary file for firebase_admin SDK
        temp_file = tempfile.NamedTemporaryFile(mode="w", suffix=".json", delete=False)
        json.dump(json.loads(creds_json), temp_file)
        temp_file.flush()
        temp_file.close()
        return temp_file.name

    if os.path.exists("firebase_credentials.json"):
        return "firebase_credentials.json"

    return None
```

#### Step 2: Update `auth.py`

Replace the top section of `auth.py` with:

```python
import os
import firebase_admin
from firebase_admin import credentials, auth
from fastapi import HTTPException, Security
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from firebase_creds_loader import get_firebase_credentials_path

MOCK_AUTH = os.getenv("MOCK_AUTH", "false").lower() == "true"

FIREBASE_ENABLED = False
creds_path = get_firebase_credentials_path()

try:
    if creds_path:
        cred = credentials.Certificate(creds_path)
        firebase_admin.initialize_app(cred)
        FIREBASE_ENABLED = True
        print("[auth] Firebase Admin SDK initialized successfully.")
    else:
        print("[auth] WARNING: No Firebase credentials found. Firebase auth is mocked.")
except Exception as e:
    print(f"[auth] WARNING: Failed to initialize Firebase Admin SDK ({e}). Firebase auth is mocked.")
    FIREBASE_ENABLED = False

security = HTTPBearer()
MOCK_TOKENS = {
    "mock_token_123": "mock_user_123",
}


async def verify_user(credentials: HTTPAuthorizationCredentials = Security(security)):
    token = credentials.credentials

    if MOCK_AUTH or not FIREBASE_ENABLED:
        if token in MOCK_TOKENS:
            return MOCK_TOKENS[token]
        raise HTTPException(status_code=401, detail="Invalid Authentication Token (Mock)")

    try:
        decoded_token = auth.verify_id_token(token)
        uid = decoded_token["uid"]
        return uid
    except Exception as e:
        print(f"[auth] Token verification FAILED: {e}")
        raise HTTPException(status_code=401, detail=f"Invalid Authentication Token: {str(e)}")
```

#### Step 3: Convert your credentials file to an env var

Run this in PowerShell from the `backend` folder:

```powershell
cd "D:\FINAL YEAR PROJECT ( M E B )\PHASE 2\flutter_app\backend"
$creds = Get-Content firebase_credentials.json -Raw
$creds | Set-Clipboard
```

Then in Render dashboard, add an environment variable:

- **Key**: `FIREBASE_CREDENTIALS_JSON`
- **Value**: Paste the entire JSON content

---

## 4. Step-by-Step Render Deployment

### Step 1: Push backend to GitHub

See Section 5 for GitHub setup.

### Step 2: Sign up / Log in to Render

Go to https://render.com and log in with your GitHub account.

### Step 3: Create New Web Service

1. Click **New +** → **Web Service**
2. Select your GitHub repository: `subhankhan2003/FYP-MEB-`
3. Configure:

| Field | Value |
|---|---|
| **Name** | my-emotional-buddy-api |
| **Region** | Choose closest to your users (e.g., Frankfurt for Pakistan) |
| **Branch** | main |
| **Runtime** | Python 3 |
| **Build Command** | `pip install -r backend/requirements.txt` |
| **Start Command** | `cd backend && uvicorn main:app --host 0.0.0.0 --port $PORT` |

4. Click **Create Web Service**

### Step 4: Add Environment Variables

In the Render dashboard for your service, go to **Environment** and add all variables from Section 2.1.

Critical ones:
- `MONGO_URI` (your Atlas connection string)
- `GEMINI_API_KEY`
- `FIREBASE_CREDENTIALS_JSON` (full JSON from firebase_credentials.json)
- `MOCK_AUTH=false` (for production)

### Step 5: Atlas IP Whitelist

In MongoDB Atlas:
1. Go to **Network Access**
2. Click **Add IP Address**
3. Choose **Allow Access from Anywhere** (0.0.0.0/0) — needed because Render IPs change

### Step 6: Deploy

Click **Manual Deploy** → **Deploy latest commit**.

Wait for build to complete. You will get a URL like:

```
https://my-emotional-buddy-api.onrender.com
```

### Step 7: Test the Live Backend

```bash
curl https://my-emotional-buddy-api.onrender.com/
```

Expected response:
```json
{"message":"My Emotional Buddy Backend is running securely on MongoDB Atlas!"}
```

---

## 5. GitHub Version Control Setup

You already created the repo. Now push the full project.

### Step 1: Initialize Git at Project Root

```powershell
cd "D:\FINAL YEAR PROJECT ( M E B )\PHASE 2\flutter_app"
git init
```

### Step 2: Add .gitignore Files

Create both `.gitignore` files as described in Sections 2.2 and 2.3.

Make sure `firebase_credentials.json` is NOT pushed to GitHub (security risk).

### Step 3: Add Files and Commit

```powershell
cd "D:\FINAL YEAR PROJECT ( M E B )\PHASE 2\flutter_app"
git add .
git commit -m "feat: initial Flutter + FastAPI project structure"
```

### Step 4: Connect to Your GitHub Repo

```powershell
git branch -M main
git remote add origin https://github.com/subhankhan2003/FYP-MEB-.git
```

If remote already exists:
```powershell
git remote set-url origin https://github.com/subhankhan2003/FYP-MEB-.git
```

### Step 5: Push

```powershell
git push -u origin main
```

If push fails because remote has a README:
```powershell
git pull origin main --rebase
git push -u origin main
```

### Step 6: Verify on GitHub

Open https://github.com/subhankhan2003/FYP-MEB- and confirm all files are there.

**Check that `backend/firebase_credentials.json` and `backend/.env` are NOT in the repo.**

---

## 6. Flutter App Connection to Live Backend

### Update `mongodb_service.dart`

Find the base URL:

```dart
static const String _baseUrl = 'http://localhost:8000';
```

Change it to:

```dart
static const String _baseUrl = 'https://my-emotional-buddy-api.onrender.com';
```

Or better, make it configurable based on platform/build mode.

### Update Android Network Security

For Android 9+ (API 28+), cleartext traffic is blocked. Since Render uses HTTPS, no changes needed. If using HTTP, add `android:usesCleartextTraffic="true"`.

### Build APK

```bash
flutter clean
flutter pub get
flutter build apk --release
```

APK location:
```
build/app/outputs/flutter-apk/app-release.apk
```

---

## 7. Security Checklist

| Item | Status |
|---|---|
| `firebase_credentials.json` added to `.gitignore` | Required |
| `.env` file added to `.gitignore` | Required |
| `FIREBASE_CREDENTIALS_JSON` stored as Render env var | Required |
| `GEMINI_API_KEY` stored as Render env var | Required |
| `MONGO_URI` stored as Render env var | Required |
| MongoDB Atlas IP whitelist set to 0.0.0.0/0 | Required |
| Production `MOCK_AUTH=false` | Required |
| HTTPS used for all API calls | Required |
| Flutter APK built in release mode | Required |

---

## 8. Expected Timeline

| Step | Estimated Time |
|---|---|
| Create .gitignore files | 10 min |
| Create firebase_creds_loader.py + update auth.py | 20 min |
| Push project to GitHub | 15 min |
| Create Render Web Service | 10 min |
| Add environment variables to Render | 15 min |
| Configure Atlas IP whitelist | 5 min |
| Deploy and test | 15 min |
| Update Flutter base URL and build APK | 20 min |
| **Total** | **~1 hour 50 min** |

---

## 9. Common Issues & Fixes

### Issue: `ModuleNotFoundError: No module named 'main'` on Render

Fix: Ensure start command includes `cd backend &&`:
```bash
cd backend && uvicorn main:app --host 0.0.0.0 --port $PORT
```

### Issue: `Firebase credentials not found`

Fix: Make sure `FIREBASE_CREDENTIALS_JSON` env var contains valid JSON. Check for extra quotes or line breaks.

### Issue: `MongoDB connection timeout`

Fix: Add `0.0.0.0/0` to Atlas Network Access whitelist. Verify `MONGO_URI` is correct and includes the database user's password.

### Issue: `503 Memory retrieval unavailable`

Fix: Ensure `diary_vector_index` exists in MongoDB Atlas on `MyEmotionalBuddy.diary_chunks` with:
- Path: `embedding`
- Dimensions: `768`
- Similarity: `cosine`
- Filter field: `user_id` (optional but recommended)

### Issue: Cold start slow on Render

Fix: This is normal on free tier. First request after 15 min idle will take 5–10 seconds. Subsequent requests are fast.

### Issue: APK not connecting to backend

Fix: Check that:
1. URL uses HTTPS
2. Internet permission is in `AndroidManifest.xml`
3. User is signed into Firebase Auth
4. Render service is awake

---

## 10. Files to Add / Modify Summary

| File | Action | Purpose |
|---|---|---|
| `backend/.gitignore` | Create | Exclude venv, .env, credentials, cache |
| `flutter_app/.gitignore` | Create/Update | Exclude Flutter build files |
| `backend/firebase_creds_loader.py` | Create | Load Firebase credentials from env var |
| `backend/auth.py` | Modify | Use env-var credentials on Render |
| `backend/render.yaml` | Create | Render deployment blueprint |
| `lib/services/mongodb_service.dart` | Modify | Point to live Render URL |
| `README.md` | Create/Update | Project overview and setup instructions |
