from fastapi import APIRouter, Depends
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.dependencies import get_current_user
from app.models.user import User
from app.schemas.first_use import FirstUseResponse, NicknameRequest, TermsRequest
from app.services import first_use_service

router = APIRouter(prefix="/users/me/first-use", tags=["first-use"])


async def _response(db: AsyncSession, user: User) -> dict:
    return {"next_step": await first_use_service.next_step(db, user.id)}


@router.get("", response_model=FirstUseResponse)
async def get_next_step(user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)):
    """앱을 켤 때 이어서 할 단계."""
    return await _response(db, user)


@router.post("/terms", response_model=FirstUseResponse)
async def agree_to_terms(
    request: TermsRequest, user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db),
):
    await first_use_service.agree(db, user, request.agreements)
    return await _response(db, user)


@router.post("/nickname", response_model=FirstUseResponse)
async def set_nickname(
    request: NicknameRequest, user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db),
):
    await first_use_service.set_nickname(db, user, request.nickname)
    return await _response(db, user)


@router.post("/reminder", response_model=FirstUseResponse)
async def finish_reminder(user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)):
    """알림 시간을 물었다. 고른 시간은 알림 설정으로 따로 저장한다. 여기서 첫 사용 흐름이 끝난다."""
    await first_use_service.mark(db, user.id, first_use_service.REMINDER)
    return await _response(db, user)
