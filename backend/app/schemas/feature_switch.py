from datetime import datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel

SwitchState = Literal["off", "testers", "on"]


class EnabledFeaturesResponse(BaseModel):
    """이 사용자에게 켜진 기능만 담는다. 없으면 꺼진 것이다."""
    enabled: list[str]


class SwitchUpdate(BaseModel):
    state: SwitchState


class SwitchResponse(BaseModel):
    key: str
    label: str
    state: SwitchState
    updated_at: datetime | None


class TesterCreate(BaseModel):
    email: str


class TesterResponse(BaseModel):
    user_id: UUID
    email: str
    nickname: str | None
