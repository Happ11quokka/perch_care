from datetime import date
from uuid import UUID

from fastapi import APIRouter, Depends, Query, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.dependencies import get_current_user_id, verify_admin_api_key
from app.schemas.hospital import (
    AdminHospitalResponse,
    AdminReportResponse,
    HolidayOverrideRequest,
    HolidayResponse,
    HospitalChangeResponse,
    HospitalCreate,
    HospitalListResponse,
    HospitalResponse,
    HospitalUpdate,
    ImportResult,
    Region,
    ReportCreate,
)
from app.services import hospital_service as service

router = APIRouter(prefix="/hospitals", tags=["hospitals"], dependencies=[Depends(get_current_user_id)])
admin_router = APIRouter(prefix="/admin", tags=["admin"], dependencies=[Depends(verify_admin_api_key)])


@router.get("/", response_model=HospitalListResponse)
async def list_hospitals(
    region: Region | None = None, emergency: bool = False, overseas: bool = False, db: AsyncSession = Depends(get_db)
):
    """조류 진료 병원 목록. 거리는 앱이 계산한다. 사용자 위치는 받지 않는다(접속 기록에 남기 때문이다).

    확인을 마친 해외 병원은 overseas=true일 때만 넣는다. 이 값을 모르는 앱은 모두 한국 병원으로 보여 주기 때문이다.
    """
    return await service.list_hospitals(db, region, emergency, overseas)


@router.get("/{hospital_id}", response_model=HospitalResponse)
async def get_hospital(hospital_id: UUID, db: AsyncSession = Depends(get_db)):
    return await service.get_hospital(db, hospital_id)


@router.post("/{hospital_id}/reports", status_code=status.HTTP_204_NO_CONTENT)
async def report_hospital(
    hospital_id: UUID, request: ReportCreate,
    user_id: UUID = Depends(get_current_user_id), db: AsyncSession = Depends(get_db),
):
    """틀린 정보를 알린다. 처리 전에 같은 것을 다시 보내면 앞의 신고를 고친다. 하루 한도를 넘으면 429."""
    await service.report(db, hospital_id, user_id, request)


@admin_router.get("/hospitals", response_model=list[AdminHospitalResponse])
async def admin_list_hospitals(db: AsyncSession = Depends(get_db)):
    return await service.list_admin_hospitals(db)


@admin_router.post("/hospitals", response_model=AdminHospitalResponse, status_code=status.HTTP_201_CREATED)
async def create_hospital(request: HospitalCreate, db: AsyncSession = Depends(get_db)):
    return await service.create_hospital(db, request)


@admin_router.post("/hospitals/import", response_model=ImportResult)
async def import_draft(db: AsyncSession = Depends(get_db)):
    """저장소에 있는 초안을 등록한다. 다시 실행해도 된다."""
    return await service.import_draft(db)


@admin_router.patch("/hospitals/{hospital_id}", response_model=AdminHospitalResponse)
async def update_hospital(hospital_id: UUID, request: HospitalUpdate, db: AsyncSession = Depends(get_db)):
    return await service.update_hospital(db, hospital_id, request)


@admin_router.get("/hospitals/{hospital_id}/changes", response_model=list[HospitalChangeResponse])
async def list_changes(hospital_id: UUID, db: AsyncSession = Depends(get_db)):
    return await service.list_changes(db, hospital_id)


@admin_router.get("/hospital-reports", response_model=list[AdminReportResponse])
async def list_reports(db: AsyncSession = Depends(get_db)):
    """처리하지 않은 신고. 오래된 순."""
    return await service.list_reports(db)


@admin_router.post("/hospital-reports/{report_id}/resolve", status_code=status.HTTP_204_NO_CONTENT)
async def resolve_report(report_id: UUID, db: AsyncSession = Depends(get_db)):
    await service.resolve_report(db, report_id)


@admin_router.get("/holidays", response_model=list[HolidayResponse])
async def list_holidays(year: int = Query(ge=2026, le=2050), db: AsyncSession = Depends(get_db)):
    return await service.list_holidays(db, year)


@admin_router.put("/holidays/{day}", response_model=HolidayResponse)
async def set_holiday(day: date, request: HolidayOverrideRequest, db: AsyncSession = Depends(get_db)):
    return await service.set_holiday(db, day, request.name, request.is_holiday)


@admin_router.delete("/holidays/{day}", status_code=status.HTTP_204_NO_CONTENT)
async def clear_holiday(day: date, db: AsyncSession = Depends(get_db)):
    await service.clear_holiday(db, day)
