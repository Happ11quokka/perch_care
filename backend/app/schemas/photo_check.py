from datetime import datetime
from typing import Literal

from pydantic import BaseModel, ConfigDict

from app.schemas.health_check import HealthCheckResponse


class PhotoCheckResponse(BaseModel):
    """outcome에 따라 채워지는 항목이 다르다. 횟수를 쓰는 것은 checked뿐이다."""
    model_config = ConfigDict(from_attributes=True)

    outcome: Literal["checked", "retake", "limit_reached"]
    check: HealthCheckResponse | None = None
    reason: Literal["blurry", "no_subject", "target_not_visible"] | None = None
    monthly_limit: int | None = None
    resets_at: datetime | None = None
