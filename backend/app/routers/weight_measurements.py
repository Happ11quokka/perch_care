from datetime import date
from uuid import UUID

from fastapi import APIRouter, Depends, Query
from pydantic import AwareDatetime
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.dependencies import verify_pet_ownership
from app.models.pet import Pet
from app.schemas.weight import WeightMeasurementCreate, WeightMeasurementEdit, WeightMeasurementResponse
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
    """같은 id를 다시 보내도 한 번만 저장된다. 지운 id면 410."""
    return await weight_service.add_measurement(db, pet, request)


@router.patch("/{measurement_id}", response_model=WeightMeasurementResponse)
async def edit_weight_measurement(
    pet_id: UUID,
    measurement_id: UUID,
    request: WeightMeasurementEdit,
    pet: Pet = Depends(verify_pet_ownership),
    db: AsyncSession = Depends(get_db),
):
    """더 나중에 고친 값이 있으면 바꾸지 않고 그 값을 준다. 지운 id면 410."""
    return await weight_service.edit_measurement(db, pet, measurement_id, request)


@router.delete("/{measurement_id}", status_code=204)
async def delete_weight_measurement(
    pet_id: UUID,
    measurement_id: UUID,
    deleted_at: AwareDatetime = Query(..., description="앱에서 지운 순간"),
    pet: Pet = Depends(verify_pet_ownership),
    db: AsyncSession = Depends(get_db),
):
    """쉼터 측정은 목록과 대표값에서 뺀다. 이미 없어도 204."""
    await weight_service.delete_measurement(db, pet_id, measurement_id, deleted_at)
