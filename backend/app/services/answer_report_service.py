"""AI가 만든 글에 대한 신고."""
import json
from datetime import datetime, timedelta, timezone
from uuid import UUID

from fastapi import HTTPException, status
from sqlalchemy import func, select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import aliased

from app.models.ai_chat_message import AiChatMessage
from app.models.ai_chat_session import AiChatSession
from app.models.ai_health_check import AiHealthCheck
from app.models.answer_report import AnswerReport
from app.models.pet import Pet
from app.schemas.answer_report import AdminAnswerReportResponse, AnswerReportCreate

REPORTS_PER_DAY = 20  # 한 사람이 24시간 동안 새로 신고할 수 있는 글의 수


def _now() -> datetime:
    return datetime.now(timezone.utc)


async def report(db: AsyncSession, user_id: UUID, data: AnswerReportCreate) -> None:
    if data.answer_id:
        target = AnswerReport.message_id
        target_id = await db.scalar(
            select(AiChatMessage.id).join(AiChatSession, AiChatSession.id == AiChatMessage.session_id)
            .where(AiChatMessage.id == data.answer_id, AiChatMessage.role == "assistant", AiChatSession.user_id == user_id))
    else:
        target = AnswerReport.health_check_id
        target_id = await db.scalar(
            select(AiHealthCheck.id).join(Pet, Pet.id == AiHealthCheck.pet_id)
            .where(AiHealthCheck.id == data.photo_check_id, Pet.user_id == user_id))
    if target_id is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Answer not found")

    at = _now()
    already = await db.scalar(
        select(AnswerReport.id).where(target == target_id, AnswerReport.resolved_at.is_(None)))
    if already is None:
        recent = await db.scalar(select(func.count()).select_from(AnswerReport).where(
            AnswerReport.user_id == user_id, AnswerReport.reported_at > at - timedelta(days=1)))
        if recent >= REPORTS_PER_DAY:
            raise HTTPException(status_code=status.HTTP_429_TOO_MANY_REQUESTS, detail="Too many reports today")
    values = dict(kind=data.kind.value, detail=data.detail, reported_at=at)
    await db.execute(
        insert(AnswerReport)
        .values(user_id=user_id, **{target.key: target_id}, **values)
        .on_conflict_do_update(index_elements=[target.key], index_where=AnswerReport.resolved_at.is_(None), set_=values))


async def list_reports(db: AsyncSession) -> list[AdminAnswerReportResponse]:
    question = aliased(AiChatMessage)
    rows = await db.execute(
        select(AnswerReport, AiChatMessage.content, question.content, AiHealthCheck.result)
        .outerjoin(AiChatMessage, AiChatMessage.id == AnswerReport.message_id)
        .outerjoin(question, question.id == AiChatMessage.reply_to_id)
        .outerjoin(AiHealthCheck, AiHealthCheck.id == AnswerReport.health_check_id)
        .where(AnswerReport.resolved_at.is_(None)).order_by(AnswerReport.reported_at))
    return [
        AdminAnswerReportResponse(
            id=r.id, kind=r.kind, detail=r.detail, reported_at=r.reported_at,
            source="answer" if r.message_id else "photo", question=asked,
            text=answer if r.message_id else json.dumps(result, ensure_ascii=False, indent=2))
        for r, answer, asked, result in rows
    ]


async def resolve_report(db: AsyncSession, report_id: UUID) -> None:
    found = await db.get(AnswerReport, report_id)
    if found is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Report not found")
    found.resolved_at = found.resolved_at or _now()
