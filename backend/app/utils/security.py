import base64
import logging
from datetime import datetime, timedelta, timezone
from jose import JWTError, jwt
import bcrypt
import httpx
from google.oauth2 import id_token as google_id_token
from google.auth.transport import requests as google_requests
from cryptography.hazmat.primitives.asymmetric.rsa import RSAPublicNumbers
from cryptography.hazmat.backends import default_backend
from app.config import get_settings
from app.models.user import User

logger = logging.getLogger(__name__)
settings = get_settings()


def _base64url_decode(data: str) -> bytes:
    """Base64 URL-safe decode with padding fix."""
    # Add padding if needed
    padding = 4 - len(data) % 4
    if padding != 4:
        data += "=" * padding
    return base64.urlsafe_b64decode(data)


def hash_password(password: str) -> str:
    return bcrypt.hashpw(password.encode("utf-8"), bcrypt.gensalt()).decode("utf-8")


def verify_password(plain_password: str, hashed_password: str) -> bool:
    return bcrypt.checkpw(plain_password.encode("utf-8"), hashed_password.encode("utf-8"))


def create_access_token(user_id: str, token_version: int, session_id: str) -> str:
    """session_id는 로그인마다 다르고, 토큰을 갱신해도 그대로다."""
    expire = datetime.now(timezone.utc) + timedelta(minutes=settings.access_token_expire_minutes)
    payload = {"sub": user_id, "exp": expire, "iat": datetime.now(timezone.utc), "type": "access",
               "ver": token_version, "sid": session_id}
    return jwt.encode(payload, settings.jwt_secret, algorithm=settings.jwt_algorithm)


def create_refresh_token(user_id: str, token_version: int, session_id: str) -> str:
    expire = datetime.now(timezone.utc) + timedelta(days=settings.refresh_token_expire_days)
    payload = {"sub": user_id, "exp": expire, "iat": datetime.now(timezone.utc), "type": "refresh",
               "ver": token_version, "sid": session_id}
    return jwt.encode(payload, settings.jwt_secret, algorithm=settings.jwt_algorithm)


def decode_token(token: str) -> dict | None:
    try:
        payload = jwt.decode(token, settings.jwt_secret, algorithms=[settings.jwt_algorithm])
        return payload
    except JWTError:
        return None


def is_current_token(payload: dict, user: User) -> bool:
    """로그아웃된 토큰이면 False. 버전이 없던 때의 토큰은 0으로 본다."""
    if payload.get("ver", 0) == user.token_version:
        return True
    return user.kept_session_id is not None and payload.get("sid") == user.kept_session_id


def verify_kakao_access_token(token: str) -> dict | None:
    """Verify Kakao access token by calling Kakao user info API.

    Returns dict with 'sub' (user id) and 'email' on success, None on failure.
    카카오가 인증하지 않은 이메일은 본인 것이라는 보장이 없어 None으로 돌려준다.
    """
    try:
        resp = httpx.get(
            "https://kapi.kakao.com/v2/user/me",
            headers={"Authorization": f"Bearer {token}"},
            timeout=10,
        )
        if resp.status_code != 200:
            return None
        data = resp.json()
        user_id = str(data.get("id", ""))
        if not user_id:
            return None
        email = None
        kakao_account = data.get("kakao_account")
        if (
            kakao_account
            and kakao_account.get("is_email_valid") is True
            and kakao_account.get("is_email_verified") is True
        ):
            email = kakao_account.get("email")
        return {"sub": user_id, "email": email}
    except Exception:
        return None


def _get_apple_public_key(kid: str):
    """Fetch Apple's public keys and return the matching RSA public key."""
    resp = httpx.get("https://appleid.apple.com/auth/keys", timeout=10)
    resp.raise_for_status()
    keys = resp.json().get("keys", [])
    for key_data in keys:
        if key_data["kid"] == kid:
            n = int.from_bytes(_base64url_decode(key_data["n"]), "big")
            e = int.from_bytes(_base64url_decode(key_data["e"]), "big")
            return RSAPublicNumbers(e, n).public_key(default_backend())
    return None


def verify_apple_id_token(token: str) -> dict | None:
    """Verify Apple ID token and return user info (sub, email).

    Returns dict with 'sub' (Apple user id) and 'email' on success, None on failure.
    """
    try:
        # APPLE_CLIENT_ID 설정 확인
        if not settings.apple_client_id:
            logger.error("APPLE_CLIENT_ID is not configured in environment variables")
            return None

        headers = jwt.get_unverified_header(token)
        kid = headers.get("kid")
        if not kid:
            logger.warning("Apple ID token missing 'kid' header")
            return None

        public_key = _get_apple_public_key(kid)
        if not public_key:
            logger.warning(f"Could not find Apple public key for kid: {kid}")
            return None

        payload = jwt.decode(
            token,
            public_key,
            algorithms=["RS256"],
            audience=settings.apple_client_id,
            issuer="https://appleid.apple.com",
        )

        sub = payload.get("sub")
        if not sub:
            logger.warning("Apple ID token missing 'sub' claim")
            return None

        logger.info(f"Apple ID token verified successfully for sub: {sub[:8]}...")
        return {
            "sub": sub,
            "email": payload.get("email"),
            "email_verified": payload.get("email_verified", True),
        }
    except jwt.ExpiredSignatureError:
        logger.warning("Apple ID token has expired")
        return None
    except jwt.JWTClaimsError as e:
        logger.warning(f"Apple ID token claims error: {e}")
        return None
    except Exception as e:
        logger.error(f"Unexpected error verifying Apple ID token: {e}")
        return None


def google_audiences() -> list[str]:
    """우리 앱이 받은 Google 토큰의 받는 곳. 빈 값은 빼서, 설정이 없을 때 아무 토큰이나 받지 않게 한다."""
    return [a for a in (settings.google_client_id, settings.google_android_audience) if a]


def verify_google_id_token(token: str) -> dict | None:
    """Verify Google ID token and return user info (sub, email, etc.)."""
    try:
        idinfo = google_id_token.verify_oauth2_token(
            token,
            google_requests.Request(),
            audience=google_audiences(),
        )
        return idinfo
    except Exception:
        return None


def verify_social_identity(provider: str, id_token: str | None, access_token: str | None) -> dict | None:
    """소셜 토큰을 검증해 신원(sub, email, name)을 돌려준다. 검증 실패면 None.

    email은 제공자가 인증한 값만 담는다. 계정 매칭에는 반드시 이 값을 쓰고,
    요청 본문의 email / provider_id는 쓰지 않는다 (본문은 누구나 바꿀 수 있다).
    지원하지 않는 제공자이거나 토큰이 없으면 ValueError.
    """
    if provider == "google" and id_token:
        info = verify_google_id_token(id_token)
    elif provider == "apple" and id_token:
        info = verify_apple_id_token(id_token)
    elif provider == "kakao" and access_token:
        info = verify_kakao_access_token(access_token)
    else:
        raise ValueError("Unsupported provider or missing credentials")

    if not info or not info.get("sub"):
        return None
    email = info.get("email")
    # Google은 bool, Apple은 bool 또는 문자열로 준다. 명시적으로 미인증이면 버린다.
    if str(info.get("email_verified", True)).lower() != "true":
        email = None
    return {"sub": str(info["sub"]), "email": email, "name": info.get("name")}
