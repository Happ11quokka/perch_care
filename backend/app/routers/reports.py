"""건강 리포트 웹 링크 공유 엔드포인트."""
import logging
from datetime import date, datetime, timedelta, timezone
from uuid import UUID

import jwt
from fastapi import APIRouter, Depends, HTTPException, Query, Request, status
from fastapi.responses import HTMLResponse
from slowapi import Limiter
from sqlalchemy.ext.asyncio import AsyncSession

from app.config import get_settings
from app.database import get_db
from app.dependencies import get_current_user, verify_pet_ownership
from app.limiter import client_ip
from app.models.pet import Pet
from app.models.user import User
from app.schemas.visit_summary import VisitSummary
from app.services import visit_summary_service
from app.services.report_service import generate_health_html, generate_vet_summary_html, message_html
from app.utils.security import decode_token

logger = logging.getLogger(__name__)


def _get_user_rate_limit_key(request: Request) -> str:
    auth_header = request.headers.get("Authorization", "")
    if auth_header.startswith("Bearer "):
        payload = decode_token(auth_header[7:])
        if payload and payload.get("sub"):
            return f"user:{payload['sub']}"
    return f"ip:{client_ip(request)}"


limiter = Limiter(key_func=_get_user_rate_limit_key)
router = APIRouter(prefix="/reports", tags=["reports"])

_SHARE_TOKEN_EXPIRE_DAYS = 7  # 앱의 visitSummary_shareNotice, visitSummary_shareText에도 적혀 있다

# 링크를 아는 사람만 보게 한다: 검색에 걸리지 않고, 다른 사이트에 주소가 넘어가지 않고, 저장되지 않는다.
# 화면에는 스크립트와 바깥 자료가 없다. 보호자가 쓴 글이 실행될 길도 막는다.
_PAGE_HEADERS = {
    "Cache-Control": "no-store",
    "Content-Security-Policy": "default-src 'none'; style-src 'unsafe-inline'; base-uri 'none'; "
                               "form-action 'none'; frame-ancestors 'none'",
    "Referrer-Policy": "no-referrer",
    "X-Content-Type-Options": "nosniff",
    "X-Robots-Tag": "noindex, nofollow",
}


def _page(html: str, status_code: int = 200) -> HTMLResponse:
    return HTMLResponse(content=html, status_code=status_code, headers=_PAGE_HEADERS)


def _create_share_token(
    pet_id: UUID,
    user_id: UUID,
    report_type: str,
    lang: str,
    date_from: date | None = None,
    date_to: date | None = None,
) -> str:
    settings = get_settings()
    payload = {
        "type": "report_share",
        "pet_id": str(pet_id),
        "user_id": str(user_id),
        "report_type": report_type,
        "lang": lang,
        "exp": datetime.now(timezone.utc) + timedelta(days=_SHARE_TOKEN_EXPIRE_DAYS),
    }
    if date_from:
        payload["date_from"] = date_from.isoformat()
    if date_to:
        payload["date_to"] = date_to.isoformat()
    return jwt.encode(payload, settings.jwt_secret, algorithm=settings.jwt_algorithm)


def _decode_share_token(token: str) -> dict:
    settings = get_settings()
    try:
        payload = jwt.decode(
            token, settings.jwt_secret, algorithms=[settings.jwt_algorithm]
        )
    except jwt.ExpiredSignatureError:
        raise HTTPException(status_code=410, detail="expired")
    except jwt.InvalidTokenError:
        raise HTTPException(status_code=400, detail="invalid_token")

    if payload.get("type") != "report_share":
        raise HTTPException(status_code=400, detail="invalid_token")
    return payload


def _share_url(request: Request, token: str) -> str:
    base_url = str(request.base_url).rstrip("/")
    # 프록시 뒤에서는 http로 보인다. 링크 자체가 열쇠라 암호화되지 않은 주소로 보내지 않는다.
    if request.headers.get("X-Forwarded-Proto") == "https" and base_url.startswith("http://"):
        base_url = "https://" + base_url.removeprefix("http://")
    return f"{base_url}{get_settings().api_v1_prefix}/reports/view/{token}"


@router.post("/share/health/{pet_id}")
@limiter.limit("10/minute")
async def share_health_report(
    pet_id: UUID,
    request: Request,
    date_from: date = Query(...),
    date_to: date = Query(...),
    pet: Pet = Depends(verify_pet_ownership),
    current_user: User = Depends(get_current_user),
):
    """건강 리포트 공유 링크 생성."""
    if date_to < date_from:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="date_to must be >= date_from",
        )
    if (date_to - date_from).days > 90:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Date range cannot exceed 90 days",
        )

    language = request.headers.get("Accept-Language", "ko").split(",")[0].split("-")[0]

    token = _create_share_token(
        pet_id=pet_id,
        user_id=current_user.id,
        report_type="health",
        lang=language,
        date_from=date_from,
        date_to=date_to,
    )

    return {"share_url": _share_url(request, token)}


