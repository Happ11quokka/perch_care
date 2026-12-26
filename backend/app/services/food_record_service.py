"""사료. food_records에 하루치 한 줄을 두고, 새 앱의 끼니는 food_meals에 하나씩 쌓는다.

출시된 앱은 하루치 항목(entries_json)을 통째로 읽고 통째로 다시 쓴다. 그래서 하루치는
언제나 "출시된 앱이 적은 항목 + food_meals"이고, 어느 쪽이 저장해도 상대의 항목은 남는다.
하루치를 바꾸는 함수는 모두 `_lock` → 읽기 → `_write_day` 순서를 지킨다.

출시된 앱의 항목도 새 앱에서 고치고 지운다. 항목에는 ID가 없어 내용으로 만든 값(`_with_ids`)으로
가리키고, 고치면 그 ID의 끼니로 바꾼다.
"""
import json
from collections import Counter
from dataclasses import dataclass
from uuid import UUID, uuid4, uuid5
from datetime import date, datetime, time, timezone
from sqlalchemy import Row, case, select, delete
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.dialects.postgresql import insert
from fastapi import HTTPException, status
from app.models.deleted_record import DeletedRecord
from app.models.food_meal import FoodMeal
from app.models.food_record import FoodRecord
from app.models.pet import Pet
from app.models.registered_food import RegisteredFood
from app.schemas.food_record import FoodRecordCreate, MealCreate, MealEdit, MealResponse
from app.services import deleted_record_service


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
    def memo(self) -> str | None:
        memo = self.raw.get("memo")
        return str(memo)[:500] if memo else None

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
        if entry.type == "serving":
            self.target = max(round(self.target - entry.grams, 3), 0.0)
        else:
            self.total = max(round(self.total - entry.grams, 3), 0.0)
        self.count = max(self.count - 1, 0)
        self.raw = json.dumps([e.raw for e in self.entries], ensure_ascii=False)

    def readable_entries(self) -> list[_Entry]:
        """항목 없이 합계만 저장된 날은 합계를 이름 없는 항목으로 보여 준다."""
        if self.entries:
            return self.entries
        return [_Entry({"foodName": "", "type": kind, "grams": grams})
                for kind, grams in (("serving", self.target), ("eating", self.total)) if grams > 0]

    def spell_out(self) -> None:
        """합계만 있는 날을 항목으로 풀어 하나씩 뺄 수 있게 한다."""
        self.entries = self.readable_entries()
        self.count = max(self.count, len(self.entries))


def _released_day(day: FoodRecord | FoodRecordCreate | Row | None) -> _ReleasedDay:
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
    released.had_meals = bool(ours)
    return released


def _content_id(pet_id: UUID, day: date, key: tuple, nth: int = 0) -> UUID:
    return uuid5(pet_id, json.dumps([str(day), *key, nth], ensure_ascii=False, default=str))


def _with_ids(pet_id: UUID, day: date, entries: list[_Entry], used: set[UUID]) -> dict[UUID, _Entry]:
    """출시된 앱의 항목마다 붙인 ID. 내용이 같으면 같은 ID다.

    똑같은 항목이 여럿이면 순번으로 가른다. [used]는 이미 끼니로 바꾸거나 지운 ID라 건너뛴다.
    그래야 하나를 지운 뒤 같은 요청이 또 와도 남은 항목을 지우지 않는다.
    """
    found: dict[UUID, _Entry] = {}
    for entry in entries:
        nth = 0
        while (entry_id := _content_id(pet_id, day, entry.key, nth)) in used or entry_id in found:
            nth += 1
        found[entry_id] = entry
    return found


