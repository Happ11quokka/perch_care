from fastapi import APIRouter, BackgroundTasks, Depends, HTTPException, Request, status
from sqlalchemy.ext.asyncio import AsyncSession
from app.database import get_db
from app.limiter import client_ip, limiter
from app.schemas.auth import (
    SignUpRequest, SignupCodeRequest, VerifiedSignUpRequest, LoginRequest, TokenResponse, RefreshRequest,
    EmailStatusRequest, EmailStatusResponse,
    OAuthRequest, OAuthLoginResponse,
    ResetPasswordRequest, VerifyResetCodeRequest, UpdatePasswordRequest,
)
from app.services import auth_service
from app.services.visit_summary_service import language_of
from app.utils.security import verify_social_identity

router = APIRouter(prefix="/auth", tags=["auth"])


def _app_language(request: Request) -> str | None:
    """앱이 알려 준 언어. 출시된 앱은 로그인 전에 보내지 않아 None이고, 그때는 auth_service._mail_language가 정한다."""
    header = request.headers.get("Accept-Language")
    return language_of(header) if header else None


@router.post("/signup", response_model=TokenResponse)
@limiter.limit("5/minute")
async def signup(request: Request, body: SignUpRequest, db: AsyncSession = Depends(get_db)):
    """출시된 앱(2.1.1 이하)과 웹의 가입. 코드 단계가 없다. 새 앱은 /signup/verified를 쓴다."""
    return await auth_service.signup(db, body.email, body.password, body.nickname)


@router.post("/signup/code")
@limiter.limit("5/minute;20/hour")
async def request_signup_code(request: Request, body: SignupCodeRequest, db: AsyncSession = Depends(get_db)):
    """새 앱의 가입 1단계: 이메일로 6자리 코드를 보낸다. 가입한 주소면 409."""
    return await auth_service.request_signup_code(
        db, body.email, body.language or _app_language(request) or "ko", client_ip(request))


@router.post("/signup/verified", response_model=TokenResponse)
@limiter.limit("10/minute")
async def signup_verified(request: Request, body: VerifiedSignUpRequest, db: AsyncSession = Depends(get_db)):
    """새 앱의 가입 2단계: 코드가 맞으면 계정을 만들고 로그인한다."""
    return await auth_service.signup_verified(
        db, body.email, body.code, body.password, body.nickname, body.agreements)


@router.post("/login", response_model=TokenResponse)
@limiter.limit("10/minute")
async def login(request: Request, body: LoginRequest, db: AsyncSession = Depends(get_db)):
    return await auth_service.login(db, body.email, body.password, client_ip(request), body.terms_version)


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
async def oauth_login(
    provider: str, request: Request, body: OAuthRequest, background: BackgroundTasks,
    db: AsyncSession = Depends(get_db),
):
    try:
        identity = verify_social_identity(provider, body.id_token, body.access_token)
    except ValueError as e:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(e))
    if identity is None:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail=f"Invalid {provider} token")

    return await auth_service.oauth_login(
        db,
        background=background,
        provider=provider,
        provider_id=identity["sub"],
        email=identity["email"],
        # Apple은 첫 로그인 때만 앱을 통해 이름을 준다. 표시용이라 본문 값을 써도 된다.
        nickname=body.full_name or identity["name"],
        auto_link=body.auto_link,
        terms_version=body.terms_version,
        language=_app_language(request),
    )


@router.post("/reset-password")
@limiter.limit("3/minute")
async def reset_password(request: Request, body: ResetPasswordRequest, db: AsyncSession = Depends(get_db)):
    return await auth_service.request_password_reset(db, body.email, _app_language(request), client_ip(request))


@router.post("/verify-reset-code")
@limiter.limit("5/minute")
async def verify_reset_code(request: Request, body: VerifyResetCodeRequest, db: AsyncSession = Depends(get_db)):
    if not body.email:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Email is required")
    return await auth_service.verify_reset_code(db, body.email, body.code)


@router.post("/update-password")
@limiter.limit("5/minute")
async def update_password(
    request: Request, body: UpdatePasswordRequest, background: BackgroundTasks, db: AsyncSession = Depends(get_db),
):
    if not body.email:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Email is required")
    return await auth_service.update_password(
        db, body.email, body.code, body.new_password, client_ip(request), background,
        language=_app_language(request))
