"""지운 체중 측정과 끼니의 표시. 부르는 쪽이 새를 잠근 뒤에 쓴다."""
from datetime import date
from uuid import UUID

from fastapi import HTTPException, status
from sqlalchemy import exists, select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.deleted_record import DeletedRecord
from app.models.pet import Pet


async def mark(
    db: AsyncSession, pet_id: UUID, record_ids: list[UUID], recorded_date: date | None = None,
    entry_key: UUID | None = None,
) -> None:
    """서버가 모르는 ID도 적는다. 저장 요청이 삭제보다 늦게 도착할 수 있다."""
    if record_ids:
        await db.execute(insert(DeletedRecord).values([
            {"id": i, "pet_id": pet_id, "recorded_date": recorded_date, "entry_key": entry_key} for i in record_ids
        ]).on_conflict_do_nothing())


async def refuse_deleted(db: AsyncSession, user_id: UUID, record_id: UUID) -> None:
    """이 사용자가 지운 기록이면 410. 다른 새로 옮긴 뒤 지웠을 수 있어 사용자로 찾는다."""
    if await db.scalar(select(exists().where(
        DeletedRecord.id == record_id, DeletedRecord.pet_id == Pet.id, Pet.user_id == user_id,
    ))):
        raise HTTPException(status.HTTP_410_GONE, "Record was deleted")
