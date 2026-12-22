from fastapi import APIRouter, Depends, HTTPException, Request, status
from sqlalchemy.ext.asyncio import AsyncSession
from app.database import get_db
from app.limiter import limiter
from app.schemas.auth import (
    SignUpRequest, LoginRequest, TokenResponse, RefreshRequest,
    EmailStatusRequest, EmailStatusResponse,
    OAuthRequest, OAuthLoginResponse,
    ResetPasswordRequest, VerifyResetCodeRequest, UpdatePasswordRequest,
)
from app.services import auth_service
from app.utils.security import verify_social_identity

router = APIRouter(prefix="/auth", tags=["auth"])


@router.post("/signup", response_model=TokenResponse)
@limiter.limit("5/minute")
async def signup(request: Request, body: SignUpRequest, db: AsyncSession = Depends(get_db)):
    return await auth_service.signup(db, body.email, body.password, body.nickname)


@router.post("/login", response_model=TokenResponse)
@limiter.limit("10/minute")
async def login(request: Request, body: LoginRequest, db: AsyncSession = Depends(get_db)):
    return await auth_service.login(db, body.email, body.password)


@router.post("/email-status", response_model=EmailStatusResponse)
@limiter.limit("10/minute")
async def email_status(request: Request, body: EmailStatusRequest, db: AsyncSession = Depends(get_db)):
    """새 앱이 이메일을 먼저 받아 로그인과 가입 중 어디로 보낼지 정한다."""
    return {"registered": await auth_service.is_email_registered(db, body.email)}


@router.post("/refresh", response_model=TokenResponse)
async def refresh(body: RefreshRequest, db: AsyncSession = Depends(get_db)):
    return await auth_service.refresh_tokens(db, body.refresh_token)


@router.post("/oauth/{provider}", response_model=OAuthLoginResponse)
@limiter.limit("10/minute")
async def oauth_login(provider: str, request: Request, body: OAuthRequest, db: AsyncSession = Depends(get_db)):
    try:
        identity = verify_social_identity(provider, body.id_token, body.access_token)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))
    if identity is None:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail=f"Invalid {provider} token")

    return await auth_service.oauth_login(
        db,
        provider=provider,
        provider_id=identity["sub"],
        email=identity["email"],
        # Apple은 첫 로그인 때만 앱을 통해 이름을 준다. 표시용이라 본문 값을 써도 된다.
        nickname=body.full_name or identity["name"],
        auto_link=body.auto_link,
    )


@router.post("/reset-password")
@limiter.limit("3/minute")
async def reset_password(request: Request, body: ResetPasswordRequest, db: AsyncSession = Depends(get_db)):
    return await auth_service.request_password_reset(db, body.email)


@router.post("/verify-reset-code")
@limiter.limit("5/minute")
async def verify_reset_code(request: Request, body: VerifyResetCodeRequest, db: AsyncSession = Depends(get_db)):
    if not body.email:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Email is required")
    return await auth_service.verify_reset_code(db, body.email, body.code)


@router.post("/update-password")
@limiter.limit("5/minute")
async def update_password(request: Request, body: UpdatePasswordRequest, db: AsyncSession = Depends(get_db)):
    if not body.email:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Email is required")
    return await auth_service.update_password(db, body.email, body.code, body.new_password)
