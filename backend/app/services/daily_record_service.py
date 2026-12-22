from uuid import UUID
from datetime import date, datetime, timezone
from sqlalchemy import case, delete, extract, func, select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.dialects.postgresql import insert
from fastapi import HTTPException, status
from app.models.daily_record import DailyRecord
from app.schemas.daily_record import DailyRecordCreate, DailyRecordEdit


async def get_all_records(db: AsyncSession, pet_id: UUID) -> list[DailyRecord]:
    result = await db.execute(
        select(DailyRecord).where(DailyRecord.pet_id == pet_id).order_by(DailyRecord.recorded_date.desc())
    )
    return list(result.scalars().all())


async def get_record_by_date(db: AsyncSession, pet_id: UUID, recorded_date: date) -> DailyRecord | None:
    result = await db.execute(
        select(DailyRecord).where(DailyRecord.pet_id == pet_id, DailyRecord.recorded_date == recorded_date)
    )
    return result.scalar_one_or_none()


async def get_records_by_month(db: AsyncSession, pet_id: UUID, year: int, month: int) -> list[DailyRecord]:
    result = await db.execute(
        select(DailyRecord)
        .where(
            DailyRecord.pet_id == pet_id,
            extract("year", DailyRecord.recorded_date) == year,
            extract("month", DailyRecord.recorded_date) == month,
        )
        .order_by(DailyRecord.recorded_date)
    )
    return list(result.scalars().all())


async def get_records_by_range(db: AsyncSession, pet_id: UUID, start: date, end: date) -> list[DailyRecord]:
    result = await db.execute(
        select(DailyRecord)
        .where(DailyRecord.pet_id == pet_id, DailyRecord.recorded_date >= start, DailyRecord.recorded_date <= end)
        .order_by(DailyRecord.recorded_date)
    )
    return list(result.scalars().all())


async def upsert_record(db: AsyncSession, pet_id: UUID, data: DailyRecordCreate) -> DailyRecord:
    """출시된 앱의 저장. 하루 기록 전체를 보낸 값으로 바꾼다."""
    stmt = insert(DailyRecord).values(
        pet_id=pet_id,
        recorded_date=data.recorded_date,
        notes=data.notes,
        mood=data.mood,
        activity_level=data.activity_level,
    )
    stmt = stmt.on_conflict_do_update(
        constraint="uq_daily_pet_date",
        set_={
            "notes": data.notes,
            "mood": data.mood,
            "activity_level": data.activity_level,
            # 이 문장에는 모델의 onupdate가 적용되지 않는다. edit_record가 이 시각으로 앞뒤를 가린다.
            "updated_at": datetime.now(timezone.utc),
        },
    )
    await db.execute(stmt)
    await db.flush()

    result = await db.execute(
        select(DailyRecord).where(DailyRecord.pet_id == pet_id, DailyRecord.recorded_date == data.recorded_date)
    )
    return result.scalar_one()


async def edit_record(db: AsyncSession, pet_id: UUID, recorded_date: date, data: DailyRecordEdit) -> DailyRecord:
    """새 앱의 저장. 보낸 항목만 바꾸고 출시된 앱이 적은 활동량 등은 남긴다.

    그사이 더 나중에 저장된 기록이 있으면 그 값을 덮지 않고 비어 있는 항목만 채운다.
    앱의 `DailyRecord.withNote`과 같은 규칙이다. 한쪽을 바꾸면 함께 바꾼다.
    """
    edited_at = min(data.edited_at, datetime.now(timezone.utc))
    values = data.model_dump(include={"mood", "notes"}, exclude_unset=True)

    is_latest = DailyRecord.updated_at <= edited_at
    stmt = insert(DailyRecord).values(
        pet_id=pet_id, recorded_date=recorded_date, updated_at=edited_at, **values)
    stmt = stmt.on_conflict_do_update(
        constraint="uq_daily_pet_date",
        set_={
            **{
                name: case((is_latest, stmt.excluded[name]),
                           else_=func.coalesce(getattr(DailyRecord, name), stmt.excluded[name]))
                for name in values
            },
            "updated_at": func.greatest(DailyRecord.updated_at, edited_at),
        },
    ).returning(DailyRecord)
    return (await db.execute(stmt, execution_options={"populate_existing": True})).scalar_one()


async def delete_record(db: AsyncSession, pet_id: UUID, record_id: UUID) -> None:
    result = await db.execute(select(DailyRecord).where(DailyRecord.id == record_id, DailyRecord.pet_id == pet_id))
    record = result.scalar_one_or_none()
    if not record:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Daily record not found")
    await db.delete(record)


async def delete_record_by_date(db: AsyncSession, pet_id: UUID, recorded_date: date) -> None:
    result = await db.execute(
        delete(DailyRecord).where(DailyRecord.pet_id == pet_id, DailyRecord.recorded_date == recorded_date)
    )
    if result.rowcount == 0:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Daily record not found")
