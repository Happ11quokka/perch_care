from fastapi import APIRouter, Depends, Request, Response
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.dependencies import get_current_user
from app.models.user import User
from app.schemas.record_export import RecordExportRequest
from app.services import record_export_service
from app.services.visit_summary_service import language_of

router = APIRouter(prefix="/exports", tags=["exports"])

_MEDIA_TYPES = {
    "xlsx": "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
    "csv": "text/csv; charset=utf-8",
}


@router.post("/records")
async def export_records(
    body: RecordExportRequest,
    request: Request,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """기록을 파일로 준다. 기록이 없으면 204, 너무 많으면 413. 파일은 서버에 남기지 않는다."""
    language = language_of(request.headers.get("Accept-Language"), default="ko")
    content = await record_export_service.export(db, current_user, body, language)
    if content is None:
        return Response(status_code=204)
    return Response(content, media_type=_MEDIA_TYPES[body.format], headers={
        "Content-Disposition": f'attachment; filename="perch-records.{body.format}"',
        "Cache-Control": "no-store",
        "X-Content-Type-Options": "nosniff",
    })
