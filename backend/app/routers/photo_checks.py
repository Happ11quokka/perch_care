from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Request, status
from fastapi.security import HTTPAuthorizationCredentials

from app.config import get_settings
from app.database import async_session_factory
from app.dependencies import get_current_user, security, verify_pet_ownership
from app.limiter import KeyLimit
from app.schemas.photo_check import PhotoCheckResponse
from app.services import photo_check_service, photo_signs
from app.utils.photo import read_photo_form

router = APIRouter(prefix="/pets/{pet_id}/photo-checks", tags=["photo-checks"])

# 흐린 사진은 월 횟수를 쓰지 않지만 판정 비용은 든다. 같은 주소를 쓰는 사람끼리 나눠 쓰지 않게 사용자마다 센다.
_photo_limit = KeyLimit("photo-check", "10/minute;50/day")


@router.post("", response_model=PhotoCheckResponse)
async def check_photo(
    pet_id: UUID, request: Request, credentials: HTTPAuthorizationCredentials = Depends(security),
):
    """사진 확인. 멀티파트 image(필수), target(부위를 직접 고를 때만), language(ko·en·zh)."""
    # Depends로 쓰면 AI를 기다리는 동안 DB 연결을 쥐고 있으므로 직접 부른다.
    async with async_session_factory() as db:
        user = await get_current_user(credentials, db)
        await verify_pet_ownership(pet_id, user, db)
        user_id = user.id
    _photo_limit.hit(str(user_id))

    data, form = await read_photo_form(request, get_settings().max_upload_size)
    target, language = form.get("target"), form.get("language", "ko")
    if target is not None and target not in photo_signs.TARGETS:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY, "모르는 부위예요")
    if language not in photo_signs.LANGUAGES:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY, "모르는 언어예요")
    return await photo_check_service.check_photo(user_id, pet_id, data, target, language)
