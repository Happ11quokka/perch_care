"""앵박사가 답할 때 읽는 새 한 마리의 최근 기록.

여기서 돌려준 것이 AI에 보내는 것이고, 답에 저장되어 화면의 "붙인 기록"이 되는 것이다.
"""
from datetime import date, timedelta
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.pet import Pet
from app.schemas.consultation import AskedDay, BirdRecords, RecordedMeals, RecordedNote, RecordedWeight, WeightChange
from app.services import daily_record_service, food_record_service, health_state_service, visit_summary_service
from app.services.health_model import MOODS

DAYS = 30
_NOTES = 10
_MEMO_LENGTH = 300
_PHOTO_CHECKS = 5


async def recent_records(
    db: AsyncSession, user_id: UUID, pet_id: UUID, language: str, about_date: date | None = None,
) -> BirdRecords | None:
    """[user_id]의 새가 아니거나 지워졌으면 None. [about_date]는 보호자가 물은 날이다."""
    if await db.scalar(select(Pet.id).where(Pet.id == pet_id, Pet.user_id == user_id)) is None:
        return None
    health = await health_state_service.get_health_state(db, pet_id)
    end = health.as_of
    start = end - timedelta(days=DAYS - 1)
    # 사진은 정해 둔 문장으로 바꾼 결과만 온다. AI가 쓴 옛 진단은 들어 있지 않다.
    summary = await visit_summary_service.get_visit_summary(db, pet_id, user_id, start, end, language)
    if summary is None:
        return None

    weights = [RecordedWeight(date=day.date, weight=day.weight) for day in summary.weights]
    eaten = await food_record_service.eaten_by_day(db, pet_id, start, end)
    notes = await _notes(db, pet_id, start, end)
    return BirdRecords(
        bird_id=pet_id,
        name=summary.bird_name,
        facts=summary.bird_facts,
        start=start,
        end=end,
        weights=weights,
        weight_change=_change(weights),
        weight_change_7d=_change([w for w in weights if w.date > end - timedelta(days=7)]),
        meals=[RecordedMeals(date=day, grams=round(grams, 1)) for day, grams in sorted(eaten.items())],
        notes=[note for note in notes if note.energy or note.memo][:_NOTES],
        photo_checks=[check for check in summary.photo_checks if check.lines][:_PHOTO_CHECKS],
        asked_day=await _asked_day(db, user_id, pet_id, about_date, language) if about_date else None,
        compared_with_usual=health.message,
        accuracy=health.accuracy,
    )


async def _notes(db: AsyncSession, pet_id: UUID, start: date, end: date) -> list[RecordedNote]:
    days = await daily_record_service.get_records_by_range(db, pet_id, start, end)
    return [
        RecordedNote(date=day.recorded_date, energy=day.mood if day.mood in MOODS else None,
                     memo=(day.notes or "").strip()[:_MEMO_LENGTH] or None)
        for day in reversed(days)
    ]


async def _asked_day(db: AsyncSession, user_id: UUID, pet_id: UUID, day: date, language: str) -> AskedDay | None:
    summary = await visit_summary_service.get_visit_summary(db, pet_id, user_id, day, day, language)
    if summary is None:
        return None
    [weight] = summary.weights or [None]
    [note] = await _notes(db, pet_id, day, day) or [None]
    eaten = (await food_record_service.eaten_by_day(db, pet_id, day, day)).get(day)
    return AskedDay(
        date=day,
        weight=weight.weight if weight else None,
        measured=[m.weight for m in weight.measurements] if weight else [],
        grams_eaten=None if eaten is None else round(eaten, 1),
        energy=note.energy if note else None,
        memo=note.memo if note else None,
        photo_checks=summary.photo_checks,
    )


def _change(weights: list[RecordedWeight]) -> WeightChange | None:
    if len(weights) < 2:
        return None
    first, last = weights[0], weights[-1]
    return WeightChange(
        start_date=first.date, end_date=last.date, grams=round(last.weight - first.weight, 1),
        percent=round((last.weight - first.weight) / first.weight * 100, 1))
