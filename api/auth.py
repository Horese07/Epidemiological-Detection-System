from datetime import datetime, timedelta
from jose import jwt, JWTError
from fastapi import HTTPException
import json
import os

SECRET_JWT = "CHANGE_ME_SECRET"
ALGO = "HS256"
BLACKLIST_FILE = 'token_blacklist.json'

# Token blacklist for logout/revocation
def load_blacklist():
    """Load token blacklist from file."""
    if not os.path.exists(BLACKLIST_FILE):
        return []
    try:
        with open(BLACKLIST_FILE, 'r', encoding='utf-8') as f:
            return json.load(f)
    except:
        return []

def save_blacklist(blacklist):
    """Save token blacklist to file."""
    with open(BLACKLIST_FILE, 'w', encoding='utf-8') as f:
        json.dump(blacklist, f, indent=2)

def is_token_blacklisted(token: str) -> bool:
    """Check if token is in blacklist (revoked)."""
    blacklist = load_blacklist()
    return token in blacklist

def create_session_token(bracelet_id: str, contact_id: str = None, duration_minutes=15, role: str = "user"):
    """Create a JWT session token."""
    payload = {
        "sub": bracelet_id,  # Subject (unique identifier)
        "contact_id": contact_id,
        "role": role,  # Role: "user" or "admin"
        "iat": datetime.utcnow(),  # Issued at
        "exp": datetime.utcnow() + timedelta(minutes=duration_minutes)  # Expiration
    }
    return jwt.encode(payload, SECRET_JWT, algorithm=ALGO)

def verify_token(token: str):
    """Verify JWT token (check signature, expiration, and blacklist)."""
    # Check blacklist first
    if is_token_blacklisted(token):
        raise HTTPException(status_code=401, detail="Token has been revoked")
    
    try:
        decoded = jwt.decode(token, SECRET_JWT, algorithms=[ALGO])
        return decoded
    except JWTError as e:
        raise HTTPException(status_code=401, detail=f"Invalid or expired token: {str(e)}")

def revoke_token(token: str):
    """Add token to blacklist (logout/revocation)."""
    blacklist = load_blacklist()
    if token not in blacklist:
        blacklist.append(token)
        save_blacklist(blacklist)
    return True

def create_refresh_token(bracelet_id: str, contact_id: str = None, duration_days=7):
    """Create a refresh token (longer expiry, used to get new access token)."""
    payload = {
        "sub": bracelet_id,
        "contact_id": contact_id,
        "type": "refresh",
        "iat": datetime.utcnow(),
        "exp": datetime.utcnow() + timedelta(days=duration_days)
    }
    return jwt.encode(payload, SECRET_JWT, algorithm=ALGO)