def _keep_meals(sent: _ReleasedDay, before: _ReleasedDay, meals: list[FoodMeal], is_gone) -> None:
    """출시된 앱이 보낸 하루치에 섞여 온 새 앱의 끼니를 골라내고, 그 앱에서 고친 것은 끼니에 옮긴다.

    출시된 앱은 항목의 id를 버리므로 이름, 양, 시각으로 알아본다. 전부터 있던 출시된 앱의
    항목과 똑같으면 그 앱의 것으로 본다. 끼니가 빠져 있으면 지운 것인지 아직 못 본 것인지
    알 수 없어서 남긴다. 새 앱에서 지우거나 고치기 전의 항목([is_gone])이 다시 오면 버린다.
    """
    old = Counter(e.key for e in before.entries)
    unknown = []
    for entry in sent.entries:
        if old[entry.key] > 0:
            old[entry.key] -= 1
        else:
            unknown.append(entry)

    def claim(meal: FoodMeal, same) -> bool:
        entry = next((e for e in unknown if e.type == "eating" and same(e)), None)
        if entry is None:
            return False
        unknown.remove(entry)
        sent.take_out(entry)
        if (entry.name, entry.grams) != (meal.food_name, round(meal.grams, 3)):
            meal.edited_at = datetime.now(timezone.utc)
        if entry.name != meal.food_name:
            meal.food_id = None
        meal.food_name, meal.grams, meal.memo = entry.name[:200], entry.grams, entry.memo
        return True

    rest = [m for m in meals
            if not claim(m, lambda e: e.key == _key(m))]
    for entry in [e for e in unknown if is_gone(e.key)]:
        unknown.remove(entry)
        sent.take_out(entry)
    for m in rest:
        # 같은 시각에 이름이나 양 하나만 다르면 그 끼니를 고친 것이다.
        if m.recorded_time is not None:
            claim(m, lambda e: e.time == _minute(m) and (e.name == m.food_name or e.grams == round(m.grams, 3)))


def _minute(meal: FoodMeal) -> time | None:
    return meal.recorded_time and meal.recorded_time.replace(second=0, microsecond=0)


def _key(meal: FoodMeal) -> tuple:
    return "eating", meal.food_name, round(meal.grams, 3), _minute(meal)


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
    """한 끼를 더한다. 이미 받은 ID면 저장된 끼니를 돌려준다.

    앱은 보내기 전에 고친 끼니를 한 번에 보낸다. 앞선 요청이 이미 도착했으면 고친 값으로 바꾼다.
    """
    await _lock(db, pet.id)
    await deleted_record_service.refuse_deleted(db, pet.user_id, data.id)
    values = data.model_dump()
    values["food_id"] = await _own_food(db, pet.user_id, data.food_id)
    if data.edited_at:
        values["edited_at"] = min(data.edited_at, datetime.now(timezone.utc))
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
    if data.edited_at and not added.rowcount and meal.pet_id == pet.id:
        await _apply_edit(db, pet, meal, data)
    return _meal_response(meal)


async def _own_food(db: AsyncSession, user_id: UUID, food_id: UUID | None) -> UUID | None:
    """남의 사료를 가리키면 연결하지 않는다."""
    if food_id is not None and await db.scalar(
        select(RegisteredFood.id).where(RegisteredFood.id == food_id, RegisteredFood.user_id != user_id)
    ):
        return None
    return food_id


async def _apply_edit(db: AsyncSession, pet: Pet, meal: FoodMeal, data: MealCreate | MealEdit) -> None:
    edited_at = min(data.edited_at, datetime.now(timezone.utc))
    if edited_at < meal.updated_at:
        return
    before = _key(meal)
    meal.food_id = await _own_food(db, pet.user_id, data.food_id)
    meal.food_name, meal.grams, meal.edited_at = data.food_name, data.grams, edited_at
    await db.flush()
    await _forget(db, pet.id, meal.recorded_date, before, _key(meal))
    await _rewrite_day(db, pet.id, meal.recorded_date)


async def _forget(db: AsyncSession, pet_id: UUID, day: date, before: tuple, after: tuple) -> None:
    """고치기 전 항목을 적어 둔다. 출시된 앱이 옛 하루치를 다시 보내도 고친 값이 돌아가지 않는다."""
    if before != after and before[-1] is not None:
        await deleted_record_service.mark(db, pet_id, [uuid4()], day, _content_id(pet_id, day, before))


async def _rewrite_day(db: AsyncSession, pet_id: UUID, day: date, released: _ReleasedDay | None = None) -> None:
    """끼니를 바꾼 뒤 하루치를 맞춘다. 아무것도 남지 않으면 줄도 지운다."""
    if released is None:
        released = _released_day(await get_record_by_date(db, pet_id, day))
    meals = await _meals_on(db, pet_id, day)
    if meals or released.readable_entries():
        await _write_day(db, pet_id, day, released, meals)
    else:
        await db.execute(delete(FoodRecord).where(FoodRecord.pet_id == pet_id, FoodRecord.recorded_date == day))


