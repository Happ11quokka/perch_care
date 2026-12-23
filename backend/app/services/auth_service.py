import logging
import secrets
from uuid import UUID, uuid4
from datetime import datetime, timedelta, timezone
from sqlalchemy import delete, select, exists, func, text
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload
from fastapi import BackgroundTasks, HTTPException, status
from fastapi.concurrency import run_in_threadpool
from app.limiter import PlaceAndEmailLimit
from app.models.device_token import DeviceToken
from app.models.user import User
from app.models.pet import Pet
from app.models.social_account import SocialAccount
from app.models.password_reset_code import PasswordResetCode
from app.models.signup_code import SignupCode
from app.models.unlinked_login import UnlinkedLogin
from app.schemas.first_use import Agreement
from app.services import first_use_service
from app.utils.security import hash_password, verify_password, create_access_token, create_refresh_token, decode_token, is_current_token

logger = logging.getLogger(__name__)

_CODE_LIFETIME = timedelta(minutes=10)
_MAX_CODE_ATTEMPTS = 5
# Advisory lock namespaces (quota_service 100/101, demo_quota_service 102/103과 구분)
_CODE_LOCK_NS = {PasswordResetCode: 104, SignupCode: 105}
_CODE_NAME = {PasswordResetCode: "reset code", SignupCode: "signup code"}

# 코드를 새로 받는 횟수. 메일이 나가는 횟수라 로그인보다 적게 둔다.
_signup_code_limit, _reset_code_limit = (
    PlaceAndEmailLimit(action, per_place="5/hour;10/day", overall="25/hour;50/day")
    for action in ("signup-code", "reset-code"))
# 틀린 비밀번호의 수. 로그인하면 그곳의 수가, 비밀번호를 다시 만들면 합친 수까지 0이 된다.
_login_limit = PlaceAndEmailLimit("login", per_place="20/hour", overall="100/hour")


def _session(user: User, has_pets: bool, session_id: str | None = None) -> dict:
    """로그인·가입·갱신 응답의 토큰. 갱신이면 쓰던 session_id를 넘긴다."""
    session_id = session_id or uuid4().hex
    return {
        "access_token": create_access_token(str(user.id), user.token_version, session_id),
        "refresh_token": create_refresh_token(str(user.id), user.token_version, session_id),
        "token_type": "bearer",
        "has_pets": has_pets,
    }


async def _login_session(db: AsyncSession, user: User, terms_version: str | None = None) -> dict:
    """로그인 응답. 새 앱이 어디로 갈지 정하도록 첫 사용 흐름의 다음 단계도 담는다."""
    return {
        **_session(user, await _user_has_pets(db, user.id)),
        "next_step": await first_use_service.next_step(db, user.id, starting=True, terms_version=terms_version),
    }


async def sign_out(db: AsyncSession, user: User, *, keep_session_id: str | None = None) -> None:
    """모든 기기에서 로그아웃한다. keep_session_id를 주면 그 기기만 남긴다."""
    user.token_version = User.token_version + 1
    user.kept_session_id = keep_session_id
    # 로그아웃된 기기에는 푸시도 보내지 않는다. 앱은 다시 켜거나 로그인할 때 토큰을 다시 등록한다.
    devices = delete(DeviceToken).where(DeviceToken.user_id == user.id)
    if keep_session_id:
        devices = devices.where(DeviceToken.session_id.is_distinct_from(keep_session_id))
    await db.execute(devices)
    await db.flush()
    await db.refresh(user)


async def lock_user(db: AsyncSession, user: User) -> None:
    """사용자 줄을 잠그고 다시 읽는다. 로그인 방법을 바꾸는 일은 모두 이 잠금으로 한 줄로 세운다.

    AI 답을 기다리는 요청은 사용자를 가리키는 줄을 넣은 채 트랜잭션을 열어 둔다(외래 키의 FOR KEY SHARE).
    그것까지 기다리지 않게 FOR NO KEY UPDATE를 쓴다. 사용자를 지우거나 id, email을 바꾸는 곳에는 쓰지 않는다.
    """
    await db.refresh(user, with_for_update={"key_share": True})


