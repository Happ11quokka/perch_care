import secrets
from uuid import UUID
from datetime import datetime, timedelta, timezone
from sqlalchemy import select, exists, func, text
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload
from fastapi import HTTPException, status
from app.models.user import User
from app.models.pet import Pet
from app.models.social_account import SocialAccount
from app.models.password_reset_code import PasswordResetCode
from app.utils.security import hash_password, verify_password, create_access_token, create_refresh_token, decode_token

_MAX_RESET_ATTEMPTS = 5
# Advisory lock namespace (quota_service 100/101, demo_quota_service 102/103과 구분)
_LOCK_NS_PASSWORD_RESET = 104


async def _user_has_pets(db: AsyncSession, user_id: UUID) -> bool:
    """단일 EXISTS 쿼리로 펫 보유 여부만 빠르게 조회."""
    result = await db.execute(
        select(exists().where(Pet.user_id == user_id))
    )
    return bool(result.scalar())


async def _find_user_by_email(db: AsyncSession, email: str) -> User | None:
    """이메일로 계정을 찾는다. 똑같은 주소를 먼저 보고, 없으면 대소문자만 다른 가장 오래된 계정을 본다.

    가입할 때 적은 대소문자가 그대로 저장돼 있어서, 다르게 적으면 계정이 없는 것처럼 보였다.
    """
    email = email.strip()
    result = await db.execute(select(User).where(User.email == email))
    user = result.scalar_one_or_none()
    if user:
        return user
    result = await db.execute(
        select(User).where(func.lower(User.email) == email.lower()).order_by(User.created_at).limit(1)
    )
    return result.scalar_one_or_none()


async def _other_login_methods(db: AsyncSession, user: User, provider: str) -> list[str]:
    """[provider] 말고 이 계정에 로그인할 수 있는 방법. 같은 제공자의 다른 계정이 연결돼 있으면
    지금 쓴 계정으로는 들어갈 수 없으므로 뺀다."""
    result = await db.execute(select(SocialAccount.provider).where(SocialAccount.user_id == user.id))
    methods = sorted(set(result.scalars()) - {provider})
    return (["email"] if user.hashed_password else []) + methods


async def is_email_registered(db: AsyncSession, email: str) -> bool:
    return await _find_user_by_email(db, email) is not None


async def signup(db: AsyncSession, email: str, password: str, nickname: str | None = None) -> dict:
    existing = await db.execute(select(User).where(User.email == email))
    if existing.scalar_one_or_none():
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Signup failed")

    user = User(email=email, hashed_password=hash_password(password), nickname=nickname)
    db.add(user)
    await db.flush()

    return {
        "access_token": create_access_token(str(user.id)),
        "refresh_token": create_refresh_token(str(user.id)),
        "token_type": "bearer",
        "has_pets": False,
    }


async def login(db: AsyncSession, email: str, password: str) -> dict:
    user = await _find_user_by_email(db, email)

    if not user or not user.hashed_password or not verify_password(password, user.hashed_password):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid email or password")

    has_pets = await _user_has_pets(db, user.id)

    return {
        "access_token": create_access_token(str(user.id)),
        "refresh_token": create_refresh_token(str(user.id)),
        "token_type": "bearer",
        "has_pets": has_pets,
    }


async def refresh_tokens(db: AsyncSession, refresh_token: str) -> dict:
    payload = decode_token(refresh_token)
    if not payload or payload.get("type") != "refresh":
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid refresh token")

    user_id = payload.get("sub")
    result = await db.execute(select(User).where(User.id == UUID(user_id)))
    user = result.scalar_one_or_none()
    if not user:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="User not found")

    has_pets = await _user_has_pets(db, user.id)

    return {
        "access_token": create_access_token(str(user.id)),
        "refresh_token": create_refresh_token(str(user.id)),
        "token_type": "bearer",
        "has_pets": has_pets,
    }


