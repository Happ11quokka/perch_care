from uuid import UUID

from fastapi import APIRouter, Depends, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.dependencies import get_current_user_id, verify_admin_api_key
from app.schemas.feature_switch import (
    EnabledFeaturesResponse, SwitchResponse, SwitchUpdate, TesterCreate, TesterResponse,
)
from app.services import feature_switch_service as service
from app.services.feature_switch_service import Feature

router = APIRouter(prefix="/feature-switches", tags=["feature-switches"])
admin_router = APIRouter(prefix="/admin", tags=["admin"], dependencies=[Depends(verify_admin_api_key)])


@router.get("", response_model=EnabledFeaturesResponse)
async def get_enabled_features(
    user_id: UUID = Depends(get_current_user_id), db: AsyncSession = Depends(get_db),
):
    return {"enabled": sorted(await service.enabled_features(db, user_id))}


@admin_router.get("/feature-switches", response_model=list[SwitchResponse])
async def list_switches(db: AsyncSession = Depends(get_db)):
    return await service.list_switches(db)


@admin_router.put("/feature-switches/{feature}", status_code=status.HTTP_204_NO_CONTENT)
async def set_switch(feature: Feature, body: SwitchUpdate, db: AsyncSession = Depends(get_db)):
    await service.set_state(db, feature, body.state)


@admin_router.get("/feature-testers", response_model=list[TesterResponse])
async def list_testers(db: AsyncSession = Depends(get_db)):
    return await service.list_testers(db)


@admin_router.post("/feature-testers", status_code=status.HTTP_204_NO_CONTENT)
async def add_tester(body: TesterCreate, db: AsyncSession = Depends(get_db)):
    await service.add_tester(db, body.email)


@admin_router.delete("/feature-testers/{user_id}", status_code=status.HTTP_204_NO_CONTENT)
async def remove_tester(user_id: UUID, db: AsyncSession = Depends(get_db)):
    await service.remove_tester(db, user_id)
