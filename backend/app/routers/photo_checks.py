from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, Request, status

from app.config import get_settings
from app.database import async_session_factory
from app.dependencies import get_current_user_id
from app.routers.health_checks import limiter
from app.schemas.photo_check import PhotoCheckResponse
from app.services import pet_service, photo_check_service, photo_signs
from app.utils.photo import read_photo_form

router = APIRouter(prefix="/pets/{pet_id}/photo-checks", tags=["photo-checks"])


@router.post("", response_model=PhotoCheckResponse)
@limiter.limit("10/minute;50/day")  # 흐린 사진은 월 횟수를 쓰지 않지만 판정 비용은 든다
async def check_photo(pet_id: UUID, request: Request, user_id: UUID = Depends(get_current_user_id)):
    """사진 확인. 멀티파트 image(필수), target(부위를 직접 고를 때만), language(ko·en·zh)."""
    async with async_session_factory() as db:
        await pet_service.get_pet_by_id(db, pet_id, user_id)  # 소유권 확인

    data, form = await read_photo_form(request, get_settings().max_upload_size)
    target, language = form.get("target"), form.get("language", "ko")
    if target is not None and target not in photo_signs.TARGETS:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY, "모르는 부위예요")
    if language not in photo_signs.LANGUAGES:
        raise HTTPException(status.HTTP_422_UNPROCESSABLE_ENTITY, "모르는 언어예요")
    return await photo_check_service.check_photo(user_id, pet_id, data, target, language)
