"""사료. food_records에 하루치 한 줄을 두고, 새 앱의 끼니는 food_meals에 하나씩 쌓는다.

출시된 앱은 하루치 항목(entries_json)을 통째로 읽고 통째로 다시 쓴다. 그래서 하루치는
언제나 "출시된 앱이 적은 항목 + food_meals"이고, 어느 쪽이 저장해도 상대의 항목은 남는다.
하루치를 바꾸는 함수는 모두 `_lock` → 읽기 → `_write_day` 순서를 지킨다.
"""
import json
from collections import Counter
from dataclasses import dataclass
from uuid import UUID
from datetime import date, time
from sqlalchemy import select, delete
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.dialects.postgresql import insert
from fastapi import HTTPException, status
from app.models.food_meal import FoodMeal
from app.models.food_record import FoodRecord
from app.models.pet import Pet
from app.models.registered_food import RegisteredFood
from app.schemas.food_record import FoodRecordCreate, MealCreate, MealResponse


async def get_all_records(db: AsyncSession, pet_id: UUID) -> list[FoodRecord]:
    result = await db.execute(
        select(FoodRecord).where(FoodRecord.pet_id == pet_id).order_by(FoodRecord.recorded_date.desc())
    )
    return list(result.scalars().all())


async def get_record_by_date(db: AsyncSession, pet_id: UUID, recorded_date: date) -> FoodRecord | None:
    result = await db.execute(
        select(FoodRecord).where(FoodRecord.pet_id == pet_id, FoodRecord.recorded_date == recorded_date)
    )
    return result.scalar_one_or_none()


async def get_records_by_range(db: AsyncSession, pet_id: UUID, start: date, end: date) -> list[FoodRecord]:
    result = await db.execute(
        select(FoodRecord)
        .where(FoodRecord.pet_id == pet_id, FoodRecord.recorded_date >= start, FoodRecord.recorded_date <= end)
        .order_by(FoodRecord.recorded_date)
    )
    return list(result.scalars().all())


# ── 하루치 항목 ───────────────────────────────────────────────────────

@dataclass(frozen=True)
class _Entry:
    """entries_json의 항목 하나. id가 있으면 새 앱의 끼니다."""
    raw: dict

    @property
    def id(self) -> str | None:
        return self.raw.get("id")

    @property
    def type(self) -> str:
        return "serving" if self.raw.get("type") == "serving" else "eating"

    @property
    def name(self) -> str:
        return str(self.raw.get("foodName") or self.raw.get("name") or "")

    @property
    def grams(self) -> float:
        grams = self.raw.get("grams", self.raw.get("totalGrams"))
        return round(float(grams), 3) if isinstance(grams, (int, float)) else 0.0

    @property
    def time(self) -> time | None:
        try:
            return time(self.raw.get("recordedHour"), self.raw.get("recordedMinute"))
        except (TypeError, ValueError):
            return None

    @property
    def key(self) -> tuple:
        return self.type, self.name, self.grams, self.time


@dataclass
class _ReleasedDay:
    """하루치에서 새 앱의 끼니를 뺀, 출시된 앱이 적은 부분."""
    entries: list[_Entry]
    total: float = 0.0
    target: float = 0.0
    count: int = 0
    raw: str | None = None  # 출시된 앱이 보낸 글자 그대로. 끼니가 없는 날은 이대로 저장한다.
    had_meals: bool = False

    def take_out(self, entry: _Entry) -> None:
        self.entries.remove(entry)
        self.total = max(round(self.total - entry.grams, 3), 0.0)
        self.count = max(self.count - 1, 0)

    def readable_entries(self) -> list[_Entry]:
        """항목 없이 합계만 저장된 날은 합계를 이름 없는 항목으로 보여 준다."""
        if self.entries:
            return self.entries
        return [_Entry({"foodName": "", "type": kind, "grams": grams})
                for kind, grams in (("serving", self.target), ("eating", self.total)) if grams > 0]


def _released_day(day: FoodRecord | FoodRecordCreate | None) -> _ReleasedDay:
    if day is None:
        return _ReleasedDay([])
    try:
        parsed = json.loads(day.entries_json or "[]")
    except ValueError:
        parsed = []
    entries = [_Entry(e) for e in parsed if isinstance(e, dict)] if isinstance(parsed, list) else []
    released = _ReleasedDay(entries, day.total_grams, day.target_grams, day.count, day.entries_json)
    ours = [e for e in entries if e.id]
    for entry in ours:
        released.take_out(entry)
    if ours:
        released.had_meals = True
        released.raw = json.dumps([e.raw for e in entries], ensure_ascii=False)
    return released