async def oauth_login(db: AsyncSession, provider: str, provider_id: str, email: str | None = None, nickname: str | None = None, auto_link: bool = True) -> dict:
    # Look up by social account
    result = await db.execute(
        select(SocialAccount).where(
            SocialAccount.provider == provider,
            SocialAccount.provider_id == provider_id,
        )
    )
    social_account = result.scalar_one_or_none()

    if social_account:
        # Social account found - get user and return tokens
        result = await db.execute(select(User).where(User.id == social_account.user_id))
        user = result.scalar_one_or_none()
        if not user:
            raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="User not found")

        has_pets = await _user_has_pets(db, user.id)

        return {
            "status": "authenticated",
            "access_token": create_access_token(str(user.id)),
            "refresh_token": create_refresh_token(str(user.id)),
            "token_type": "bearer",
            "has_pets": has_pets,
        }

    # === Auto-create user for new OAuth users ===

    # Handle missing email
    if not email:
        # Kakao requires business app for email - return signup_required
        if provider == "kakao":
            return {
                "status": "signup_required",
                "provider": provider,
                "provider_id": provider_id,
                "provider_email": None,
            }
        # Apple/Google should always provide email, but fallback just in case
        email = f"{provider}_{provider_id}@oauth.placeholder"

    if not auto_link:
        # 새 앱: 다른 방법으로 가입한 계정에 연결하지 않고 원래 방법을 알려 준다.
        # email은 제공자가 본인 것이라고 확인한 주소라 이 요청자에게 알려 줘도 된다.
        registered = await _find_user_by_email(db, email)
        if registered:
            return {
                "status": "account_exists",
                "provider": provider,
                "provider_email": email,
                "login_methods": await _other_login_methods(db, registered, provider),
            }

    # Check if user with this email already exists
    result = await db.execute(select(User).where(User.email == email))
    existing_user = result.scalar_one_or_none()

    if existing_user:
        # Link social account to existing user
        new_social = SocialAccount(
            user_id=existing_user.id,
            provider=provider,
            provider_id=provider_id,
            provider_email=email,
        )
        db.add(new_social)
        await db.flush()

        has_pets = await _user_has_pets(db, existing_user.id)

        return {
            "status": "authenticated",
            "access_token": create_access_token(str(existing_user.id)),
            "refresh_token": create_refresh_token(str(existing_user.id)),
            "token_type": "bearer",
            "has_pets": has_pets,
        }

    # Create new user + social account
    final_nickname = nickname or email.split('@')[0]
    new_user = User(
        email=email,
        hashed_password=None,  # OAuth users don't have password
        nickname=final_nickname,
    )
    db.add(new_user)
    await db.flush()

    new_social = SocialAccount(
        user_id=new_user.id,
        provider=provider,
        provider_id=provider_id,
        provider_email=email,
    )
    db.add(new_social)
    await db.flush()

    return {
        "status": "authenticated",
        "access_token": create_access_token(str(new_user.id)),
        "refresh_token": create_refresh_token(str(new_user.id)),
        "token_type": "bearer",
        "has_pets": False,
    }


async def _get_reset_code(db: AsyncSession, email: str) -> PasswordResetCode | None:
    """이메일로 리셋 코드 조회. 같은 이메일의 요청은 트랜잭션이 끝날 때까지 한 번에 하나씩 처리한다."""
    await db.execute(
        text("SELECT pg_advisory_xact_lock(:ns, hashtext(:email))"),
        {"ns": _LOCK_NS_PASSWORD_RESET, "email": email},
    )
    result = await db.execute(
        select(PasswordResetCode).where(PasswordResetCode.email == email)
    )
    return result.scalar_one_or_none()


async def request_password_reset(db: AsyncSession, email: str) -> dict:
    """Generate a 6-digit reset code and store it in DB (10 min expiry)."""
    email = email.strip().lower()
    user = await _find_user_by_email(db, email)

    if not user:
        return {"message": "If that email exists, a reset code has been sent."}

    code = f"{secrets.randbelow(1000000):06d}"

    # 기존 코드가 있으면 교체 (upsert)
    existing = await _get_reset_code(db, email)
    if existing:
        existing.code = code
        existing.expires_at = datetime.now(timezone.utc) + timedelta(minutes=10)
        existing.attempts = 0
    else:
        db.add(PasswordResetCode(
            email=email,
            code=code,
            expires_at=datetime.now(timezone.utc) + timedelta(minutes=10),
        ))
    await db.flush()

    from app.utils.email import send_reset_code_email
    try:
        send_reset_code_email(user.email, code)
    except Exception as e:
        print(f"[ERROR] Failed to send email to {email}: {e}")

    return {"message": "If that email exists, a reset code has been sent."}


async def verify_reset_code(db: AsyncSession, email: str, code: str) -> dict:
    """Verify the reset code is valid and not expired. Max 5 attempts."""
    email = email.strip().lower()
    stored = await _get_reset_code(db, email)

    if not stored:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Invalid or expired reset code")

    if datetime.now(timezone.utc) > stored.expires_at:
        await db.delete(stored)
        await db.commit()
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Invalid or expired reset code")

    if stored.attempts >= _MAX_RESET_ATTEMPTS:
        await db.delete(stored)
        await db.commit()
        raise HTTPException(status_code=status.HTTP_429_TOO_MANY_REQUESTS, detail="Too many attempts. Please request a new code.")

    if stored.code != code:
        stored.attempts += 1
        await db.commit()
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Invalid or expired reset code")

    return {"message": "Code verified successfully"}


async def update_password(db: AsyncSession, email: str, code: str, new_password: str) -> dict:
    """Verify code again and update the user's password."""
    email = email.strip().lower()
    stored = await _get_reset_code(db, email)

    if not stored or datetime.now(timezone.utc) > stored.expires_at:
        if stored:
            await db.delete(stored)
            await db.commit()
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Invalid or expired reset code")

    if stored.attempts >= _MAX_RESET_ATTEMPTS:
        await db.delete(stored)
        await db.commit()
        raise HTTPException(status_code=status.HTTP_429_TOO_MANY_REQUESTS, detail="Too many attempts. Please request a new code.")

    if stored.code != code:
        stored.attempts += 1
        await db.commit()
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Invalid or expired reset code")

    user = await _find_user_by_email(db, email)
    if not user:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User not found")

    user.hashed_password = hash_password(new_password)
    await db.delete(stored)
    await db.flush()

    return {"message": "Password updated successfully"}
