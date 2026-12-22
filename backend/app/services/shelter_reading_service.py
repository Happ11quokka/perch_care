"""쉼터 측정의 새를 보호자가 정하고 바꾼다. 지금 그 쉼터의 주인이, 자기가 주인일 때 잰 값만 다룬다.

연결을 끊으면 새가 정해진 값은 그 새의 체중 기록으로 남고, 정하지 못한 값은 아무에게도 보이지 않는다.
"""
from collections.abc import Collection
from datetime import datetime, timedelta, timezone
from uuid import UUID

from fastapi import HTTPException, status
from sqlalchemy import exists, or_, select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.pet import Pet
from app.models.shelter import Shelter, ShelterBird, ShelterReading
from app.models.weight_measurement import WeightMeasurement
from app.services import weight_service
from app.services.shelter_bird_guess import RECENT_DAYS, group_questions, recent_weight
from app.services.shelter_service import assign, birds_of, known_weights


def undecided(now: datetime) -> list:
    """물어볼 측정의 조건. Shelter와 함께 조회한다. 오래된 값은 기억할 수 없으니 묻지 않는다."""
    return [
        ShelterReading.shelter_id == Shelter.id,
        ShelterReading.user_id == Shelter.owner_id,
        ShelterReading.pet_id.is_(None),
        ShelterReading.dismissed_at.is_(None),
        ShelterReading.measured_at > now - timedelta(days=RECENT_DAYS),
        # 연결 중이라 새를 아직 고르지 않은 쉼터는 고른 뒤에 묻는다.
        exists().where(ShelterBird.shelter_id == Shelter.id),
    ]


async def list_questions(db: AsyncSession, user_id: UUID) -> list[dict]:
    readings = list(await db.scalars(
        select(ShelterReading).join(Shelter, Shelter.id == ShelterReading.shelter_id)
        .where(Shelter.owner_id == user_id, *undecided(datetime.now(timezone.utc)))
    ))
    if not readings:
        return []
    birds = await birds_of(db, {r.shelter_id for r in readings})
    known = await known_weights(
        db, {b for used in birds.values() for b in used}, min(r.recorded_date for r in readings))
    groups = [sorted(group, key=lambda r: r.measured_at) for group in group_questions(readings)]
    groups.sort(key=lambda group: group[-1].measured_at, reverse=True)
    return [
        {
            "shelter_id": last.shelter_id, "recorded_date": last.recorded_date, "readings": group,
            "birds": [
                {"pet_id": b, "recent_weight": recent_weight(known[b], last.recorded_date, last.measured_time)}
                for b in birds[last.shelter_id]
            ],
        }
        for group in groups for last in group[-1:]
    ]


async def set_bird(
    db: AsyncSession, user_id: UUID, reading_ids: Collection[UUID], from_pet_id: UUID | None, to_pet_id: UUID | None
) -> tuple[list[UUID], list[UUID]]:
    """측정을 `from_pet_id`에서 `to_pet_id`로 바꾸고 (그렇게 된 것, 건드리지 않은 것)을 돌려준다.

    null에서 새로는 정하기, 새에서 새로는 옮기기, 새에서 null로는 빼기, null에서 null로는 어느 새도 아님.
    같은 요청을 다시 보내면 같은 결과다. 그사이 다르게 바뀐 측정은 그대로 둔다.
    """
    pets = {p for p in (from_pet_id, to_pet_id) if p is not None}
    if set(await db.scalars(select(Pet.id).where(Pet.id.in_(pets), Pet.user_id == user_id))) != pets:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Pet not found")
    rows = await _lock(db, user_id, reading_ids, pets)

    applied, skipped, changing = [], [], []
    for reading, excluded_at in rows:
        dropped = excluded_at is not None or reading.dismissed_at is not None
        done = dropped and reading.pet_id == from_pet_id if to_pet_id is None else (
            reading.pet_id == to_pet_id and not dropped)
        if done:
            applied.append(reading.id)
        elif dropped or reading.pet_id != from_pet_id:
            skipped.append(reading.id)
        else:
            changing.append(reading)
            applied.append(reading.id)

    if changing:
        ids = [r.id for r in changing]
        if from_pet_id is None and to_pet_id is None:
            await _update(db, ids, dismissed_at=datetime.now(timezone.utc))
        elif from_pet_id is None:
            await assign(db, to_pet_id, changing)
        elif to_pet_id is None:
            await weight_service.exclude_measurements(db, from_pet_id, ids)
        else:
            await weight_service.move_measurements(db, from_pet_id, to_pet_id, ids)
            await _update(db, ids, pet_id=to_pet_id)
    return applied, skipped


