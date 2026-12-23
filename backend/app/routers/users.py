from datetime import datetime, timezone
from uuid import UUID

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import delete, func, select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload
from app.database import get_db
from app.dependencies import get_current_user, get_session_id
from app.models.user import User
from app.schemas.user import ProfileResponse, ProfileUpdateRequest, SocialAccountResponse, SocialAccountLinkRequest
from app.schemas.device_token import DeviceTokenCreate, DeviceTokenDelete
from app.schemas.notification_settings import NotificationSettingsResponse, NotificationSettingsUpdate
from app.schemas.streak import StreakResponse
from app.schemas.usage_stats import UsageStatsResponse, UsageStatsUpdate
from app.models.device_token import DeviceToken
from app.services import auth_service, notification_settings_service, streak_service, usage_stats_service, user_service
from app.utils.security import verify_social_identity

router = APIRouter(prefix="/users", tags=["users"])


@router.get("/me/profile", response_model=ProfileResponse)
async def get_my_profile(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(User)
        .where(User.id == current_user.id)
        .options(selectinload(User.social_accounts))
    )
    return result.scalar_one()


@router.put("/me/profile", response_model=ProfileResponse)
async def update_my_profile(
    request: ProfileUpdateRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    return await user_service.update_profile(db, current_user.id, request.nickname, request.avatar_url)


@router.post("/me/social-accounts", response_model=SocialAccountResponse)
async def link_social_account(
    request: SocialAccountLinkRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    try:
        identity = verify_social_identity(request.provider, request.id_token, request.access_token)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))
    if identity is None:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail=f"Invalid {request.provider} token")

    return await user_service.link_social_account(
        db,
        user_id=current_user.id,
        provider=request.provider,
        provider_id=identity["sub"],
        provider_email=identity["email"],
    )


@router.get("/me/social-accounts", response_model=list[SocialAccountResponse])
async def get_social_accounts(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    return await user_service.get_social_accounts(db, current_user.id)


@router.delete("/me", status_code=204)
async def delete_my_account(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    await user_service.delete_user(db, current_user.id)


@router.delete("/me/social-accounts/{provider}", status_code=204)
async def unlink_social_account(
    provider: str,
    account_id: UUID | None = None,
    current_user: User = Depends(get_current_user),
    session_id: str = Depends(get_session_id),
    db: AsyncSession = Depends(get_db),
):
    """이 기기만 로그인을 유지하고 다른 기기는 로그아웃된다."""
    await user_service.unlink_social_account(db, current_user.id, provider, session_id, account_id)


@router.post("/me/device-token", status_code=200)
async def register_device_token(
    request: DeviceTokenCreate,
    current_user: User = Depends(get_current_user),
    session_id: str = Depends(get_session_id),
    db: AsyncSession = Depends(get_db),
):
    """기기를 지금 로그인한 사용자에게 등록한다. 이전 사용자에게 남아 있던 등록은 지운다."""
    # 로그아웃되면서 지운 등록이 겹친 요청으로 되살아나지 않게 한다.
    await auth_service.lock_session(db, current_user)
    # 같은 기기의 등록이 겹쳐도 한 사용자에게만 남도록 차례로 처리한다.
    await db.execute(select(func.pg_advisory_xact_lock(func.hashtextextended(request.token, 0))))
    await db.execute(delete(DeviceToken).where(
        DeviceToken.token == request.token, DeviceToken.user_id != current_user.id,
    ))
    values = {"platform": request.platform, "language": request.language, "session_id": session_id,
              "updated_at": datetime.now(timezone.utc)}
    await db.execute(
        insert(DeviceToken)
        .values(user_id=current_user.id, token=request.token, **values)
        .on_conflict_do_update(index_elements=[DeviceToken.user_id, DeviceToken.token], set_=values)
    )
    return {"status": "ok"}


@router.delete("/me/device-token", status_code=204)
async def delete_device_token(
    request: DeviceTokenDelete,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Remove FCM device token (e.g. on logout)."""
    result = await db.execute(
        select(DeviceToken).where(
            DeviceToken.user_id == current_user.id,
            DeviceToken.token == request.token,
        )
    )
    token = result.scalar_one_or_none()
    if token:
        await db.delete(token)


@router.get("/me/notification-settings", response_model=NotificationSettingsResponse)
async def get_notification_settings(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    return await notification_settings_service.get_settings(db, current_user.id)


@router.put("/me/notification-settings", response_model=NotificationSettingsResponse)
async def update_notification_settings(
    request: NotificationSettingsUpdate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """보낸 항목만 바꾼다. 앱이 켜질 때 시간대와 언어도 이 경로로 보낸다."""
    return await notification_settings_service.update_settings(db, current_user, request)


@router.get("/me/usage-stats", response_model=UsageStatsResponse)
async def get_usage_stats(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """앱이 이용 통계를 모아도 되는지."""
    return await usage_stats_service.get(db, current_user)


@router.put("/me/usage-stats", response_model=UsageStatsResponse)
async def update_usage_stats(
    request: UsageStatsUpdate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    current_user.usage_stats_enabled = request.enabled
    return await usage_stats_service.get(db, current_user)


@router.get("/me/streak", response_model=StreakResponse)
async def get_my_streak(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    return await streak_service.get_streak(db, current_user)