async def lock_session(db: AsyncSession, user: User) -> None:
    """이 로그인으로 무엇을 저장하기 전에 부른다. 그 사이에 로그아웃됐으면 401이고, 앱은 토큰을 갱신하고 다시 보낸다.

    사용자 줄을 잠그므로 비밀번호를 다시 만드는 것처럼 로그인을 정리하는 일과 겹치지 않는다.
    """
    version = user.token_version
    await lock_user(db, user)
    if user.token_version != version:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid or expired token")


async def _set_password(db: AsyncSession, user: User, password: str) -> None:
    """비밀번호를 바꾸고 모든 기기에서 로그아웃한다. 비밀번호를 바꾸는 곳은 모두 이 함수를 쓴다.

    지금 기기만 로그인을 유지해야 하면 이 함수를 부른 뒤 _session()으로 새 토큰을 만들어 준다.
    """
    user.hashed_password = hash_password(password)
    await sign_out(db, user)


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


async def _mail_language(db: AsyncSession, language: str | None, user: User) -> str:
    """메일의 언어: 요청의 언어, 설정에 저장된 언어, 마지막에 등록한 기기의 언어, 한국어.

    출시된 앱은 로그인 전에 언어를 보내지 않고 기기에만 남긴다. sign_out이 기기를 지우기 전에 부른다.
    """
    return language or user.language or await db.scalar(
        select(DeviceToken.language).where(DeviceToken.user_id == user.id)
        .order_by(DeviceToken.updated_at.desc()).limit(1)
    ) or "ko"


async def _other_login_methods(db: AsyncSession, user: User, provider: str) -> list[str]:
    """[provider] 말고 이 계정에 로그인할 수 있는 방법. 같은 제공자의 다른 계정이 연결돼 있으면
    지금 쓴 계정으로는 들어갈 수 없으므로 뺀다."""
    result = await db.execute(select(SocialAccount.provider).where(SocialAccount.user_id == user.id))
    methods = sorted(set(result.scalars()) - {provider})
    return (["email"] if user.hashed_password else []) + methods


async def is_email_registered(db: AsyncSession, email: str) -> bool:
    return await _find_user_by_email(db, email) is not None


async def signup(db: AsyncSession, email: str, password: str, nickname: str | None = None) -> dict:
    if await is_email_registered(db, email):
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Signup failed")

    user = User(email=email, hashed_password=hash_password(password), nickname=nickname)
    db.add(user)
    await db.flush()

    return _session(user, has_pets=False)


async def request_signup_code(db: AsyncSession, email: str, language: str, place: str) -> dict:
    """가입할 이메일로 확인 코드를 보낸다. 계정은 아직 만들지 않는다."""
    _signup_code_limit.hit(email, place)
    if await is_email_registered(db, email):
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Signup failed")

    code = await _issue_code(db, SignupCode, email)
    # 가입을 마치지 않은 주소는 한 시간 뒤부터 지운다. 다른 요청이 쓰는 행은 기다리지 않고 건너뛴다.
    abandoned = (
        select(SignupCode.email)
        .where(SignupCode.expires_at < datetime.now(timezone.utc) - timedelta(hours=1))
        .with_for_update(skip_locked=True)
    )
    await db.execute(delete(SignupCode).where(SignupCode.email.in_(abandoned)))
    from app.utils.email import send_signup_code_email
    await _send_code(db, SignupCode, send_signup_code_email, email, code, language)
    return {"message": "Signup code sent"}


async def signup_verified(
    db: AsyncSession, email: str, code: str, password: str, nickname: str | None = None,
    agreements: list[Agreement] | None = None,
) -> dict:
    """코드로 이메일을 확인하고 계정을 만든다. 동의한 약관도 함께 남긴다."""
    stored = await _check_code(db, SignupCode, email, code)
    taken = HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Signup failed")
    if await is_email_registered(db, email):
        raise taken

    user = User(
        email=email,
        hashed_password=hash_password(password),
        nickname=nickname,
        email_verified_at=datetime.now(timezone.utc),
    )
    db.add(user)
    await db.delete(stored)
    try:
        await db.flush()
    except IntegrityError:
        # 그 사이에 같은 이메일로 다른 가입이 끝났다.
        raise taken

    if agreements:
        await first_use_service.agree(db, user, agreements)
    else:
        await first_use_service.mark(db, user.id)
    return await _login_session(db, user)


