"""AI가 만든 글의 신고. 신고하는 글의 ID는 접속 기록에 남지 않게 본문으로 받는다."""
from uuid import UUID

from fastapi import APIRouter, Depends, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.dependencies import get_current_user_id, verify_admin_api_key
from app.schemas.answer_report import AdminAnswerReportResponse, AnswerReportCreate
from app.services import answer_report_service as service

router = APIRouter(prefix="/answer-reports", tags=["answer-reports"])
admin_router = APIRouter(prefix="/admin/answer-reports", tags=["admin"], dependencies=[Depends(verify_admin_api_key)])


@router.post("", status_code=status.HTTP_204_NO_CONTENT)
async def report_answer(
    body: AnswerReportCreate, user_id: UUID = Depends(get_current_user_id), db: AsyncSession = Depends(get_db),
):
    """처리 전에 같은 글을 다시 신고하면 앞의 신고를 고친다. 내 글이 아니면 404, 하루 한도를 넘으면 429."""
    await service.report(db, user_id, body)


@admin_router.get("", response_model=list[AdminAnswerReportResponse])
async def list_reports(db: AsyncSession = Depends(get_db)):
    """처리하지 않은 신고. 오래된 순."""
    return await service.list_reports(db)


@admin_router.post("/{report_id}/resolve", status_code=status.HTTP_204_NO_CONTENT)
async def resolve_report(report_id: UUID, db: AsyncSession = Depends(get_db)):
    await service.resolve_report(db, report_id)
