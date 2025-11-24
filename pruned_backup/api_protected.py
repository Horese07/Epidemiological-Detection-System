from fastapi import APIRouter, Depends, HTTPException
from api.dependencies import get_current_user
from data.database_reader import get_bracelet_data

router = APIRouter(prefix="/api/user", tags=["Protected"])

@router.get("/me")
def get_my_data(user_data: dict = Depends(get_current_user)):
    bracelet_id = user_data.get("bracelet_id")
    if not bracelet_id:
        raise HTTPException(status_code=404, detail="Bracelet ID non trouvé dans le token")

    return get_bracelet_data(bracelet_id)
