"""보호자가 표시하는 새의 상태: 이유 중, 산란기, 수의사와 정한 감량, 진료받은 날.

여기서는 저장만 한다. 알림에 어떻게 쓰는지는 health_model.py에 있다. 권한은 부르는 쪽이 확인한다.
"""
from datetime import date
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.bird_care import BirdCare
from app.models.pet import Pet
from app.services.health_model import VET_SEEN


async def get_all(db: AsyncSession, pet_id: UUID) -> list[BirdCare]:
    return list(await db.scalars(
        select(BirdCare).where(BirdCare.pet_id == pet_id).order_by(BirdCare.started_on)))


async def set_state(db: AsyncSession, pet_id: UUID, state: str | None, since: date) -> None:
    """[since]부터 [state]다. None이면 없음. 그날이나 그 뒤에 시작했다고 표시한 것은 이것으로 바뀐다.

    그래서 잘못 표시하고 같은 날 고치면 처음부터 없던 일이 된다.
    """
    await db.execute(select(Pet.id).where(Pet.id == pet_id).with_for_update())  # 한 번에 하나씩 바꾼다
    for care in await get_all(db, pet_id):
        if care.kind == VET_SEEN:
            continue
        if care.started_on >= since or (care.ended_on is None and care.kind == state):
            await db.delete(care)
        elif care.ended_on is None or care.ended_on > since:
            care.ended_on = since
    await db.flush()
    if state:
        db.add(BirdCare(pet_id=pet_id, kind=state, started_on=since))
        await db.flush()


async def mark_vet_seen(db: AsyncSession, pet_id: UUID, day: date) -> None:
    await db.execute(insert(BirdCare).values(
        pet_id=pet_id, kind=VET_SEEN, started_on=day, ended_on=day).on_conflict_do_nothing())
