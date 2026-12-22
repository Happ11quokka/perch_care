from datetime import date
from uuid import UUID

from fastapi import APIRouter, Depends, Query
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.dependencies import verify_pet_ownership
from app.models.pet import Pet
from app.schemas.food_record import MealCreate, MealResponse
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
    """출시된 앱이 하루치로 저장한 항목도 함께 준다. 그 항목은 id가 없다."""
    return await food_record_service.list_meals(db, pet_id, start, end)


@router.post("/", response_model=MealResponse, status_code=201)
async def add_meal(
    pet_id: UUID,
    request: MealCreate,
    pet: Pet = Depends(verify_pet_ownership),
    db: AsyncSession = Depends(get_db),
):
    """같은 id를 다시 보내도 한 번만 저장된다."""
    return await food_record_service.add_meal(db, pet, request)
