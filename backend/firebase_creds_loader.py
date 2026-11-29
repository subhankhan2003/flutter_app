"""
Firebase credentials loader.

Supports two ways of providing Firebase Admin credentials:
  1. FIREBASE_CREDENTIALS_JSON environment variable (used on Render / production)
  2. firebase_credentials.json file in the project root (used for local development)

Never commit the JSON file or the env var value to version control.
"""

import os
import json
import tempfile


def get_firebase_credentials_path():
    """
    Returns the path to Firebase credentials.

    Priority:
      1. FIREBASE_CREDENTIALS_JSON env var (Render production)
      2. firebase_credentials.json file (local development)

    Returns None if neither is available.
    """
    creds_json = os.getenv("FIREBASE_CREDENTIALS_JSON")
    if creds_json and creds_json.strip():
        try:
            parsed = json.loads(creds_json)
            if not isinstance(parsed, dict):
                raise ValueError("FIREBASE_CREDENTIALS_JSON must be a JSON object")
        except json.JSONDecodeError as exc:
            raise ValueError("FIREBASE_CREDENTIALS_JSON is not valid JSON") from exc

        # Write to a temporary file for firebase_admin SDK
        temp_file = tempfile.NamedTemporaryFile(
            mode="w", suffix=".json", delete=False
        )
        json.dump(parsed, temp_file)
        temp_file.flush()
        temp_file.close()
        return temp_file.name

    if os.path.exists("firebase_credentials.json"):
        return "firebase_credentials.json"

    return None
