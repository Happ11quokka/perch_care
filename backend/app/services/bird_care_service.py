"""보호자가 표시하는 새의 상태: 이유 중, 산란기, 수의사와 정한 감량, 진료받은 날.

진료는 두 가지로 저장한다. 줄었다고 알리는 중에 표시한 것(VET_SEEN)만 그날 체중을 새 평소로 삼는다. 검진만 다녀온
것(VET_VISIT)은 날짜만 남아, 그날이나 그 뒤에 잰 낮은 체중을 가리지 않는다.

여기서는 저장만 한다. 알림에 어떻게 쓰는지는 health_model.py에 있다. 권한은 부르는 쪽이 확인한다.
"""
from datetime import date
from uuid import UUID

from sqlalchemy import delete, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.bird_care import BirdCare
from app.models.pet import Pet
from app.services.health_model import VET_SEEN, VET_VISIT


_VISITS = (VET_SEEN, VET_VISIT)


async def get_all(db: AsyncSession, pet_id: UUID) -> list[BirdCare]:
    return list(await db.scalars(
        select(BirdCare).where(BirdCare.pet_id == pet_id).order_by(BirdCare.started_on)))


async def set_state(db: AsyncSession, pet_id: UUID, state: str | None, since: date) -> None:
    """[since]부터 [state]다. None이면 없음. 그날이나 그 뒤에 시작했다고 표시한 것은 이것으로 바뀐다.

    그래서 잘못 표시하고 같은 날 고치면 처음부터 없던 일이 된다.
    """
    await db.execute(select(Pet.id).where(Pet.id == pet_id).with_for_update())  # 한 번에 하나씩 바꾼다
    for care in await get_all(db, pet_id):
        if care.kind in _VISITS:
            continue
        if care.started_on >= since or (care.ended_on is None and care.kind == state):
            await db.delete(care)
        elif care.ended_on is None or care.ended_on > since:
            care.ended_on = since
    await db.flush()
    if state:
        db.add(BirdCare(pet_id=pet_id, kind=state, started_on=since))
        await db.flush()


async def forget_state(db: AsyncSession, pet_id: UUID) -> None:
    """지금 상태를 잘못 표시했다. 처음부터 없던 일로 하고, 그것을 표시하며 끝낸 앞의 상태는 다시 잇는다."""
    await db.execute(select(Pet.id).where(Pet.id == pet_id).with_for_update())
    states = [c for c in await get_all(db, pet_id) if c.kind not in _VISITS]
    wrong = next((c for c in states if c.ended_on is None), None)
    if wrong is None:
        return
    for care in states:
        if care.ended_on == wrong.started_on:
            care.ended_on = None
    await db.delete(wrong)
    await db.flush()


async def forget_vet_visit(db: AsyncSession, pet_id: UUID, day: date) -> None:
    await db.execute(delete(BirdCare).where(
        BirdCare.pet_id == pet_id, BirdCare.kind.in_(_VISITS), BirdCare.started_on == day))


async def mark_vet_seen(db: AsyncSession, pet_id: UUID, day: date, *, resets: bool) -> None:
    """[resets]면 그날 체중이 새 평소다. 같은 날에는 하나다. 평소를 새로 잡은 표시는 다시 보내도 그대로다."""
    await db.execute(select(Pet.id).where(Pet.id == pet_id).with_for_update())
    today = [c for c in await get_all(db, pet_id) if c.kind in _VISITS and c.started_on == day]
    if today and not resets:
        return
    for care in today:
        care.kind = VET_SEEN
    if not today:
        db.add(BirdCare(pet_id=pet_id, kind=VET_SEEN if resets else VET_VISIT, started_on=day, ended_on=day))
    await db.flush()