async def _find_meal(db: AsyncSession, pet_id: UUID, meal_id: UUID) -> FoodMeal | None:
    return await db.scalar(
        select(FoodMeal).where(FoodMeal.id == meal_id, FoodMeal.pet_id == pet_id)
        .execution_options(populate_existing=True)
    )


async def _used_ids(db: AsyncSession, pet_id: UUID, start: date, end: date) -> set[UUID]:
    used = set()
    for table in (FoodMeal, DeletedRecord):
        used |= set(await db.scalars(select(table.id).where(
            table.pet_id == pet_id, table.recorded_date >= start, table.recorded_date <= end)))
    return used


async def _find_released(
    db: AsyncSession, pet_id: UUID, meal_id: UUID, day: date
) -> tuple[_ReleasedDay, _Entry | None]:
    released = _released_day(await get_record_by_date(db, pet_id, day))
    released.spell_out()
    ids = _with_ids(pet_id, day, released.entries, await _used_ids(db, pet_id, day, day))
    return released, ids.get(meal_id)


async def edit_meal(db: AsyncSession, pet: Pet, meal_id: UUID, data: MealEdit) -> MealResponse:
    """사료와 양을 고친다. 그사이 더 나중에 고친 값이 있으면 그 값을 남기고 돌려준다."""
    await _lock(db, pet.id)
    meal = await _find_meal(db, pet.id, meal_id)
    if meal is not None:
        await _apply_edit(db, pet, meal, data)
        return _meal_response(meal)

    await deleted_record_service.refuse_deleted(db, pet.user_id, meal_id)
    released, entry = await _find_released(db, pet.id, meal_id, data.recorded_date)
    if entry is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Meal not found")
    if entry.type != "eating":
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Servings cannot be edited")
    meal = FoodMeal(
        id=meal_id, pet_id=pet.id, recorded_date=data.recorded_date, recorded_time=entry.time,
        food_id=await _own_food(db, pet.user_id, data.food_id), food_name=data.food_name, grams=data.grams,
        memo=entry.memo, edited_at=min(data.edited_at, datetime.now(timezone.utc)))
    db.add(meal)
    released.take_out(entry)
    await db.flush()
    await _forget(db, pet.id, data.recorded_date, entry.key, _key(meal))
    await _rewrite_day(db, pet.id, data.recorded_date, released)
    return _meal_response(meal)


async def delete_meal(
    db: AsyncSession, pet_id: UUID, meal_id: UUID, recorded_date: date, deleted_at: datetime
) -> None:
    """끼니나 출시된 앱의 항목 하나를 지운다. 같은 요청을 다시 보내도 된다.

    [deleted_at]보다 나중에 다른 기기에서 고친 끼니는 지우지 않는다.
    """
    await _lock(db, pet_id)
    meal = await _find_meal(db, pet_id, meal_id)
    if meal is not None:
        if min(deleted_at, datetime.now(timezone.utc)) < meal.updated_at:
            return
        recorded_date, key = meal.recorded_date, _key(meal)
        released = _released_day(await get_record_by_date(db, pet_id, recorded_date))
        await db.delete(meal)
        await db.flush()
    else:
        released, entry = await _find_released(db, pet_id, meal_id, recorded_date)
        if entry is None:
            await deleted_record_service.mark(db, pet_id, [meal_id], recorded_date)
            return
        key = entry.key
        released.take_out(entry)
    # 시각이 없는 항목은 똑같은 것을 새로 적었을 수 있어 ID만 적는다.
    entry_key = _content_id(pet_id, recorded_date, key) if key[-1] is not None else None
    await deleted_record_service.mark(db, pet_id, [meal_id], recorded_date, entry_key)
    await _rewrite_day(db, pet_id, recorded_date, released)


def _meal_response(meal: FoodMeal) -> MealResponse:
    return MealResponse(
        id=meal.id, recorded_date=meal.recorded_date, recorded_time=meal.recorded_time, food_id=meal.food_id,
        food_name=meal.food_name, grams=meal.grams, memo=meal.memo, type="eating",
        updated_at=meal.updated_at, legacy=False)