@router.get("/vet-summary/{pet_id}", response_model=VisitSummary)
async def get_vet_summary(
    request: Request,
    until: date | None = Query(None),
    pet: Pet = Depends(verify_pet_ownership),
    db: AsyncSession = Depends(get_db),
):
    """앱 화면이 보여 줄 방문 요약. 같은 until로 공유하면 링크에도 같은 내용이 보인다."""
    start, end = visit_summary_service.period_until(until)
    language = visit_summary_service.language_of(request.headers.get("Accept-Language"), default="ko")
    return await visit_summary_service.get_visit_summary(db, pet.id, pet.user_id, start, end, language)


@router.post("/share/vet-summary/{pet_id}")
@limiter.limit("10/minute")
async def share_vet_summary(
    pet_id: UUID,
    request: Request,
    until: date | None = Query(None),
    pet: Pet = Depends(verify_pet_ownership),
    current_user: User = Depends(get_current_user),
):
    """병원 방문 요약 공유 링크 생성. until(기기의 오늘)은 새 앱만 보낸다."""
    language = request.headers.get("Accept-Language", "ko").split(",")[0].split("-")[0]

    # 공유 시점의 날짜 범위를 토큰에 스냅샷으로 저장
    if until:
        snapshot_from, snapshot_to = visit_summary_service.period_until(until)
    else:
        snapshot_to = date.today()
        snapshot_from = snapshot_to - timedelta(days=30)

    token = _create_share_token(
        pet_id=pet_id,
        user_id=current_user.id,
        report_type="vet_summary",
        lang=language,
        date_from=snapshot_from,
        date_to=snapshot_to,
    )

    return {"share_url": _share_url(request, token)}


def _broken_link_language(request: Request, token: str) -> str:
    """만료된 링크면 만든 사람이 고른 언어, 읽을 수 없는 링크면 여는 사람의 브라우저 언어."""
    settings = get_settings()
    try:
        payload = jwt.decode(token, settings.jwt_secret, algorithms=[settings.jwt_algorithm],
                             options={"verify_exp": False})
    except jwt.InvalidTokenError:
        payload = {}
    return visit_summary_service.language_of(payload.get("lang") or request.headers.get("Accept-Language"))


@router.get("/view/{token}", response_class=HTMLResponse)
async def view_report(
    token: str,
    request: Request,
    db: AsyncSession = Depends(get_db),
):
    """공유 토큰으로 리포트 HTML 렌더링 (공개 접근)."""
    try:
        payload = _decode_share_token(token)
    except HTTPException as e:
        kind = "expired" if e.detail == "expired" else "invalid"
        return _page(message_html(kind, _broken_link_language(request, token)), e.status_code)

    lang = payload.get("lang", "ko")
    page_lang = visit_summary_service.language_of(lang)
    try:
        pet_id = UUID(payload["pet_id"])
        user_id = UUID(payload["user_id"])
        report_type = payload["report_type"]
        if report_type == "health":
            date_from = date.fromisoformat(payload["date_from"])
            date_to = date.fromisoformat(payload["date_to"])
            html = await generate_health_html(
                db=db,
                pet_id=pet_id,
                user_id=user_id,
                date_from=date_from,
                date_to=date_to,
                language=lang,
            )
        elif report_type == "vet_summary":
            # 토큰에 저장된 날짜 스냅샷 사용 (없으면 서비스에서 최근 30일 폴백)
            vet_from = date.fromisoformat(payload["date_from"]) if "date_from" in payload else None
            vet_to = date.fromisoformat(payload["date_to"]) if "date_to" in payload else None
            html = await generate_vet_summary_html(
                db=db,
                pet_id=pet_id,
                user_id=user_id,
                language=lang,
                date_from=vet_from,
                date_to=vet_to,
                expires_at=datetime.fromtimestamp(payload["exp"], timezone.utc),
            )
        else:
            return _page(message_html("invalid", page_lang), 400)
    except HTTPException:
        return _page(message_html("not_found", page_lang), 404)
    except Exception:
        logger.exception("Error generating report HTML")
        return _page(message_html("error", page_lang), 500)

    return _page(html)
