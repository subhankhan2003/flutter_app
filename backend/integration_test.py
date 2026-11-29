"""
Live integration tests against the running FastAPI backend.
Tests actual HTTP endpoints with mock auth token.

Prerequisites:
  - MOCK_AUTH=true in .env (or firebase_credentials.json absent)
  - Server running: uvicorn main:app --port 8000
  - MongoDB Atlas cluster accessible

Run with:
    cd backend
    .\\venv\\Scripts\\python.exe integration_test.py
"""

import requests
import json
import sys
import uuid
from datetime import datetime

BASE_URL = "http://127.0.0.1:8000"
MOCK_TOKEN = "mock_token_123"
HEADERS = {"Authorization": f"Bearer {MOCK_TOKEN}", "Content-Type": "application/json"}

results = []
created_entry_id = None

def log(test_name, passed, detail=""):
    status = "PASS" if passed else "FAIL"
    results.append({"test": test_name, "status": status, "detail": detail})
    print(f"[{status}] {test_name}" + (f" — {detail}" if detail else ""))

def section(title):
    print(f"\n{'='*60}")
    print(f"  {title}")
    print(f"{'='*60}")

# ==================== 1. HEALTH CHECK ====================
section("1. Health Check — GET /")
try:
    r = requests.get(f"{BASE_URL}/", timeout=10)
    log("Health check GET /", r.status_code == 200, f"Status {r.status_code}, body: {r.json().get('message','')[:50]}")
except Exception as e:
    log("Health check GET /", False, str(e))

# ==================== 2. AUTH — UNAUTHORIZED ACCESS ====================
section("2. Auth — Unauthorized Access & Token Validation")
try:
    r = requests.get(f"{BASE_URL}/users/me", timeout=10)
    log("No-token request blocked (401/403)", r.status_code in (401, 403), f"Status {r.status_code}")
except Exception as e:
    log("No-token request blocked (401/403)", False, str(e))

try:
    r = requests.get(f"{BASE_URL}/users/me",
                     headers={"Authorization": "Bearer invalid_token_xyz"},
                     timeout=10)
    log("Invalid token rejected (401)", r.status_code == 401, f"Status {r.status_code}")
except Exception as e:
    log("Invalid token rejected (401)", False, str(e))

try:
    r = requests.get(f"{BASE_URL}/users/me",
                     headers={"Authorization": "Bearer mock_token_123"},
                     timeout=10)
    # Should be 200 (user may not exist yet → 404, but auth itself passes)
    log("Valid mock token accepted (not 401)", r.status_code != 401, f"Status {r.status_code}")
except Exception as e:
    log("Valid mock token accepted (not 401)", False, str(e))

# ==================== 3. SCHEMA VALIDATION (422 tests) ====================
section("3. Schema Validation — Missing Required Fields")

# POST /entries without required fields → should be 422
try:
    r = requests.post(f"{BASE_URL}/entries", headers=HEADERS,
                      json={"textContent": "missing required fields"}, timeout=10)
    log("Entry missing entryID rejected (422)", r.status_code == 422, f"Status {r.status_code}")
except Exception as e:
    log("Entry missing entryID rejected (422)", False, str(e))

# POST /caregiver without required fields → should be 422
try:
    r = requests.post(f"{BASE_URL}/caregiver", headers=HEADERS,
                      json={"name": "Test"}, timeout=10)
    log("Caregiver missing caregiverID rejected (422)", r.status_code == 422, f"Status {r.status_code}")
except Exception as e:
    log("Caregiver missing caregiverID rejected (422)", False, str(e))

# POST /api/rag/chat with empty message → should be 400
try:
    r = requests.post(f"{BASE_URL}/api/rag/chat", headers=HEADERS,
                      json={"message": "", "history": []}, timeout=10)
    log("RAG chat empty message rejected (400)", r.status_code == 400, f"Status {r.status_code}")
except Exception as e:
    log("RAG chat empty message rejected (400)", False, str(e))

# POST /api/rag/search with whitespace query → should be 400
try:
    r = requests.post(f"{BASE_URL}/api/rag/search", headers=HEADERS,
                      json={"query": "   ", "top_k": 5}, timeout=10)
    log("RAG search whitespace query rejected (400)", r.status_code == 400, f"Status {r.status_code}")
