from uuid import UUID

from fastapi import APIRouter, Depends
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.dependencies import get_current_user
from app.models.user import User
from app.schemas.registered_food import RegisteredFoodCreate, RegisteredFoodResponse
from app.services import registered_food_service

router = APIRouter(prefix="/registered-foods", tags=["food"])


@router.get("/", response_model=list[RegisteredFoodResponse], response_model_exclude_none=True)
async def list_registered_foods(
    user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    return await registered_food_service.list_foods(db, user.id)


@router.post("/", response_model=RegisteredFoodResponse, response_model_exclude_none=True, status_code=201)
async def register_food(
    request: RegisteredFoodCreate,
    user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """같은 id를 다시 보내도 한 번만 저장된다."""
    return await registered_food_service.register(db, user.id, request)


@router.delete("/{food_id}", status_code=204)
async def delete_registered_food(
    food_id: UUID,
    user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    await registered_food_service.delete_food(db, user.id, food_id)
