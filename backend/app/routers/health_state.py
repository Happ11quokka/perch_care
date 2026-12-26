from datetime import date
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
    """최근 기록이 평소와 다른지. 기존 건강 점수(/bhi)와는 별개다."""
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


@router.delete("/care", response_model=HealthStateResponse)
async def forget_care(
    pet_id: UUID,
    pet: Pet = Depends(verify_pet_ownership),
    db: AsyncSession = Depends(get_db),
):
    """지금 상태를 잘못 표시했다. 표시하지 않은 때로 돌아간다."""
    await bird_care_service.forget_state(db, pet_id)
    return await health_state_service.get_health_state(db, pet_id)


@router.delete("/care/{since}", response_model=HealthStateResponse)
async def forget_past_care(
    pet_id: UUID,
    since: date,
    pet: Pet = Depends(verify_pet_ownership),
    db: AsyncSession = Depends(get_db),
):
    """이미 끝난 것까지, since에 시작했다고 한 상태를 거둔다."""
    await bird_care_service.forget_state(db, pet_id, since)
    return await health_state_service.get_health_state(db, pet_id)


@router.post("/vet-visit", response_model=HealthStateResponse)
async def mark_vet_visit(
    pet_id: UUID,
    request: VetVisit,
    pet: Pet = Depends(verify_pet_ownership),
    db: AsyncSession = Depends(get_db),
):
    """진료받았다는 표시. 줄었다고 알리는 중이면 지금 체중이 새 평소가 된다. 같은 날을 다시 보내도 하나다."""
    before = await health_state_service.get_health_state(db, pet_id, until=request.date)
    odd = before.check_weight and before.check_weight.date == before.last_weight_date  # 잘못 적은 것 같은 값
    await bird_care_service.mark_vet_seen(
        db, pet_id, request.date, resets=before.visit_resets_usual, weight=None if odd else before.last_weight)
    return await health_state_service.get_health_state(db, pet_id)


@router.delete("/vet-visit/{day}", response_model=HealthStateResponse)
async def forget_vet_visit(
    pet_id: UUID,
    day: date,
    pet: Pet = Depends(verify_pet_ownership),
    db: AsyncSession = Depends(get_db),
):
    """진료 표시를 거둔다. 새 평소로 삼았던 것도 없던 일이 된다."""
    await bird_care_service.forget_vet_visit(db, pet_id, day)
    return await health_state_service.get_health_state(db, pet_id)