async def restore(db: AsyncSession, user_id: UUID, reading_ids: Collection[UUID]) -> None:
    """뺀 측정을 그 새의 기록에 다시 넣는다. 어느 새도 아니라고 했던 측정은 다시 묻는다."""
    pets = set(await db.scalars(
        select(ShelterReading.pet_id)
        .where(ShelterReading.id.in_(reading_ids), ShelterReading.user_id == user_id,
               ShelterReading.pet_id.is_not(None))
    ))
    rows = await _lock(db, user_id, reading_ids, pets)
    for pet_id in sorted(pets):
        ids = [r.id for r, excluded_at in rows if r.pet_id == pet_id and excluded_at is not None]
        await weight_service.restore_measurements(db, pet_id, ids)
    await _update(db, [r.id for r, _ in rows if r.dismissed_at is not None], dismissed_at=None)


async def list_readings(db: AsyncSession, user_id: UUID) -> list[dict]:
    """최근 측정과, 다시 넣을 수 있도록 날짜와 상관없이 뺀 측정. 나중에 잰 것이 먼저다."""
    rows = await db.execute(
        select(ShelterReading, WeightMeasurement.excluded_at)
        .join(Shelter, Shelter.id == ShelterReading.shelter_id)
        .outerjoin(WeightMeasurement, WeightMeasurement.id == ShelterReading.id)
        .where(
            Shelter.owner_id == user_id, ShelterReading.user_id == user_id,
            or_(ShelterReading.measured_at > datetime.now(timezone.utc) - timedelta(days=RECENT_DAYS),
                WeightMeasurement.excluded_at.is_not(None)),
        )
        .order_by(ShelterReading.measured_at.desc(), ShelterReading.id)
    )
    return [
        {
            "id": r.id, "shelter_id": r.shelter_id, "recorded_date": r.recorded_date,
            "measured_time": r.measured_time, "weight": r.weight, "pet_id": r.pet_id,
            "excluded": excluded_at is not None or r.dismissed_at is not None,
        }
        for r, excluded_at in rows
    ]


async def _lock(
    db: AsyncSession, user_id: UUID, reading_ids: Collection[UUID], pets: Collection[UUID]
) -> list[tuple[ShelterReading, datetime | None]]:
    """측정과 뺀 시각. 하나라도 지금 이 사용자의 것이 아니면 404.

    기기의 전송, 연결 끊기와 같은 순서로 잠근다: 쉼터, 새, 측정.
    """
    wanted = set(reading_ids)
    shelters = list(await db.scalars(
        select(Shelter.id)
        .where(Shelter.owner_id == user_id,
               Shelter.id.in_(select(ShelterReading.shelter_id).where(ShelterReading.id.in_(wanted))))
        .order_by(Shelter.id).with_for_update()
    ))
    for pet_id in sorted(pets):
        await weight_service.lock_weights(db, pet_id)
    rows = (await db.execute(
        select(ShelterReading, WeightMeasurement.excluded_at)
        .outerjoin(WeightMeasurement, WeightMeasurement.id == ShelterReading.id)
        .where(ShelterReading.id.in_(wanted), ShelterReading.user_id == user_id,
               ShelterReading.shelter_id.in_(shelters))
        .order_by(ShelterReading.id).with_for_update(of=ShelterReading)
        .execution_options(populate_existing=True)
    )).all()
    if len(rows) != len(wanted):
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Reading not found")
    return rows


async def _update(db: AsyncSession, ids: list[UUID], **values) -> None:
    await db.execute(update(ShelterReading).where(ShelterReading.id.in_(ids)).values(**values))
