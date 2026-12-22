from datetime import datetime, timezone
from uuid import UUID

from fastapi import HTTPException, status
from sqlalchemy import select, update
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.registered_food import RegisteredFood
from app.schemas.registered_food import RegisteredFoodCreate


async def list_foods(db: AsyncSession, user_id: UUID) -> list[RegisteredFood]:
    result = await db.execute(
        select(RegisteredFood)
        .where(RegisteredFood.user_id == user_id, RegisteredFood.deleted_at.is_(None))
        .order_by(RegisteredFood.created_at)
    )
    return list(result.scalars().all())


async def register(db: AsyncSession, user_id: UUID, data: RegisteredFoodCreate) -> RegisteredFood:
    """사료를 등록한다. 이미 받은 ID면 저장된 사료를 그대로 돌려준다."""
    await db.execute(
        insert(RegisteredFood)
        .values(id=data.id, user_id=user_id, name=data.name, kind=data.kind,
                nutrients=data.nutrients.model_dump(exclude_none=True))
        .on_conflict_do_nothing(index_elements=["id"])
    )
    result = await db.execute(
        select(RegisteredFood).where(RegisteredFood.id == data.id, RegisteredFood.user_id == user_id)
    )
    food = result.scalar_one_or_none()
    if food is None:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Food id already in use")
    return food


async def delete_food(db: AsyncSession, user_id: UUID, food_id: UUID) -> None:
    """목록에서 뺀다. 기록은 이름과 양을 따로 갖고 있어 바뀌지 않는다."""
    result = await db.execute(
        update(RegisteredFood)
        .where(RegisteredFood.id == food_id, RegisteredFood.user_id == user_id, RegisteredFood.deleted_at.is_(None))
        .values(deleted_at=datetime.now(timezone.utc))
    )
    if result.rowcount == 0:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Food not found")
