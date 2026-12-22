"""체중. weight_measurements에 잰 값을 모두 쌓고, weight_records에 하루 대표값 하나를 둔다.

출시된 앱과 건강 점수는 weight_records만 본다. 측정을 바꾸는 함수는 모두
`lock_weights` → 측정 변경 → `refresh_daily` 순서를 지킨다.
"""
from collections.abc import Collection
from uuid import UUID
from datetime import date, datetime, time, timezone
from sqlalchemy import select, delete, func, extract, text, update
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.dialects.postgresql import insert
from fastapi import HTTPException, status
from app.models.pet import Pet
from app.models.weight_measurement import MANUAL, SHELTER, WeightMeasurement
from app.models.weight_record import WeightRecord
from app.schemas.weight import WeightMeasurementCreate, WeightRecordCreate


async def get_all_records(db: AsyncSession, pet_id: UUID) -> list[WeightRecord]:
    result = await db.execute(
        select(WeightRecord).where(WeightRecord.pet_id == pet_id).order_by(WeightRecord.recorded_date.desc())
    )
    return list(result.scalars().all())


async def get_record_by_date(db: AsyncSession, pet_id: UUID, recorded_date: date) -> WeightRecord | None:
    result = await db.execute(
        select(WeightRecord).where(WeightRecord.pet_id == pet_id, WeightRecord.recorded_date == recorded_date)
    )
    return result.scalar_one_or_none()


async def get_records_by_range(db: AsyncSession, pet_id: UUID, start: date, end: date) -> list[WeightRecord]:
    result = await db.execute(
        select(WeightRecord)
        .where(WeightRecord.pet_id == pet_id, WeightRecord.recorded_date >= start, WeightRecord.recorded_date <= end)
        .order_by(WeightRecord.recorded_date)
    )
    return list(result.scalars().all())


# ── 측정과 대표값 ─────────────────────────────────────────────────────

async def lock_weights(db: AsyncSession, pet_id: UUID) -> None:
    """이 새의 체중을 바꾸는 요청을 한 줄로 세운다. 동시에 저장해도 대표값이 어긋나지 않는다."""
    await db.execute(select(Pet.id).where(Pet.id == pet_id).with_for_update(key_share=True))
    await _adopt_daily_only_rows(db, pet_id)


async def _adopt_daily_only_rows(db: AsyncSession, pet_id: UUID) -> None:
    """측정 없이 대표값만 있는 날을 '시각 모름' 측정으로 옮긴다.

    배포 중에는 이전 버전 서버가 잠시 함께 돌아서, 마이그레이션 뒤에도 그런 줄이 생길 수 있다.
    """
    await db.execute(text("""
        INSERT INTO weight_measurements (id, pet_id, recorded_date, weight, memo, source, created_at)
        SELECT r.id, r.pet_id, r.recorded_date, r.weight, r.memo, 'manual', r.created_at
        FROM weight_records r
        WHERE r.pet_id = :pet_id AND NOT EXISTS (
            SELECT 1 FROM weight_measurements m
            WHERE m.pet_id = r.pet_id AND m.recorded_date = r.recorded_date)
        ON CONFLICT (id) DO NOTHING
    """), {"pet_id": pet_id})


def _representative(day: list[WeightMeasurement]) -> WeightMeasurement | None:
    """직접 잰 값 중 가장 늦은 값, 없으면 쉼터의 첫 값.

    시각 모름은 다른 측정과 앞뒤를 비교할 수 없어서, 마지막으로 저장한 것일 때만 고른다.
    """
    manual = [m for m in day if m.source == MANUAL]
    if manual:
        last_saved = max(manual, key=lambda m: m.created_at)
        if last_saved.measured_time is None:
            return last_saved
        timed = [m for m in manual if m.measured_time is not None]
        return max(timed, key=lambda m: (m.measured_time, m.created_at))
    return min(day, key=lambda m: (m.measured_time or time.max, m.created_at), default=None)