async def login(db: AsyncSession, email: str, password: str, place: str, terms_version: str | None = None) -> dict:
    user = await _find_user_by_email(db, email)

    # 여기부터 셀 때까지 await가 없어야 한다. 있으면 동시에 온 요청이 한도를 함께 지나간다.
    _login_limit.check(email, place)
    if not user or not user.hashed_password or not verify_password(password, user.hashed_password):
        _login_limit.count(email, place)
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid email or password")
    _login_limit.clear_place(email, place)

    return await _login_session(db, user, terms_version)


async def refresh_tokens(db: AsyncSession, refresh_token: str) -> dict:
    payload = decode_token(refresh_token)
    if not payload or payload.get("type") != "refresh":
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid refresh token")

    user_id = payload.get("sub")
    result = await db.execute(select(User).where(User.id == UUID(user_id)))
    user = result.scalar_one_or_none()
    if not user:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="User not found")
    if not is_current_token(payload, user):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid refresh token")

    has_pets = await _user_has_pets(db, user.id)

    return _session(user, has_pets, payload.get("sid"))


async def _remove_social_logins(db: AsyncSession, user: User) -> bool:
    """연결된 소셜 로그인을 모두 지운다. 지운 것이 있으면 True. 로그아웃은 부르는 쪽에서 한다.

    지운 소셜 로그인은 적어 둔다. 그 로그인으로 다시 들어오면 빈 새 계정을 만들지 않고 안내한다.
    """
    removed = await db.execute(
        delete(SocialAccount).where(SocialAccount.user_id == user.id)
        .returning(SocialAccount.provider, SocialAccount.provider_id))
    if rows := [{"provider": p, "provider_id": i, "user_id": user.id} for p, i in removed]:
        note = insert(UnlinkedLogin).values(rows)
        await db.execute(note.on_conflict_do_update(
            index_elements=["provider", "provider_id"], set_={"user_id": note.excluded.user_id}))
    return bool(rows)


async def _keep_only_the_next_login(db: AsyncSession, user: User) -> None:
    """비밀번호와 연결된 소셜 로그인을 모두 지우고 모든 기기에서 로그아웃한다. 바로 뒤에 새 로그인을 연결한다."""
    await _remove_social_logins(db, user)
    user.hashed_password = None
    await sign_out(db, user)


def _send_notice(name: str, send, *args: str) -> None:
    """이미 끝난 일을 알리는 메일이라, 못 보내도 기록만 남긴다."""
    try:
        send(*args)
    except Exception as e:
        logger.error("Failed to send %s notice: %s", name, type(e).__name__)


