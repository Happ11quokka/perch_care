"""건강 리포트 HTML 생성 서비스.

Jinja2 HTML 템플릿 렌더링 → 웹 링크 공유용.
"""
import logging
from datetime import date, datetime, timezone
from pathlib import Path
from uuid import UUID

from fastapi import HTTPException, status
from jinja2 import Environment, FileSystemLoader
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.pet import Pet
from app.schemas.visit_summary import VisitSummary
from app.services import (
    bhi_service,
    daily_record_service,
    food_record_service,
    health_check_service,
    visit_summary_service,
    water_record_service,
    weight_service,
)

logger = logging.getLogger(__name__)

_TEMPLATE_DIR = Path(__file__).resolve().parent.parent / "templates" / "reports"
_jinja_env = Environment(
    loader=FileSystemLoader(str(_TEMPLATE_DIR)),
    autoescape=True,
)


async def _get_pet_with_owner_check(
    db: AsyncSession, pet_id: UUID, user_id: UUID
) -> Pet:
    result = await db.execute(
        select(Pet).where(Pet.id == pet_id, Pet.user_id == user_id)
    )
    pet = result.scalar_one_or_none()
    if not pet:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Pet not found",
        )
    return pet


async def generate_health_html(
    db: AsyncSession,
    pet_id: UUID,
    user_id: UUID,
    date_from: date,
    date_to: date,
    language: str = "ko",
) -> str:
    """건강 리포트 HTML 생성 (date_from ~ date_to)."""
    pet = await _get_pet_with_owner_check(db, pet_id, user_id)

    weights = await weight_service.get_records_by_range(db, pet_id, date_from, date_to)
    foods = await food_record_service.get_records_by_range(db, pet_id, date_from, date_to)
    waters = await water_record_service.get_records_by_range(db, pet_id, date_from, date_to)
    dailies = await daily_record_service.get_records_by_range(db, pet_id, date_from, date_to)

    dt_from = datetime.combine(date_from, datetime.min.time(), tzinfo=timezone.utc)
    dt_to = datetime.combine(date_to, datetime.max.time(), tzinfo=timezone.utc)
    health_checks = await health_check_service.get_checks_by_date_range(
        db, pet_id, dt_from, dt_to
    )

    bhi = None
    try:
        bhi = await bhi_service.calculate_bhi(db, pet_id, date_to)
    except Exception:
        logger.warning("BHI calculation failed for health report, skipping")

    template = _jinja_env.get_template("health_report.html")
    return template.render(
        pet=pet,
        date_from=date_from,
        date_to=date_to,
        weights=weights,
        foods=foods,
        waters=waters,
        dailies=dailies,
        health_checks=health_checks,
        bhi=bhi,
        generated_at=datetime.now(timezone.utc),
        lang=language,
    )


async def generate_vet_summary_html(
    db: AsyncSession,
    pet_id: UUID,
    user_id: UUID,
    language: str = "ko",
    date_from: date | None = None,
    date_to: date | None = None,
    expires_at: datetime | None = None,
) -> str:
    """병원 방문 요약 링크의 화면. 내용은 visit_summary_service가 정한다.

    date_from/date_to가 지정되면 해당 기간 사용, 없으면 최근 30일.
    """
    start, end = visit_summary_service.period_until(date_to)
    if date_from and date_to:
        start, end = date_from, date_to

    language = visit_summary_service.language_of(language)
    summary = await visit_summary_service.get_visit_summary(db, pet_id, user_id, start, end, language)
    if summary is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Pet not found")

    return _jinja_env.get_template("vet_summary.html").render(
        s=summary,
        chart=_weight_chart(summary),
        expires_on=expires_at.date() if expires_at else None,
        lang=language,
    )


def _weight_chart(summary: VisitSummary) -> dict | None:
    """그래프의 좌표. 가로는 실제 날짜 간격이다. 사흘 이상 잰 때만 그린다."""
    if len(summary.weights) < 3:
        return None
    width, top, bottom = 600, 16, 164
    values = [day.weight for day in summary.weights]
    # 1~2%의 평소 변동이 큰 변화처럼 보이지 않게, 세로 범위는 적어도 체중의 10%로 둔다.
    middle = (min(values) + max(values)) / 2
    half = max((max(values) - min(values)) / 2 * 1.2, middle * 0.05)
    span = max((summary.end - summary.start).days, 1)
    points = [
        (round((day.date - summary.start).days / span * width, 1),
         round(top + (middle + half - day.weight) / (2 * half) * (bottom - top), 1))
        for day in summary.weights
    ]
    return {"points": points, "high": middle + half, "low": middle - half, "top": top, "bottom": bottom}


def message_html(kind: str, language: str) -> str:
    """요약이나 리포트 대신 보여 주는 안내. kind: expired, invalid, not_found, error."""
    return _jinja_env.get_template("message.html").render(kind=kind, lang=language)