async def refresh_daily(db: AsyncSession, pet_id: UUID, recorded_date: date) -> WeightRecord | None:
    """그날의 대표값을 측정에서 다시 고른다. 남은 측정이 없으면 대표값도 지운다."""
    result = await db.execute(
        select(WeightMeasurement).where(
            WeightMeasurement.pet_id == pet_id,
            WeightMeasurement.recorded_date == recorded_date,
            WeightMeasurement.excluded_at.is_(None),
        ).execution_options(populate_existing=True)
    )
    chosen = _representative(list(result.scalars().all()))
    if chosen is None:
        await db.execute(
            delete(WeightRecord).where(WeightRecord.pet_id == pet_id, WeightRecord.recorded_date == recorded_date)
        )
        return None

    stmt = insert(WeightRecord).values(
        pet_id=pet_id,
        recorded_date=recorded_date,
        weight=chosen.weight,
        memo=chosen.memo,
    )
    stmt = stmt.on_conflict_do_update(
        constraint="uq_weight_pet_date",
        set_={"weight": chosen.weight, "memo": chosen.memo},
    )
    result = await db.execute(stmt.returning(WeightRecord), execution_options={"populate_existing": True})
    return result.scalar_one()


async def add_measurement(db: AsyncSession, pet: Pet, data: WeightMeasurementCreate) -> WeightMeasurement:
    """직접 잰 값을 더한다. 이미 받은 ID면 저장된 측정을 그대로 돌려준다."""
    await lock_weights(db, pet.id)
    added = await db.execute(
        insert(WeightMeasurement)
        .values(pet_id=pet.id, source=MANUAL, **data.model_dump())
        .on_conflict_do_nothing(index_elements=["id"])
    )
    if added.rowcount:
        await refresh_daily(db, pet.id, data.recorded_date)
    # 그사이 같은 사용자의 다른 새로 옮긴 측정일 수 있어 새가 아니라 사용자로 찾는다.
    result = await db.execute(
        select(WeightMeasurement).join(Pet, Pet.id == WeightMeasurement.pet_id)
        .where(WeightMeasurement.id == data.id, Pet.user_id == pet.user_id)
    )
    measurement = result.scalar_one_or_none()
    if measurement is None:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Measurement id already in use")
    return measurement


async def exclude_measurements(db: AsyncSession, pet_id: UUID, measurement_ids: Collection[UUID]) -> None:
    """측정을 목록과 대표값에서 뺀다. 지우지 않아서 쉼터가 같은 측정을 다시 보내도 되살아나지 않는다.

    쉼터 측정을 빼는 길은 모두 이 함수를 지난다.
    """
    await lock_weights(db, pet_id)
    days = await db.scalars(
        update(WeightMeasurement)
        .where(WeightMeasurement.id.in_(measurement_ids), WeightMeasurement.pet_id == pet_id,
               WeightMeasurement.excluded_at.is_(None))
        .values(excluded_at=datetime.now(timezone.utc))
        .returning(WeightMeasurement.recorded_date)
    )
    for day in set(days):
        await refresh_daily(db, pet_id, day)


async def move_measurements(
    db: AsyncSession, from_pet_id: UUID, to_pet_id: UUID, measurement_ids: Collection[UUID]
) -> None:
    """빼지 않은 측정을 다른 새로 옮기고 두 새의 대표값을 다시 고른다. 소유 확인은 부르는 쪽이 한다."""
    for pet_id in sorted((from_pet_id, to_pet_id)):  # 늘 같은 순서로 잠가 서로 기다리지 않는다
        await lock_weights(db, pet_id)
    days = set(await db.scalars(
        update(WeightMeasurement)
        .where(WeightMeasurement.id.in_(measurement_ids), WeightMeasurement.pet_id == from_pet_id,
               WeightMeasurement.excluded_at.is_(None))
        .values(pet_id=to_pet_id)
        .returning(WeightMeasurement.recorded_date)
    ))
    for day in days:
        await refresh_daily(db, from_pet_id, day)
        await refresh_daily(db, to_pet_id, day)


