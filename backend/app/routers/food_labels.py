from fastapi import APIRouter, Depends, Request
from fastapi.security import HTTPAuthorizationCredentials
from sqlalchemy.ext.asyncio import AsyncSession

from app.config import get_settings
from app.database import async_session_factory, get_db
from app.dependencies import get_current_user, security
from app.models.user import User
from app.limiter import KeyLimit
from app.schemas.food_label import FoodLabelReadingResponse, FoodLabelUsage
from app.services import food_label_service
from app.utils.photo import read_photo_form

router = APIRouter(prefix="/food-label-readings", tags=["food"])

_reading_limit = KeyLimit("food-label", "10/minute")


@router.get("/", response_model=FoodLabelUsage, response_model_exclude_none=True)
async def get_usage(user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)):
    """오늘 성분표를 몇 번 더 읽을 수 있는지."""
    return await food_label_service.get_usage(db, user.id)


@router.post("/", response_model=FoodLabelReadingResponse, response_model_exclude_none=True)
async def read_label(request: Request, credentials: HTTPAuthorizationCredentials = Depends(security)):
    """성분표 사진에서 성분 8개를 읽는다. 멀티파트 image. 사진은 저장하지 않는다."""
    # Depends로 쓰면 AI를 기다리는 동안 DB 연결을 쥐고 있으므로 직접 부른다.
    async with async_session_factory() as db:
        user_id = (await get_current_user(credentials, db)).id
    _reading_limit.hit(str(user_id))
    data, _ = await read_photo_form(request, get_settings().max_upload_size)
    return await food_label_service.read_label(user_id, data)