async def oauth_login(
    db: AsyncSession, provider: str, provider_id: str, background: BackgroundTasks, email: str | None = None,
    nickname: str | None = None, auto_link: bool = True, terms_version: str | None = None, language: str | None = None,
) -> dict:
    # 연결과 사용자를 한 번에 읽는다. 그 사이에 연결이 지워지고 로그아웃되면 여기서 만든 토큰도 끝난 것이 된다.
    result = await db.execute(
        select(User).join(SocialAccount, SocialAccount.user_id == User.id).where(
            SocialAccount.provider == provider,
            SocialAccount.provider_id == provider_id,
        )
    )
    user = result.scalar_one_or_none()

    if user:
        return {"status": "authenticated", **await _login_session(db, user, terms_version)}

    # === Auto-create user for new OAuth users ===

    provider_confirmed_email = bool(email)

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

    existing_user = await _find_user_by_email(db, email)

    if not auto_link:
        # 새 앱: 다른 방법으로 가입한 계정에 연결하지 않고 원래 방법을 알려 준다.
        # email은 제공자가 본인 것이라고 확인한 주소라 이 요청자에게 알려 줘도 된다.
        if existing_user:
            return {
                "status": "account_exists",
                "provider": provider,
                "provider_email": email,
                "login_methods": await _other_login_methods(db, existing_user, provider),
            }
        if await db.get(UnlinkedLogin, (provider, provider_id)):
            # 전에 연결돼 있던 계정에서 지운 로그인이다. 그 계정의 주인인지 알 수 없으므로
            # 이 로그인으로는 이제 들어갈 수 없다는 것만 알리고, 주소나 로그인 방법은 알려 주지 않는다.
            return {"status": "account_exists", "provider": provider, "provider_email": None, "login_methods": []}

    if existing_user:
        await lock_user(db, existing_user)
        unconfirmed = existing_user.email_verified_at is None
        if unconfirmed:
            language = await _mail_language(db, language, existing_user)
            # 가입할 때 주소를 확인하지 않아 전의 비밀번호와 로그인이 주소의 주인 것인지 알 수 없다.
            # 지금 들어온 사람은 주소를 확인받았으므로 이 로그인만 남긴다. 비밀번호는 메일로 다시 만들 수 있다.
            await _keep_only_the_next_login(db, existing_user)
            if provider_confirmed_email:
                # 남은 것은 주소를 확인받은 로그인뿐이다. 다음에 연결할 때는 지우지 않는다.
                existing_user.email_verified_at = datetime.now(timezone.utc)
        # Link social account to existing user
        new_social = SocialAccount(
            user_id=existing_user.id,
            provider=provider,
            provider_id=provider_id,
            provider_email=email,
        )
        db.add(new_social)
        # 전에 지운 로그인을 다시 연결한 것일 수 있다.
        await db.execute(delete(UnlinkedLogin).where(
            UnlinkedLogin.provider == provider, UnlinkedLogin.provider_id == provider_id))
        await db.flush()

        session = await _login_session(db, existing_user, terms_version)
        if unconfirmed and provider_confirmed_email:
            # 연결이 저장된 뒤에, 그리고 응답을 보낸 뒤에 메일을 보낸다.
            await db.commit()
            from app.utils.email import send_login_added_email
            background.add_task(
                _send_notice, "login added", send_login_added_email, existing_user.email, provider, language)
        return {"status": "authenticated", **session}

    # Create new user + social account
    # 새 앱은 바로 뒤에 이름을 묻는다. 친구에게 보일 이름이라 이메일 앞부분으로 채우지 않는다.
    final_nickname = nickname or (email.split('@')[0] if auto_link else None)
    new_user = User(
        email=email,
        hashed_password=None,  # OAuth users don't have password
        nickname=final_nickname,
        email_verified_at=datetime.now(timezone.utc) if provider_confirmed_email else None,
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

    if not auto_link:
        await first_use_service.mark(db, new_user.id)
    return {"status": "authenticated", **await _login_session(db, new_user, terms_version)}


async def _get_code(db: AsyncSession, model: type, email: str):
    """이메일로 코드를 찾는다. 같은 이메일의 요청은 트랜잭션이 끝날 때까지 한 번에 하나씩 처리한다."""
    await db.execute(
        text("SELECT pg_advisory_xact_lock(:ns, hashtext(:email))"),
        {"ns": _CODE_LOCK_NS[model], "email": email},
    )
    result = await db.execute(select(model).where(model.email == email))
    return result.scalar_one_or_none()


async def _issue_code(db: AsyncSession, model: type, email: str) -> str:
    """6자리 코드를 만들어 저장한다. 전에 보낸 코드는 쓸 수 없게 된다."""
    code = f"{secrets.randbelow(1000000):06d}"
    expires_at = datetime.now(timezone.utc) + _CODE_LIFETIME

    existing = await _get_code(db, model, email)
    if existing:
        existing.code = code
        existing.expires_at = expires_at
        existing.attempts = 0
    else:
        db.add(model(email=email, code=code, expires_at=expires_at))
    await db.flush()
    return code


async def _send_code(db: AsyncSession, model: type, send, to_email: str, code: str, language: str) -> None:
    """저장한 코드를 메일로 보낸다. 못 보냈으면 503이다.

    보내기 전에 커밋한다. 보내는 동안 DB 연결과 잠금을 잡고 있지 않고, 실패로 보였다가 늦게 도착한
    메일의 코드도 쓸 수 있다.
    """
    await db.commit()
    try:
        await run_in_threadpool(send, to_email, code, language)
    except Exception as e:
        logger.error("Failed to send %s: %s", _CODE_NAME[model], type(e).__name__)
        raise HTTPException(status_code=status.HTTP_503_SERVICE_UNAVAILABLE, detail="Failed to send email")


async def _check_code(db: AsyncSession, model: type, email: str, code: str):
    """코드가 맞으면 저장된 행을 돌려준다. 다섯 번 틀리면 새 코드를 받아야 한다."""
    invalid = HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=f"Invalid or expired {_CODE_NAME[model]}")
    stored = await _get_code(db, model, email)
    if not stored:
        raise invalid

    # 예외가 나면 get_db가 되돌리므로 삭제와 횟수는 먼저 커밋한다.
    if datetime.now(timezone.utc) > stored.expires_at:
        await db.delete(stored)
        await db.commit()
        raise invalid

    if stored.attempts >= _MAX_CODE_ATTEMPTS:
        await db.delete(stored)
        await db.commit()
        raise HTTPException(status_code=status.HTTP_429_TOO_MANY_REQUESTS, detail="Too many attempts. Please request a new code.")

    if stored.code != code:
        stored.attempts += 1
        await db.commit()
        raise invalid

    return stored