def _keep_meals(sent: _ReleasedDay, before: _ReleasedDay, meals: list[FoodMeal]) -> None:
    """출시된 앱이 보낸 하루치에 섞여 온 새 앱의 끼니를 골라내고, 그 앱에서 고친 것은 끼니에 옮긴다.

    출시된 앱은 항목의 id를 버리므로 이름, 양, 시각으로 알아본다. 전부터 있던 출시된 앱의
    항목과 똑같으면 그 앱의 것으로 본다. 끼니가 빠져 있으면 지운 것인지 아직 못 본 것인지
    알 수 없어서 남긴다.
    """
    old = Counter(e.key for e in before.entries)
    candidates = []
    for entry in sent.entries:
        if old[entry.key] > 0:
            old[entry.key] -= 1
        elif entry.type == "eating":
            candidates.append(entry)

    def claim(meal: FoodMeal, same) -> bool:
        entry = next((e for e in candidates if same(e)), None)
        if entry is None:
            return False
        candidates.remove(entry)
        sent.take_out(entry)
        if entry.name != meal.food_name:
            meal.food_id = None
        meal.food_name, meal.grams = entry.name[:200], entry.grams
        memo = entry.raw.get("memo")
        meal.memo = str(memo)[:500] if memo else None
        return True

    rest = [m for m in meals
            if not claim(m, lambda e: e.key == ("eating", m.food_name, round(m.grams, 3), _minute(m)))]
    for m in rest:
        # 같은 시각에 이름이나 양 하나만 다르면 그 끼니를 고친 것이다.
        if m.recorded_time is not None:
            claim(m, lambda e: e.time == _minute(m) and (e.name == m.food_name or e.grams == round(m.grams, 3)))


def _minute(meal: FoodMeal) -> time | None:
    return meal.recorded_time and meal.recorded_time.replace(second=0, microsecond=0)


def _as_entry(meal: FoodMeal) -> dict:
    """출시된 앱이 읽는 형태. 모르는 id는 그 앱이 무시한다."""
    entry = {"id": str(meal.id), "foodName": meal.food_name, "type": "eating", "grams": meal.grams}
    if meal.recorded_time is not None:
        entry |= {"recordedHour": meal.recorded_time.hour, "recordedMinute": meal.recorded_time.minute}
    if meal.memo:
        entry["memo"] = meal.memo
    return entry


async def _lock(db: AsyncSession, pet_id: UUID) -> None:
    """이 새의 사료를 바꾸는 요청을 한 줄로 세운다."""
    await db.execute(select(Pet.id).where(Pet.id == pet_id).with_for_update(key_share=True))


async def _meals_on(db: AsyncSession, pet_id: UUID, recorded_date: date) -> list[FoodMeal]:
    result = await db.execute(
        select(FoodMeal)
        .where(FoodMeal.pet_id == pet_id, FoodMeal.recorded_date == recorded_date)
        .order_by(FoodMeal.recorded_time.asc().nulls_first(), FoodMeal.created_at)
    )
    return list(result.scalars().all())


async def _write_day(
    db: AsyncSession, pet_id: UUID, recorded_date: date, released: _ReleasedDay, meals: list[FoodMeal]
) -> FoodRecord:
    entries_json = released.raw
    if meals:
        entries_json = json.dumps(
            [e.raw for e in released.readable_entries()] + [_as_entry(m) for m in meals], ensure_ascii=False)
    values = {
        "total_grams": round(released.total + sum(m.grams for m in meals), 3) if meals else released.total,
        # 새 앱은 목표를 묻지 않으므로 끼니는 0을 더한 셈이다.
        "target_grams": released.target,
        "count": released.count + len(meals),
        "entries_json": entries_json,
    }
    await db.execute(
        insert(FoodRecord).values(pet_id=pet_id, recorded_date=recorded_date, **values)
        .on_conflict_do_update(constraint="uq_food_pet_date", set_=values)
    )
    result = await db.execute(
        select(FoodRecord).where(FoodRecord.pet_id == pet_id, FoodRecord.recorded_date == recorded_date)
        .execution_options(populate_existing=True)
    )
    return result.scalar_one()


# ── 새 앱의 끼니 ──────────────────────────────────────────────────────

