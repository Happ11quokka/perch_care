from enum import Enum

from pydantic import BaseModel, model_validator
from datetime import datetime
from uuid import UUID
from typing import Any

from app.services.released_app_wording import soften_check, soften_status


class VisionMode(str, Enum):
    full_body = "full_body"
    part_specific = "part_specific"
    droppings = "droppings"
    food = "food"


class VisionPart(str, Enum):
    eye = "eye"
    beak = "beak"
    feather = "feather"
    foot = "foot"


class HealthCheckCreate(BaseModel):
    check_type: str
    image_url: str | None = None
    result: dict[str, Any] = {}
    confidence_score: float | None = None
    status: str = "normal"
    checked_at: datetime


class HealthCheckResponse(BaseModel):
    id: UUID
    pet_id: UUID
    check_type: str
    image_url: str | None = None
    result: dict[str, Any]
    confidence_score: float | None = None
    status: str
    checked_at: datetime
    created_at: datetime

    model_config = {"from_attributes": True}

    @model_validator(mode="after")
    def _soften(self):
        """저장된 예전 결과도 지금의 기준으로 보여 준다. DB는 그대로 둔다."""
        if not self.result.get("wording"):
            self.result = soften_check(self.check_type, self.result)
            self.status = soften_status(self.check_type, self.status)
            self.confidence_score = None
        return self


class VisionAnalyzeResponse(BaseModel):
    id: UUID
    pet_id: UUID
    check_type: str
    image_url: str | None = None
    result: dict[str, Any]
    confidence_score: float | None = None
    status: str
    checked_at: datetime
    created_at: datetime

    model_config = {"from_attributes": True}