async def request_password_reset(db: AsyncSession, email: str, language: str | None, place: str) -> dict:
    """Generate a 6-digit reset code and store it in DB (10 min expiry)."""
    _reset_code_limit.hit(email, place)
    user = await _find_user_by_email(db, email)

    if not user:
        return {"message": "If that email exists, a reset code has been sent."}

    language = await _mail_language(db, language, user)
    # 저장된 주소로 적는다. 대소문자만 다른 두 계정이 있어도 코드는 메일을 받은 계정에만 쓸 수 있다.
    code = await _issue_code(db, PasswordResetCode, user.email)

    from app.utils.email import send_reset_code_email
    # 실패하면 503이다. 가입 여부는 /auth/email-status가 이미 알려 주는 만큼만 드러난다.
    await _send_code(db, PasswordResetCode, send_reset_code_email, user.email, code, language)
    return {"message": "If that email exists, a reset code has been sent."}


async def _check_reset_code(db: AsyncSession, email: str, code: str) -> tuple[PasswordResetCode, User | None]:
    user = await _find_user_by_email(db, email)
    return await _check_code(db, PasswordResetCode, user.email if user else email, code), user


async def verify_reset_code(db: AsyncSession, email: str, code: str) -> dict:
    """Verify the reset code is valid and not expired. Max 5 attempts."""
    await _check_reset_code(db, email, code)
    return {"message": "Code verified successfully"}


async def update_password(
    db: AsyncSession, email: str, code: str, new_password: str, place: str, background: BackgroundTasks,
    language: str | None = None,
) -> dict:
    """Verify code again and update the user's password. 모든 기기에서 로그아웃된다.

    이메일을 확인한 적 없는 계정이면 전에 연결된 소셜 로그인도 한 번 지우고 메일로 알린다.
    """
    stored, user = await _check_reset_code(db, email, code)
    if not user:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="User not found")

    await db.delete(stored)
    # 같은 때에 설정에서 연결하는 로그인이 정리를 비켜 가지 않게 한 줄로 세운다.
    await lock_user(db, user)
    language = await _mail_language(db, language, user)
    removed = False
    if user.email_verified_at is None:
        # 전에 연결한 사람이 주소의 주인인지 알 수 없다. 메일로 받은 코드를 쓴 지금부터는 확인된 주소다.
        removed = await _remove_social_logins(db, user)
        user.email_verified_at = datetime.now(timezone.utc)
    await _set_password(db, user, new_password)
    _login_limit.clear(email, place)
    if removed:
        # 바뀐 것이 저장된 뒤에, 그리고 응답을 보낸 뒤에 메일을 보낸다.
        await db.commit()
        from app.utils.email import send_password_reset_email
        background.add_task(_send_notice, "password reset", send_password_reset_email, user.email, language)

    return {"message": "Password updated successfully"}
