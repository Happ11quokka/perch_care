"""보호자가 표시하는 새의 상태: 이유 중, 산란기, 수의사와 정한 감량, 진료받은 날.

진료는 두 가지로 저장한다. 줄었다고 알리는 중에 표시한 것(VET_SEEN)만 그날 체중을 새 평소로 삼는다. 검진만 다녀온
것(VET_VISIT)은 날짜만 남아, 그날이나 그 뒤에 잰 낮은 체중을 가리지 않는다.

누른 것을 그대로 쌓고, 상태가 언제부터 언제까지였는지는 읽을 때 정한다. 되돌리기는 그 줄을 지우는 것뿐이다.
알림에 어떻게 쓰는지는 health_model.py에 있다. 권한은 부르는 쪽이 확인한다.
"""
from collections.abc import Iterable
from datetime import date
from typing import NamedTuple
from uuid import UUID

from sqlalchemy import delete, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.bird_care import BirdCare
from app.models.pet import Pet
from app.services.health_model import VET_SEEN, VET_VISIT

VISITS = (VET_SEEN, VET_VISIT)
_NONE = "none"  # 앞의 상태가 끝났다


class Mark(NamedTuple):
    """start부터 end 전날까지. end가 None이면 지금도 그렇고, 그런 상태는 한 마리에 하나뿐이다."""
    kind: str
    start: date
    end: date | None = None
    weight: float | None = None
    id: UUID | None = None  # 이것을 표시한 줄


def follow(rows: Iterable[BirdCare]) -> list[Mark]:
    """누른 차례대로의 줄을 시작한 날 순서의 상태와 진료로 바꾼다."""
    visits, states = [], []
    for row in rows:
        if row.kind in VISITS:
            visits.append(Mark(row.kind, row.started_on, row.started_on, row.weight, row.id))
            continue
        since, kept = row.started_on, []
        for state in states:
            # 그날이나 그 뒤에 시작했다고 표시한 것은 이것으로 바뀐다. 같은 상태를 다시 고르면 시작한 날만 고친 것이다.
            if state.start >= since or (state.end is None and state.kind == row.kind):
                continue
            kept.append(state._replace(end=since) if state.end is None or state.end > since else state)
        states = kept if row.kind == _NONE else [*kept, Mark(row.kind, since, id=row.id)]
    return sorted([*visits, *states], key=lambda mark: mark.start)


async def _rows(db: AsyncSession, pet_id: UUID) -> list[BirdCare]:
    return list(await db.scalars(
        select(BirdCare).where(BirdCare.pet_id == pet_id).order_by(BirdCare.created_at, BirdCare.id)))


async def get_all(db: AsyncSession, pet_id: UUID) -> list[Mark]:
    return follow(await _rows(db, pet_id))


async def _lock(db: AsyncSession, pet_id: UUID) -> None:
    await db.execute(select(Pet.id).where(Pet.id == pet_id).with_for_update())  # 한 번에 하나씩 바꾼다


async def set_state(db: AsyncSession, pet_id: UUID, state: str | None, since: date) -> None:
    """[since]부터 [state]다. None이면 앞의 상태가 그날 끝났다."""
    await _lock(db, pet_id)
    rows = await _rows(db, pet_id)
    new = BirdCare(pet_id=pet_id, kind=state or _NONE, started_on=since)
    if [m._replace(id=None) for m in follow([*rows, new])] != [m._replace(id=None) for m in follow(rows)]:
        db.add(new)
        await db.flush()


async def forget_state(db: AsyncSession, pet_id: UUID, start: date | None = None) -> None:
    """[start]에 시작했다고 한 상태, None이면 지금 상태를 잘못 표시했다. 그것을 누르지 않은 때로 돌아간다."""
    await _lock(db, pet_id)
    for mark in await get_all(db, pet_id):
        if mark.kind not in VISITS and (mark.end is None if start is None else mark.start == start):
            await db.execute(delete(BirdCare).where(BirdCare.id == mark.id))


async def forget_vet_visit(db: AsyncSession, pet_id: UUID, day: date) -> None:
    await db.execute(delete(BirdCare).where(
        BirdCare.pet_id == pet_id, BirdCare.kind.in_(VISITS), BirdCare.started_on == day))


async def mark_vet_seen(
    db: AsyncSession, pet_id: UUID, day: date, *, resets: bool, weight: float | None = None,
) -> None:
    """[resets]면 지금 체중([weight])이 새 평소다. 같은 날에는 하나다. 평소를 새로 잡은 표시는 다시 보내도 그대로다."""
    await _lock(db, pet_id)
    visit = next((r for r in await _rows(db, pet_id) if r.kind in VISITS and r.started_on == day), None)
    if visit and not resets:
        return
    if not visit:
        visit = BirdCare(pet_id=pet_id, started_on=day)
        db.add(visit)
    visit.kind, visit.weight = (VET_SEEN, weight) if resets else (VET_VISIT, None)
    await db.flush()