async def list_measurements(
    db: AsyncSession, pet_id: UUID, start: date | None, end: date | None
) -> list[WeightMeasurement]:
    """빼지 않은 측정을 날짜, 시각 순으로 돌려준다. 시각 모름은 그날의 맨 앞이다."""
    await _adopt_daily_only_rows(db, pet_id)
    query = select(WeightMeasurement).where(
        WeightMeasurement.pet_id == pet_id, WeightMeasurement.excluded_at.is_(None)
    )
    if start:
        query = query.where(WeightMeasurement.recorded_date >= start)
    if end:
        query = query.where(WeightMeasurement.recorded_date <= end)
    result = await db.execute(query.order_by(
        WeightMeasurement.recorded_date,
        WeightMeasurement.measured_time.asc().nulls_first(),
        WeightMeasurement.created_at,
    ))
    return list(result.scalars().all())


# ── 출시된 앱이 쓰는 하루 한 값 API ──────────────────────────────────────

async def upsert_record(db: AsyncSession, pet_id: UUID, data: WeightRecordCreate) -> WeightRecord:
    """출시된 앱의 저장. 측정으로 남기고 그날의 대표값을 돌려준다.

    출시된 앱은 고유 ID를 보내지 않고, 오프라인 기록을 날짜와 시:분으로 구분해 다시 보낸다.
    그래서 같은 날 같은 시각의 것은 같은 측정으로 보고 덮어쓴다. 새 앱의 측정은 건드리지 않는다.
    """
    await lock_weights(db, pet_id)
    now = datetime.now(timezone.utc)
    replaced = await db.execute(
        update(WeightMeasurement)
        .where(
            WeightMeasurement.pet_id == pet_id,
            WeightMeasurement.recorded_date == data.recorded_date,
            WeightMeasurement.measured_time.is_not_distinct_from(data.measured_time),
            WeightMeasurement.source == MANUAL,
            WeightMeasurement.entered_at.is_(None),
        )
        .values(weight=data.weight, memo=data.memo, created_at=now)
    )
    if replaced.rowcount == 0:
        db.add(WeightMeasurement(
            pet_id=pet_id, recorded_date=data.recorded_date, measured_time=data.measured_time,
            weight=data.weight, memo=data.memo, created_at=now,
        ))
        await db.flush()
    return await refresh_daily(db, pet_id, data.recorded_date)


async def delete_record_by_date(db: AsyncSession, pet_id: UUID, recorded_date: date) -> None:
    """출시된 앱의 삭제. 그날을 통째로 비운다.

    쉼터 측정은 지우지 않고 뺀다. 지우면 기기가 같은 측정을 다시 보낼 때 되살아난다.
    """
    if await get_record_by_date(db, pet_id, recorded_date) is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Weight record not found")
    await lock_weights(db, pet_id)
    of_day = (WeightMeasurement.pet_id == pet_id, WeightMeasurement.recorded_date == recorded_date)
    await db.execute(delete(WeightMeasurement).where(*of_day, WeightMeasurement.source == MANUAL))
    await db.execute(
        update(WeightMeasurement)
        .where(*of_day, WeightMeasurement.source == SHELTER, WeightMeasurement.excluded_at.is_(None))
        .values(excluded_at=datetime.now(timezone.utc))
    )
    await refresh_daily(db, pet_id, recorded_date)


async def get_monthly_averages(db: AsyncSession, pet_id: UUID, year: int) -> list[dict]:
    result = await db.execute(
        select(
            extract("month", WeightRecord.recorded_date).label("month"),
            func.avg(WeightRecord.weight).label("avg_weight"),
        )
        .where(WeightRecord.pet_id == pet_id, extract("year", WeightRecord.recorded_date) == year)
        .group_by(extract("month", WeightRecord.recorded_date))
        .order_by(extract("month", WeightRecord.recorded_date))
    )
    return [{"month": int(row.month), "avg_weight": float(row.avg_weight)} for row in result.all()]


async def get_weekly_data(db: AsyncSession, pet_id: UUID, year: int, month: int, week: int) -> list[dict]:
    result = await db.execute(
        select(WeightRecord.recorded_date, WeightRecord.weight)
        .where(
            WeightRecord.pet_id == pet_id,
            extract("year", WeightRecord.recorded_date) == year,
            extract("month", WeightRecord.recorded_date) == month,
            extract("week", WeightRecord.recorded_date) == week,
        )
        .order_by(WeightRecord.recorded_date)
    )
    return [{"recorded_date": row.recorded_date, "weight": float(row.weight)} for row in result.all()]
