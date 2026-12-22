import hashlib
from uuid import UUID

from fastapi import APIRouter, Depends, Request, status
from fastapi.security import HTTPAuthorizationCredentials
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.dependencies import get_current_user_id, security, verify_admin_api_key
from app.limiter import limiter
from app.schemas.shelter import (
    ClaimChallengeResponse, DeviceReport, DeviceReportResponse, ReadingBirdResponse, ReadingBirdUpdate,
    ReadingResponse, ReadingRestore, ShelterAlertsUpdate, ShelterBirdsUpdate, ShelterBlockUpdate, ShelterClaim,
    ShelterClaimResponse, ShelterQuestion, ShelterResponse, VirtualDeviceResponse,
)
from app.services import shelter_reading_service, shelter_service as service
from app.services.feature_switch_service import Feature, require_feature

router = APIRouter(prefix="/shelters", tags=["shelters"], dependencies=[Depends(require_feature(Feature.SHELTER))])
# 기기는 로그인하지 않는다. 등록할 때 받은 토큰을 쓰고, 스위치는 주인을 기준으로 확인한다.
device_router = APIRouter(prefix="/shelter-device", tags=["shelters"])
admin_router = APIRouter(prefix="/admin/shelters", tags=["admin"], dependencies=[Depends(verify_admin_api_key)])


def _device_key(request: Request) -> str:
    """호출 제한은 기기마다 센다. 집집마다 IP를 나눠 쓸 수 있고, 토큰 원문은 남기지 않는다."""
    return hashlib.sha256(request.headers.get("Authorization", "").encode()).hexdigest()


@router.get("/", response_model=list[ShelterResponse])
async def list_shelters(user_id: UUID = Depends(get_current_user_id), db: AsyncSession = Depends(get_db)):
    return await service.list_owned(db, user_id)


@router.post("/claim-challenge", response_model=ClaimChallengeResponse)
async def create_claim_challenge(user_id: UUID = Depends(get_current_user_id)):
    return {"challenge": service.create_challenge(user_id)}


@router.post("/claim", response_model=ShelterClaimResponse)
async def claim_shelter(
    request: ShelterClaim, user_id: UUID = Depends(get_current_user_id), db: AsyncSession = Depends(get_db),
):
    shelter, token = await service.claim(db, user_id, request)
    [described] = await service.describe(db, [shelter])
    return {"shelter": described, "device_token": token, "claim_id": shelter.claim_id}


@router.post("/virtual-device", response_model=VirtualDeviceResponse)
async def create_virtual_device(user_id: UUID = Depends(get_current_user_id), db: AsyncSession = Depends(get_db)):
    shelter = await service.create_virtual_device(db, user_id)
    return {"serial": shelter.serial, "key": shelter.device_key.hex()}


@router.get("/questions", response_model=list[ShelterQuestion])
async def list_questions(user_id: UUID = Depends(get_current_user_id), db: AsyncSession = Depends(get_db)):
    """어느 새인지 물어볼 측정. 가장 최근에 잰 묶음이 먼저다."""
    return await shelter_reading_service.list_questions(db, user_id)


@router.get("/readings", response_model=list[ReadingResponse])
async def list_readings(user_id: UUID = Depends(get_current_user_id), db: AsyncSession = Depends(get_db)):
    """최근 30일의 측정. 뺀 측정은 언제 쟀든 함께 온다."""
    return await shelter_reading_service.list_readings(db, user_id)


@router.put("/readings/restore", status_code=status.HTTP_204_NO_CONTENT)
async def restore_readings(
    request: ReadingRestore, user_id: UUID = Depends(get_current_user_id), db: AsyncSession = Depends(get_db),
):
    await shelter_reading_service.restore(db, user_id, request.reading_ids)


@router.put("/readings/bird", response_model=ReadingBirdResponse)
async def set_reading_bird(
    request: ReadingBirdUpdate, user_id: UUID = Depends(get_current_user_id), db: AsyncSession = Depends(get_db),
):
    applied, skipped = await shelter_reading_service.set_bird(
        db, user_id, request.reading_ids, request.from_pet_id, request.to_pet_id)
    return {"applied": applied, "skipped": skipped}


@router.put("/{shelter_id}/alerts", response_model=ShelterResponse)
async def set_shelter_alerts(
    shelter_id: UUID,
    request: ShelterAlertsUpdate,
    user_id: UUID = Depends(get_current_user_id),
    db: AsyncSession = Depends(get_db),
):
    shelter = await service.get_owned(db, user_id, shelter_id)
    shelter.alerts_enabled = request.enabled
    [described] = await service.describe(db, [shelter])
    return described


@router.put("/{shelter_id}/birds", response_model=ShelterResponse)
async def set_shelter_birds(
    shelter_id: UUID,
    request: ShelterBirdsUpdate,
    user_id: UUID = Depends(get_current_user_id),
    db: AsyncSession = Depends(get_db),
):
    shelter = await service.get_owned(db, user_id, shelter_id)
    await service.set_birds(db, user_id, shelter, request.pet_ids)
    [described] = await service.describe(db, [shelter])
    return described


@router.delete("/{shelter_id}", status_code=status.HTTP_204_NO_CONTENT)
async def release_shelter(
    shelter_id: UUID, user_id: UUID = Depends(get_current_user_id), db: AsyncSession = Depends(get_db),
):
    await service.release(db, await service.get_owned(db, user_id, shelter_id))


@device_router.post("/readings", response_model=DeviceReportResponse)
@limiter.limit("60/minute", key_func=_device_key)
async def receive_readings(
    request: Request,
    report: DeviceReport,
    credentials: HTTPAuthorizationCredentials = Depends(security),
    db: AsyncSession = Depends(get_db),
):
    shelter = await service.authenticate(db, credentials.credentials)
    results = await service.receive(db, shelter, report)
    # 기기는 200을 받으면 가진 측정을 지운다. 응답보다 먼저 확실히 저장한다.
    await db.commit()
    return {"results": results}


@admin_router.put("/{serial}/blocked", status_code=status.HTTP_204_NO_CONTENT)
async def set_blocked(serial: str, request: ShelterBlockUpdate, db: AsyncSession = Depends(get_db)):
    await service.set_blocked(db, await service.get_by_serial(db, serial), request.blocked)


@admin_router.delete("/{serial}/owner", status_code=status.HTTP_204_NO_CONTENT)
async def release_for_owner(serial: str, db: AsyncSession = Depends(get_db)):
    """주인이 연결을 끊지 않고 판 기기를 다음 주인이 등록할 수 있게 한다."""
    await service.release(db, await service.get_by_serial(db, serial))
