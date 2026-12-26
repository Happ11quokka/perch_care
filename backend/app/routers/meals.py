from datetime import date
from uuid import UUID

from fastapi import APIRouter, Depends, Query
from pydantic import AwareDatetime
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.dependencies import verify_pet_ownership
from app.models.pet import Pet
from app.schemas.food_record import MealCreate, MealEdit, MealResponse
from app.services import food_record_service

router = APIRouter(prefix="/pets/{pet_id}/meals", tags=["food"])


@router.get("/", response_model=list[MealResponse])
async def list_meals(
    pet_id: UUID,
    start: date | None = Query(None),
    end: date | None = Query(None),
    pet: Pet = Depends(verify_pet_ownership),
    db: AsyncSession = Depends(get_db),
):
    """출시된 앱이 하루치로 저장한 항목도 함께 준다(`legacy`)."""
    return await food_record_service.list_meals(db, pet_id, start, end)


@router.post("/", response_model=MealResponse, status_code=201)
async def add_meal(
    pet_id: UUID,
    request: MealCreate,
    pet: Pet = Depends(verify_pet_ownership),
    db: AsyncSession = Depends(get_db),
):
    """같은 id를 다시 보내도 한 번만 저장된다. 지운 id면 410."""
    return await food_record_service.add_meal(db, pet, request)


@router.patch("/{meal_id}", response_model=MealResponse)
async def edit_meal(
    pet_id: UUID,
    meal_id: UUID,
    request: MealEdit,
    pet: Pet = Depends(verify_pet_ownership),
    db: AsyncSession = Depends(get_db),
):
    """더 나중에 고친 값이 있으면 바꾸지 않고 그 값을 준다. 지운 id면 410."""
    return await food_record_service.edit_meal(db, pet, meal_id, request)


@router.delete("/{meal_id}", status_code=204)
async def delete_meal(
    pet_id: UUID,
    meal_id: UUID,
    recorded_date: date = Query(...),
    deleted_at: AwareDatetime = Query(..., description="앱에서 지운 순간"),
    pet: Pet = Depends(verify_pet_ownership),
    db: AsyncSession = Depends(get_db),
):
    """이미 없어도 204."""
    await food_record_service.delete_meal(db, pet_id, meal_id, recorded_date, deleted_at)
