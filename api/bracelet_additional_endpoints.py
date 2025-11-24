"""
Ajouter à api/bracelet.py après le endpoint /scan
"""

@router.post("/token/refresh")
def refresh_access_token(request: RefreshTokenRequest):
    """
    🔄 Refresh Access Token
    
    Use refresh token to get a new access token without rescanning QR.
    
    **Request:**
    ```json
    {
      "refresh_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9..."
    }
    ```
    
    **Response:**
    ```json
    {
      "access_token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
      "token_type": "Bearer",
      "expires_in": 900
    }
    ```
    """
    try:
        # Verify refresh token
        decoded = verify_token(request.refresh_token)
        
        # Check token type
        if decoded.get("type") != "refresh":
            raise HTTPException(status_code=401, detail="Invalid token type. Use refresh token.")
        
        # Generate new access token
        bracelet_id = decoded.get("sub")
        contact_id = decoded.get("contact_id")
        new_access_token = create_session_token(bracelet_id, contact_id, duration_minutes=15)
        
        return {
            "access_token": new_access_token,
            "token_type": "Bearer",
            "expires_in": 900,
            "timestamp": datetime.utcnow().isoformat()
        }
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=401, detail=f"Failed to refresh token: {str(e)}")


@router.post("/logout")
def logout(authorization: str = Header(None)):
    """
    🚪 Logout / Revoke Token
    
    Invalidate the current access token (add to blacklist).
    
    **Request Header:**
    ```
    Authorization: Bearer <your_access_token>
    ```
    
    **Response:**
    ```json
    {
      "message": "Logged out successfully",
      "revoked_token": "eyJhbGc..."
    }
    ```
    """
    token = get_token_from_header(authorization)
    
    try:
        # Verify token is valid (not blacklisted yet)
        verify_token(token)
        
        # Add to blacklist
        revoke_token(token)
        
        return {
            "success": True,
            "message": "Logged out successfully. Token revoked.",
            "revoked_token": token[:20] + "..."  # Show only first 20 chars for security
        }
    except HTTPException as e:
        raise HTTPException(status_code=401, detail=f"Logout failed: {e.detail}")


@router.get("/verify")
def verify_session(authorization: str = Header(None)):
    """
    ✅ Verify Token
    
    Check if current token is valid (not expired, not blacklisted).
    
    **Request Header:**
    ```
    Authorization: Bearer <your_access_token>
    ```
    
    **Response:**
    ```json
    {
      "valid": true,
      "bracelet_id": "60f335...",
      "contact_id": "79",
      "expires_at": "2025-11-21T01:45:00.123456"
    }
    ```
    """
    token = get_token_from_header(authorization)
    
    try:
        decoded = verify_token(token)
        
        # Convert exp timestamp to ISO format
        exp_time = datetime.fromtimestamp(decoded.get("exp")).isoformat()
        
        return {
            "valid": True,
            "bracelet_id": decoded.get("sub"),
            "contact_id": decoded.get("contact_id"),
            "expires_at": exp_time,
            "message": "Token is valid"
        }
    except HTTPException as e:
        return {
            "valid": False,
            "message": e.detail,
            "error": str(e.detail)
        }
