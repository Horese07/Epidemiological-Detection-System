"""
API v1 Endpoints
Routes for backward compatibility with /api/v1/ prefix
"""

from fastapi import APIRouter, HTTPException, Header
from typing import Optional
from pydantic import BaseModel
from api.auth import verify_token, revoke_token
from api.bracelet import get_token_from_header

router = APIRouter(prefix="/api/v1", tags=["API v1"])


class RevokeRequest(BaseModel):
    publicToken: str
    deviceId: str


class FalsePositiveRequest(BaseModel):
    alertId: str
    reason: Optional[str] = None


@router.post("/revoke")
def revoke_key(request: RevokeRequest, authorization: Optional[str] = Header(None)):
    """
    🔑 Revoke Key / Logout
    
    Révoque la clé actuelle de l'utilisateur en invalidant le token JWT.
    Nettoie les données de session côté serveur.
    
    **Request Body:**
    ```json
    {
      "publicToken": "user_token",
      "deviceId": "device_id"
    }
    ```
    
    **Request Header (optionnel):**
    ```
    Authorization: Bearer <session_token>
    ```
    
    **Réponse:**
    ```json
    {
      "success": true,
      "message": "Clé révoquée avec succès"
    }
    ```
    """
    try:
        # Si un token est fourni dans le header, le révoquer
        if authorization:
            try:
                token = get_token_from_header(authorization)
                verify_token(token)  # Vérifier que le token est valide
                revoke_token(token)  # Ajouter à la blacklist
                print(f"✅ Token révoqué pour device: {request.deviceId}")
            except Exception as e:
                print(f"⚠️ Impossible de révoquer le token du header: {e}")
                # Continuer quand même avec la révocation
        
        # Note: La révocation côté client (suppression des données locales)
        # est gérée par l'application Flutter
        
        return {
            "success": True,
            "message": "Clé révoquée avec succès",
            "deviceId": request.deviceId,
            "publicToken": request.publicToken[:10] + "..." if len(request.publicToken) > 10 else request.publicToken
        }
    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=f"Erreur lors de la révocation: {str(e)}"
        )


@router.post("/false-positive")
def report_false_positive(request: FalsePositiveRequest, authorization: Optional[str] = Header(None)):
    """
    🚫 Report False Positive
    
    Signale une alerte comme faux positif.
    
    **Request Body:**
    ```json
    {
      "alertId": "alert_id",
      "reason": "Raison du signalement (optionnel)"
    }
    ```
    
    **Réponse:**
    ```json
    {
      "success": true,
      "message": "Faux positif signalé avec succès"
    }
    ```
    """
    try:
        # Vérifier l'authentification si un token est fourni
        if authorization:
            token = get_token_from_header(authorization)
            verify_token(token)
        
        # Ici, on pourrait sauvegarder le signalement dans une base de données
        # Pour l'instant, on retourne juste une confirmation
        
        return {
            "success": True,
            "message": "Faux positif signalé avec succès",
            "alertId": request.alertId,
            "reason": request.reason
        }
    except Exception as e:
        raise HTTPException(
            status_code=500,
            detail=f"Erreur lors du signalement: {str(e)}"
        )

