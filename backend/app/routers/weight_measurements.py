from datetime import date
from uuid import UUID

from fastapi import APIRouter, Depends, Query
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.dependencies import verify_pet_ownership
from app.models.pet import Pet
from app.schemas.weight import WeightMeasurementCreate, WeightMeasurementResponse
from app.services import weight_service

router = APIRouter(prefix="/pets/{pet_id}/weight-measurements", tags=["weights"])


@router.get("/", response_model=list[WeightMeasurementResponse])
async def list_weight_measurements(
    pet_id: UUID,
    start: date | None = Query(None),
    end: date | None = Query(None),
    pet: Pet = Depends(verify_pet_ownership),
    db: AsyncSession = Depends(get_db),
):
    return await weight_service.list_measurements(db, pet_id, start, end)


@router.post("/", response_model=WeightMeasurementResponse, status_code=201)
async def add_weight_measurement(
    pet_id: UUID,
    request: WeightMeasurementCreate,
    pet: Pet = Depends(verify_pet_ownership),
    db: AsyncSession = Depends(get_db),
):
    """같은 id를 다시 보내도 한 번만 저장된다."""
    return await weight_service.add_measurement(db, pet, request)