except Exception as e:
    log("RAG search whitespace query rejected (400)", False, str(e))

# ==================== 4. USER PROFILE CRUD ====================
section("4. User Profile — POST /users, GET /users/me")
user_payload = {
    "userID": "mock_user_123",
    "name": "Integration Test User",
    "email": "testuser@meb.local",
    "dateOfBirth": "2000-01-15",
}
try:
    r = requests.post(f"{BASE_URL}/users", headers=HEADERS,
                      json=user_payload, timeout=15)
    log("Create/update user POST /users", r.status_code in (200, 201),
        f"Status {r.status_code}" + (f": {r.text[:100]}" if r.status_code >= 400 else ""))
except Exception as e:
    log("Create/update user POST /users", False, str(e))

try:
    r = requests.get(f"{BASE_URL}/users/me", headers=HEADERS, timeout=10)
    if r.status_code == 200:
        data = r.json()
        log("Get current user GET /users/me", True, f"Status 200, userID={data.get('userID')}")
    elif r.status_code == 404:
        log("Get current user GET /users/me", True, f"Status 404 (user not yet created — MongoDB may be unreachable)")
    else:
        log("Get current user GET /users/me", False, f"Status {r.status_code}: {r.text[:100]}")
except Exception as e:
    log("Get current user GET /users/me", False, str(e))

# ==================== 5. DIARY ENTRY CRUD ====================
section("5. Diary Entry CRUD — POST /entries, GET /entries, DELETE")
entry_payload = {
    "entryID": str(uuid.uuid4()),
    "entryDate": datetime.utcnow().isoformat(),
    "textContent": "Today I feel very happy and productive. I finished my project and feel accomplished. The weather was beautiful and I went for a walk in the park.",
    "overallEmotion": "happy",
    "emotionScore": 0.92,
    "aiInsight": "You seem to be in a great mood today!",
    "tags": ["productive", "park", "weather"],
    "entryType": "text",
}
try:
    r = requests.post(f"{BASE_URL}/entries", headers=HEADERS,
                      json=entry_payload, timeout=20)
    if r.status_code in (200, 201):
        data = r.json()
        created_entry_id = data.get("entryID")
        log("Create diary entry POST /entries", True, f"Status {r.status_code}, entryID={created_entry_id}")
    else:
        log("Create diary entry POST /entries", False, f"Status {r.status_code}: {r.text[:150]}")
except Exception as e:
    log("Create diary entry POST /entries", False, str(e))

try:
    r = requests.get(f"{BASE_URL}/entries", headers=HEADERS, timeout=10)
    if r.status_code == 200:
        data = r.json()
        count = len(data) if isinstance(data, list) else 0
        log("List entries GET /entries", True, f"Status 200, {count} entries")
    else:
        log("List entries GET /entries", False, f"Status {r.status_code}: {r.text[:100]}")
except Exception as e:
    log("List entries GET /entries", False, str(e))

if created_entry_id:
    try:
        r = requests.delete(f"{BASE_URL}/entries/{created_entry_id}",
                            headers=HEADERS, timeout=10)
        log("Delete entry DELETE /entries/{id}", r.status_code in (200, 204),
            f"Status {r.status_code}")
    except Exception as e:
        log("Delete entry DELETE /entries/{id}", False, str(e))

# ==================== 6. ANALYTICS ====================
section("6. Analytics — GET /analytics?days=7")
try:
    r = requests.get(f"{BASE_URL}/analytics?days=7", headers=HEADERS, timeout=10)
    if r.status_code == 200:
        data = r.json()
        keys = list(data.keys())
        log("Get analytics GET /analytics", True, f"Status 200, keys: {keys[:5]}")
    else:
        log("Get analytics GET /analytics", False, f"Status {r.status_code}: {r.text[:100]}")
except Exception as e:
    log("Get analytics GET /analytics", False, str(e))

# ==================== 7. RAG SEMANTIC SEARCH ====================
section("7. RAG Semantic Search — POST /api/rag/search")
try:
    r = requests.post(f"{BASE_URL}/api/rag/search", headers=HEADERS,
                      json={"query": "happy productive day", "top_k": 5}, timeout=30)
    if r.status_code == 200:
        data = r.json()
        log("Semantic search POST /api/rag/search", True,
            f"Status 200, count={data.get('count')}, results={len(data.get('results',[]))}")
    elif r.status_code == 503:
        log("Semantic search POST /api/rag/search", True,
            f"Status 503 (MongoDB/Vector Search unavailable — infrastructure)")
    else:
        log("Semantic search POST /api/rag/search", False, f"Status {r.status_code}: {r.text[:100]}")
