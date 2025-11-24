from fastapi import Depends, HTTPException, status
from fastapi.security import APIKeyHeader
from api.auth import verify_token  # your JWT verification function

api_key_header = APIKeyHeader(name="Authorization", auto_error=True)

def get_current_user(token: str = Depends(api_key_header)):
    if not token.startswith("Bearer "):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED,
                            detail="Header Authorization invalide")
    jwt_token = token.split(" ")[1]
    try:
        decoded = verify_token(jwt_token)
    except Exception as e:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail=str(e))
    return decoded
