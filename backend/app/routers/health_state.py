from uuid import UUID

from fastapi import APIRouter, Depends
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.dependencies import verify_pet_ownership
from app.models.pet import Pet
from app.schemas.health_state import HealthStateResponse
from app.services import health_state_service

router = APIRouter(prefix="/pets/{pet_id}/health-state", tags=["health-state"])


@router.get("/", response_model=HealthStateResponse)
async def get_health_state(
    pet_id: UUID,
    pet: Pet = Depends(verify_pet_ownership),
    db: AsyncSession = Depends(get_db),
):
    """최근 90일 기록이 평소와 다른지. 기존 건강 점수(/bhi)와는 별개다."""
    return await health_state_service.get_health_state(db, pet_id)