async def list_meals(db: AsyncSession, pet_id: UUID, start: date | None, end: date | None) -> list[MealResponse]:
    """출시된 앱의 항목과 새 앱의 끼니를 날짜, 시각 순으로 준다. 시각 모름은 그날의 맨 앞이다."""
    query = select(FoodMeal).where(FoodMeal.pet_id == pet_id).order_by(FoodMeal.created_at)
    if start:
        query = query.where(FoodMeal.recorded_date >= start)
    if end:
        query = query.where(FoodMeal.recorded_date <= end)
    found = [_meal_response(m) for m in (await db.execute(query)).scalars().all()]
    used = await _used_ids(db, pet_id, start or date.min, end or date.max)
    for day in await get_records_by_range(db, pet_id, start or date.min, end or date.max):
        entries = _with_ids(pet_id, day.recorded_date, _released_day(day).readable_entries(), used)
        found += [
            MealResponse(
                id=entry_id, recorded_date=day.recorded_date, recorded_time=e.time, food_id=None,
                food_name=e.name, grams=e.grams, memo=e.memo, type=e.type, updated_at=None, legacy=True)
            for entry_id, e in entries.items()
        ]
    return sorted(found, key=lambda m: (m.recorded_date, m.recorded_time or time.min, m.recorded_time is not None))


async def food_by_day(
    db: AsyncSession, pet_id: UUID, start: date = date.min, end: date = date.max
) -> dict[date, float | None]:
    """사료 기록이 있는 날과 그날 먹은 양(g). 먹은 양을 모르는 날(배식만 적은 날)은 None이다.

    몇 년치를 읽어도 가볍도록, 항목은 합계만으로 알 수 없는 0g인 날의 것만 읽는다.
    """
    rows = await db.execute(
        select(FoodRecord.recorded_date, FoodRecord.total_grams, FoodRecord.target_grams, FoodRecord.count,
               case((FoodRecord.total_grams > 0, None), else_=FoodRecord.entries_json).label("entries_json"))
        .where(FoodRecord.pet_id == pet_id, FoodRecord.recorded_date >= start, FoodRecord.recorded_date <= end)
        .order_by(FoodRecord.recorded_date)
    )
    result = {}
    for day in rows:
        released = _released_day(day)
        entries = released.readable_entries()
        if released.had_meals or any(e.type == "eating" for e in entries):
            result[day.recorded_date] = day.total_grams
        elif entries:  # 다 지운 날은 줄이 남아 있어도 기록이 없는 날이다
            result[day.recorded_date] = None
    return result


async def eaten_by_day(db: AsyncSession, pet_id: UUID, start: date, end: date) -> dict[date, float]:
    """그날 먹은 양(g). 먹은 양을 모르는 날(배식만 적은 날)은 넣지 않는다."""
    days = await food_by_day(db, pet_id, start, end)
    return {day: grams for day, grams in days.items() if grams is not None}


# ── 출시된 앱이 쓰는 하루치 API ────────────────────────────────────────

async def upsert_record(db: AsyncSession, pet_id: UUID, data: FoodRecordCreate) -> FoodRecord:
    """출시된 앱의 저장. 하루치를 바꾸되 새 앱의 끼니는 남긴다."""
    await _lock(db, pet_id)
    meals = await _meals_on(db, pet_id, data.recorded_date)
    gone = set(await db.scalars(select(DeletedRecord.entry_key).where(
        DeletedRecord.pet_id == pet_id, DeletedRecord.recorded_date == data.recorded_date,
        DeletedRecord.entry_key.is_not(None))))
    sent = _released_day(data)
    if meals or gone:
        before = _released_day(await get_record_by_date(db, pet_id, data.recorded_date))
        _keep_meals(sent, before, meals, lambda key: _content_id(pet_id, data.recorded_date, key) in gone)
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
    meals = await db.execute(
        delete(FoodMeal).where(FoodMeal.pet_id == pet_id, FoodMeal.recorded_date == recorded_date)
        .returning(FoodMeal.id)
    )
    await deleted_record_service.mark(db, pet_id, list(meals.scalars()), recorded_date)