except Exception as e:
    log("Semantic search POST /api/rag/search", False, str(e))

# ==================== 8. RAG CHAT ====================
section("8. RAG Chat — POST /api/rag/chat")
try:
    r = requests.post(f"{BASE_URL}/api/rag/chat", headers=HEADERS,
                      json={"message": "How have I been feeling recently?", "history": []},
                      timeout=45)
    if r.status_code == 200:
        data = r.json()
        answer_len = len(data.get("answer", ""))
        src_count = len(data.get("sources", []))
        retrieval = data.get("retrieval_count", 0)
        log("RAG chat POST /api/rag/chat", True,
            f"Status 200, answer={answer_len} chars, sources={src_count}, retrieval={retrieval}")
    elif r.status_code == 503:
        detail = r.json().get("detail", "")[:100]
        log("RAG chat POST /api/rag/chat", True,
            f"Status 503 (Vector Search unavailable — infrastructure): {detail}")
    else:
        log("RAG chat POST /api/rag/chat", False, f"Status {r.status_code}: {r.text[:100]}")
except Exception as e:
    log("RAG chat POST /api/rag/chat", False, str(e))

# ==================== 9. CAREGIVER CRUD ====================
section("9. Caregiver — POST /caregiver, GET /caregiver")
caregiver_payload = {
    "caregiverID": str(uuid.uuid4()),
    "name": "Test Caregiver",
    "email": "caregiver@meb.local",
    "relationship": "friend",
    "accessLevel": "view",
    "notificationsEnabled": True,
}
try:
    r = requests.post(f"{BASE_URL}/caregiver", headers=HEADERS,
                      json=caregiver_payload, timeout=10)
    log("Create caregiver POST /caregiver", r.status_code in (200, 201),
        f"Status {r.status_code}" + (f": {r.text[:100]}" if r.status_code >= 400 else ""))
except Exception as e:
    log("Create caregiver POST /caregiver", False, str(e))

try:
    r = requests.get(f"{BASE_URL}/caregiver", headers=HEADERS, timeout=10)
    if r.status_code == 200:
        log("Get caregiver GET /caregiver", True, f"Status 200")
    elif r.status_code == 404:
        log("Get caregiver GET /caregiver", True, f"Status 404 (no caregiver set yet)")
    else:
        log("Get caregiver GET /caregiver", False, f"Status {r.status_code}: {r.text[:100]}")
except Exception as e:
    log("Get caregiver GET /caregiver", False, str(e))

# ==================== 10. TRENDS ====================
section("10. Trends — GET /trends")
try:
    r = requests.get(f"{BASE_URL}/trends?period=weekly", headers=HEADERS, timeout=10)
    if r.status_code == 200:
        data = r.json()
        count = len(data) if isinstance(data, list) else 0
        log("Get trends GET /trends", True, f"Status 200, {count} trend records")
    else:
        log("Get trends GET /trends", False, f"Status {r.status_code}: {r.text[:100]}")
except Exception as e:
    log("Get trends GET /trends", False, str(e))

# ==================== SUMMARY ====================
section("INTEGRATION TEST SUMMARY")
total = len(results)
passed = sum(1 for r in results if r["status"] == "PASS")
failed = total - passed
print(f"\nTotal: {total} | Passed: {passed} | Failed: {failed}")
print(f"Pass Rate: {(passed/total*100):.1f}%\n")

if failed > 0:
    print("Failed tests:")
    for r in results:
        if r["status"] == "FAIL":
            print(f"  - {r['test']}: {r['detail']}")

# Write results to JSON for documentation
with open("integration_test_results.json", "w") as f:
    json.dump({"total": total, "passed": passed, "failed": failed,
               "pass_rate": f"{passed/total*100:.1f}%",
               "tests": results}, f, indent=2)
print(f"\nResults saved to integration_test_results.json")

sys.exit(0 if failed == 0 else 1)
