import logging
from uuid import UUID
from sqlalchemy import delete, func, select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload
from fastapi import HTTPException, status
from fastapi.concurrency import run_in_threadpool
from app.models.password_reset_code import PasswordResetCode
from app.models.push_outbox import PushOutbox
from app.models.shelter import Shelter
from app.models.signup_code import SignupCode
from app.models.social_account import SocialAccount
from app.models.unlinked_login import UnlinkedLogin
from app.models.user import User
from app.services import auth_service, shelter_service
from app.utils.file_storage import delete_user_files

logger = logging.getLogger(__name__)

# 새 앱에서 로그인할 수 있는 소셜 계정.
LOGIN_PROVIDERS = ("apple", "google")


async def get_profile(db: AsyncSession, user_id: UUID) -> User:
    result = await db.execute(select(User).where(User.id == user_id))
    user = result.scalar_one_or_none()
    if not user:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User not found")
    return user


async def update_profile(db: AsyncSession, user_id: UUID, nickname: str | None = None, avatar_url: str | None = None) -> User:
    user = await get_profile(db, user_id)
    if nickname is not None:
        user.nickname = nickname
    if avatar_url is not None:
        user.avatar_url = avatar_url
    await db.flush()

    # social_accounts 관계를 eagerly load (ProfileResponse 직렬화에 필요)
    result = await db.execute(
        select(User)
        .where(User.id == user_id)
        .options(selectinload(User.social_accounts))
    )
    return result.scalar_one()


async def link_social_account(
    db: AsyncSession,
    user_id: UUID,
    provider: str,
    provider_id: str,
    provider_email: str | None = None,
) -> SocialAccount:
    # 소셜 토큰을 확인하는 사이에 이 로그인이 끝났으면 연결하지 않는다. 앱은 토큰을 갱신하고 다시 보낸다.
    user = await get_profile(db, user_id)
    version = user.token_version
    await db.refresh(user, with_for_update=True)
    if user.token_version != version:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid or expired token")

    # Check if this social account is already linked to any user
    result = await db.execute(
        select(SocialAccount).where(
            SocialAccount.provider == provider,
            SocialAccount.provider_id == provider_id,
        )
    )
    existing = result.scalar_one_or_none()
    if existing:
        if existing.user_id == user_id:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="This social account is already linked to your account",
            )
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="This social account is already linked to another user",
        )

    social_account = SocialAccount(
        user_id=user_id,
        provider=provider,
        provider_id=provider_id,
        provider_email=provider_email,
    )
    db.add(social_account)
    await db.execute(delete(UnlinkedLogin).where(
        UnlinkedLogin.provider == provider, UnlinkedLogin.provider_id == provider_id))
    await db.flush()
    return social_account


async def get_social_accounts(db: AsyncSession, user_id: UUID) -> list[SocialAccount]:
    result = await db.execute(
        select(SocialAccount).where(SocialAccount.user_id == user_id).order_by(SocialAccount.created_at)
    )
    return list(result.scalars().all())


async def delete_user(db: AsyncSession, user_id: UUID) -> None:
    """계정과 이 사용자의 데이터를 모두 지운다. 되돌릴 수 없다.

    새 표는 users나 pets를 ON DELETE CASCADE로 가리키면 여기서 함께 지워진다. 아닌 것은 여기서 직접 지운다.
    빠진 표가 있으면 test_account_deletion.py가 알려 준다.
    """
    user = await get_profile(db, user_id)

    # 쉼터는 줄이 남는다. 토큰을 지워 측정을 끊고 다음 사람이 등록할 수 있게 한다.
    shelters = await db.scalars(
        select(Shelter).where(Shelter.owner_id == user_id).order_by(Shelter.id).with_for_update()
    )
    for shelter in shelters.all():
        await shelter_service.release(db, shelter)
        shelter.timezone = shelter.last_seen_at = None

    # 사용자가 아니라 이메일로 남는 표.
    for codes in (SignupCode, PasswordResetCode):
        await db.execute(delete(codes).where(func.lower(codes.email) == user.email.lower()))

    # 이 사용자 때문에 다른 사람에게 갈 푸시. 앱 안 알림은 actor_id로 함께 지워진다.
    await db.execute(delete(PushOutbox).where(PushOutbox.data["actor_id"].astext == str(user_id)))

    await db.delete(user)
    await db.commit()

    # 지운 것이 확정된 뒤에 파일을 지운다. 실패하면 매일 도는 정리 작업이 다시 지운다.
    try:
        await run_in_threadpool(delete_user_files, str(user_id))
    except OSError:
        logger.exception("Could not delete uploaded files of a deleted account")


async def unlink_social_account(
    db: AsyncSession, user_id: UUID, provider: str, session_id: str, account_id: UUID | None = None
) -> None:
    """연결을 끊고 session_id 말고 다른 기기는 로그아웃한다. 끊은 계정으로 열어 둔 기기가 남지 않게 한다.

    account_id가 없으면 그 제공자의 계정을 모두 끊는다. 마지막 로그인 방법은 끊지 않는다.
    """
    user = await get_profile(db, user_id)
    # 두 연결을 동시에 끊어 로그인 방법이 하나도 남지 않는 일이 없게 한 줄로 세운다.
    await db.refresh(user, with_for_update=True)
    accounts = await get_social_accounts(db, user_id)
    removing = [a for a in accounts if a.provider == provider and account_id in (None, a.id)]
    if not removing:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"No linked {provider} account found",
        )
    # 새 앱에는 카카오 로그인이 없어 카카오만 남으면 들어올 수 없다.
    remaining = [a for a in accounts if a not in removing and a.provider in LOGIN_PROVIDERS]
    if not user.has_password and not remaining:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Cannot unlink the last login method")
    for account in removing:
        await db.delete(account)
    await auth_service.sign_out(db, user, keep_session_id=session_id)