async def add_meal(db: AsyncSession, pet: Pet, data: MealCreate) -> MealResponse:
    """한 끼를 더한다. 이미 받은 ID면 저장된 끼니를 그대로 돌려준다."""
    await _lock(db, pet.id)
    values = data.model_dump()
    if data.food_id is not None and await _is_someone_elses_food(db, pet.user_id, data.food_id):
        values["food_id"] = None
    added = await db.execute(
        insert(FoodMeal).values(pet_id=pet.id, **values).on_conflict_do_nothing(index_elements=["id"])
    )
    if added.rowcount:
        day = await get_record_by_date(db, pet.id, data.recorded_date)
        meals = await _meals_on(db, pet.id, data.recorded_date)
        await _write_day(db, pet.id, data.recorded_date, _released_day(day), meals)
    # 그사이 같은 사용자의 다른 새로 옮긴 끼니일 수 있어 새가 아니라 사용자로 찾는다.
    result = await db.execute(
        select(FoodMeal).join(Pet, Pet.id == FoodMeal.pet_id)
        .where(FoodMeal.id == data.id, Pet.user_id == pet.user_id)
    )
    meal = result.scalar_one_or_none()
    if meal is None:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Meal id already in use")
    return _meal_response(meal)


async def _is_someone_elses_food(db: AsyncSession, user_id: UUID, food_id: UUID) -> bool:
    result = await db.execute(
        select(RegisteredFood.id).where(RegisteredFood.id == food_id, RegisteredFood.user_id != user_id)
    )
    return result.scalar_one_or_none() is not None


def _meal_response(meal: FoodMeal) -> MealResponse:
    return MealResponse(
        id=meal.id, recorded_date=meal.recorded_date, recorded_time=meal.recorded_time, food_id=meal.food_id,
        food_name=meal.food_name, grams=meal.grams, memo=meal.memo, type="eating")


async def list_meals(db: AsyncSession, pet_id: UUID, start: date | None, end: date | None) -> list[MealResponse]:
    """출시된 앱의 항목과 새 앱의 끼니를 날짜, 시각 순으로 준다. 시각 모름은 그날의 맨 앞이다."""
    query = select(FoodMeal).where(FoodMeal.pet_id == pet_id).order_by(FoodMeal.created_at)
    if start:
        query = query.where(FoodMeal.recorded_date >= start)
    if end:
        query = query.where(FoodMeal.recorded_date <= end)
    found = [_meal_response(m) for m in (await db.execute(query)).scalars().all()]
    for day in await get_records_by_range(db, pet_id, start or date.min, end or date.max):
        found += [
            MealResponse(
                id=None, recorded_date=day.recorded_date, recorded_time=e.time, food_id=None,
                food_name=e.name, grams=e.grams, memo=str(e.raw["memo"]) if e.raw.get("memo") else None, type=e.type)
            for e in _released_day(day).readable_entries()
        ]
    return sorted(found, key=lambda m: (m.recorded_date, m.recorded_time or time.min, m.recorded_time is not None))


async def eaten_by_day(db: AsyncSession, pet_id: UUID, start: date, end: date) -> dict[date, float]:
    """그날 먹은 양(g). 먹은 양을 모르는 날(배식만 적은 날)은 넣지 않는다."""
    result = {}
    for day in await get_records_by_range(db, pet_id, start, end):
        released = _released_day(day)
        if released.had_meals or any(e.type == "eating" for e in released.readable_entries()):
            result[day.recorded_date] = day.total_grams
    return result


# ── 출시된 앱이 쓰는 하루치 API ────────────────────────────────────────

async def upsert_record(db: AsyncSession, pet_id: UUID, data: FoodRecordCreate) -> FoodRecord:
    """출시된 앱의 저장. 하루치를 바꾸되 새 앱의 끼니는 남긴다."""
    await _lock(db, pet_id)
    meals = await _meals_on(db, pet_id, data.recorded_date)
    sent = _released_day(data)
    if meals:
        before = _released_day(await get_record_by_date(db, pet_id, data.recorded_date))
        _keep_meals(sent, before, meals)
        await db.flush()
    return await _write_day(db, pet_id, data.recorded_date, sent, meals)


async def delete_record_by_date(db: AsyncSession, pet_id: UUID, recorded_date: date) -> None:
    """그날을 통째로 비운다."""
    await _lock(db, pet_id)
    result = await db.execute(
        delete(FoodRecord).where(FoodRecord.pet_id == pet_id, FoodRecord.recorded_date == recorded_date)
    )
    if result.rowcount == 0:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Food record not found")
    await db.execute(
        delete(FoodMeal).where(FoodMeal.pet_id == pet_id, FoodMeal.recorded_date == recorded_date)
    )
