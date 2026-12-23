import secrets
from uuid import UUID
from fastapi import Depends, Header, HTTPException, status
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from app.database import get_db
from app.models.user import User
from app.utils.security import decode_token, is_current_token
from app.models.pet import Pet
from app.config import get_settings

security = HTTPBearer()


async def get_current_user(
    credentials: HTTPAuthorizationCredentials = Depends(security),
    db: AsyncSession = Depends(get_db),
) -> User:
    token = credentials.credentials
    payload = decode_token(token)

    if not payload or payload.get("type") != "access":
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid or expired token")

    user_id = payload.get("sub")
    if not user_id:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid token payload")

    result = await db.execute(select(User).where(User.id == UUID(user_id)))
    user = result.scalar_one_or_none()
    if not user:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="User not found")
    if not is_current_token(payload, user):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid or expired token")

    return user


async def get_current_user_id(current_user: User = Depends(get_current_user)) -> UUID:
    """user_id만 필요한 곳에서 쓴다."""
    return current_user.id


async def get_session_id(credentials: HTTPAuthorizationCredentials = Depends(security)) -> str:
    """이 요청을 보낸 로그인. 로그인을 확인하지는 않으므로 get_current_user와 함께 쓴다.

    세션이 적혀 있지 않은 예전 토큰이면 401이다. 앱은 토큰을 갱신하고 다시 보내며, 갱신한 토큰에는 적혀 있다.
    """
    session_id = (decode_token(credentials.credentials) or {}).get("sid")
    if not session_id:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid or expired token")
    return session_id


async def verify_pet_ownership(
    pet_id: UUID,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
) -> Pet:
    """pet_id가 현재 사용자 소유인지 검증. IDOR 방지."""
    result = await db.execute(
        select(Pet).where(Pet.id == pet_id, Pet.user_id == current_user.id)
    )
    pet = result.scalar_one_or_none()
    if not pet:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Pet not found")
    return pet


async def verify_admin_api_key(
    x_admin_api_key: str | None = Header(None, alias="X-Admin-API-Key"),
) -> None:
    """운영자 인증. 모든 관리 API가 이 의존성 하나를 쓴다.

    사용: APIRouter(prefix="/admin/...", dependencies=[Depends(verify_admin_api_key)])
    키를 설정하지 않은 서버에서는 관리 API가 닫혀 있다(503).
    """
    expected = get_settings().admin_api_key
    if not expected:
        raise HTTPException(status_code=status.HTTP_503_SERVICE_UNAVAILABLE, detail="Admin API not configured")
    if not secrets.compare_digest((x_admin_api_key or "").encode(), expected.encode()):
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Invalid admin API key")
