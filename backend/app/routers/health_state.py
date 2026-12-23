from uuid import UUID

from fastapi import APIRouter, Depends
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.dependencies import verify_pet_ownership
from app.models.pet import Pet
from app.schemas.health_state import CareStateUpdate, HealthStateResponse, VetVisit
from app.services import bird_care_service, health_state_service

router = APIRouter(prefix="/pets/{pet_id}/health-state", tags=["health-state"])


@router.get("/", response_model=HealthStateResponse)
async def get_health_state(
    pet_id: UUID,
    pet: Pet = Depends(verify_pet_ownership),
    db: AsyncSession = Depends(get_db),
):
    """최근 90일 기록이 평소와 다른지. 기존 건강 점수(/bhi)와는 별개다."""
    return await health_state_service.get_health_state(db, pet_id)


@router.put("/care", response_model=HealthStateResponse)
async def set_care(
    pet_id: UUID,
    request: CareStateUpdate,
    pet: Pet = Depends(verify_pet_ownership),
    db: AsyncSession = Depends(get_db),
):
    """이유 중, 산란기, 수의사와 정한 감량, 없음. 바꾼 뒤의 건강 상태를 돌려준다."""
    await bird_care_service.set_state(db, pet_id, request.state, request.since)
    return await health_state_service.get_health_state(db, pet_id)


@router.post("/vet-visit", response_model=HealthStateResponse)
async def mark_vet_visit(
    pet_id: UUID,
    request: VetVisit,
    pet: Pet = Depends(verify_pet_ownership),
    db: AsyncSession = Depends(get_db),
):
    """진료받았다는 표시. 그날의 체중이 새 평소가 된다. 같은 날을 다시 보내도 하나다."""
    await bird_care_service.mark_vet_seen(db, pet_id, request.date)
    return await health_state_service.get_health_state(db, pet_id)
