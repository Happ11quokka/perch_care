from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload
from app.database import get_db
from app.dependencies import get_current_user
from app.models.user import User
from app.schemas.user import ProfileResponse, ProfileUpdateRequest, SocialAccountResponse, SocialAccountLinkRequest
from app.schemas.device_token import DeviceTokenCreate, DeviceTokenDelete
from app.models.device_token import DeviceToken
from app.services import user_service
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
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    await user_service.unlink_social_account(db, current_user.id, provider)


@router.post("/me/device-token", status_code=200)
async def register_device_token(
    request: DeviceTokenCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Register or update FCM device token (upsert)."""
    result = await db.execute(
        select(DeviceToken).where(
            DeviceToken.user_id == current_user.id,
            DeviceToken.token == request.token,
        )
    )
    existing = result.scalar_one_or_none()
    if existing:
        existing.platform = request.platform
        existing.language = request.language
    else:
        db.add(DeviceToken(
            user_id=current_user.id,
            token=request.token,
            platform=request.platform,
            language=request.language,
        ))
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
