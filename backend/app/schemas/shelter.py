from datetime import date, datetime, time
from typing import Any, Literal
from uuid import UUID

from pydantic import BaseModel, Field, field_validator

from app.schemas.notification_settings import TimezoneName


class ClaimChallengeResponse(BaseModel):
    challenge: str


class ShelterClaim(BaseModel):
    serial: str = Field(max_length=32)
    challenge: str = Field(max_length=1000)
    proof: str = Field(max_length=64, pattern="^[0-9a-f]{64}$")
    timezone: TimezoneName


class ShelterBirdsUpdate(BaseModel):
    pet_ids: list[UUID] = Field(min_length=1, max_length=50)


class ShelterResponse(BaseModel):
    id: UUID
    serial: str
    is_virtual: bool
    pet_ids: list[UUID]
    last_seen_at: datetime | None
    battery_percent: int | None
    firmware: str | None
    connected: bool  # 얼마 동안 연락이 없으면 끊긴 것인지는 서버가 정한다
    low_battery: bool
    today_count: int  # 쉼터가 있는 곳의 오늘 잰 횟수. 새를 모르는 값과 뺀 값도 센다
    alerts_enabled: bool


class ShelterAlertsUpdate(BaseModel):
    enabled: bool


class QuestionReading(BaseModel):
    id: UUID
    measured_time: time
    weight: float

    model_config = {"from_attributes": True}


class QuestionBird(BaseModel):
    pet_id: UUID
    recent_weight: float | None


class ShelterQuestion(BaseModel):
    """어느 새인지 물어볼 측정 묶음. 한 번에 답할 수 있게 비슷한 값끼리 모았다."""
    shelter_id: UUID
    recorded_date: date
    readings: list[QuestionReading]  # 잰 순서
    birds: list[QuestionBird]


class ReadingBirdUpdate(BaseModel):
    """측정의 새를 정하거나, 옮기거나, 뺀다. null은 어느 새도 아니라는 뜻이다."""
    reading_ids: list[UUID] = Field(min_length=1, max_length=500)
    # 앱이 보던 새. 그사이 다른 기기에서 바꾼 측정은 건드리지 않는다. 아직 모르던 값이면 null.
    from_pet_id: UUID | None
    to_pet_id: UUID | None


class ReadingBirdResponse(BaseModel):
    applied: list[UUID]
    skipped: list[UUID]  # 다른 곳에서 이미 정리한 측정


class ReadingRestore(BaseModel):
    reading_ids: list[UUID] = Field(min_length=1, max_length=500)


class ReadingResponse(BaseModel):
    id: UUID
    shelter_id: UUID
    recorded_date: date
    measured_time: time
    weight: float
    pet_id: UUID | None  # null이면 아직 모르거나(excluded가 거짓) 어느 새도 아니다
    excluded: bool


class ShelterClaimResponse(BaseModel):
    shelter: ShelterResponse
    # 아래 둘은 기기에 넘겨 준다. 토큰은 이 응답에서만 볼 수 있다.
    device_token: str
    claim_id: UUID


class VirtualDeviceResponse(BaseModel):
    serial: str
    key: str


class ShelterBlockUpdate(BaseModel):
    blocked: bool


# ── 기기가 보내는 값 ─────────────────────────────────────────────────────

class DeviceReading(BaseModel):
    """안정된 값 하나. 기기는 시계가 틀릴 수 있어 시각 대신 잰 뒤 지난 시간을 보낸다."""
    id: str = Field(min_length=1, max_length=64)
    claim_id: UUID
    weight_g: float = Field(gt=0, le=100_000, allow_inf_nan=False)
    stable: bool
    age_seconds: float = Field(ge=0, le=30 * 86_400, allow_inf_nan=False)


class DeviceReport(BaseModel):
    """기기가 보내는 묶음. 측정이 없으면 살아 있다는 신호다.

    기기는 응답을 받을 때까지 같은 묶음을 다시 보낸다. 값 하나가 이상하다고 묶음을 거절하면 뒤의
    측정까지 영영 막히므로, 측정은 하나씩 따로 확인하고 상태 값은 이상하면 버린다.
    """
    readings: list[Any] = Field(default=[], max_length=100)
    battery_percent: int | None = None
    firmware: str | None = None

    @field_validator("battery_percent", mode="before")
    @classmethod
    def _battery(cls, value: Any) -> int | None:
        ok = isinstance(value, (int, float)) and not isinstance(value, bool) and 0 <= value <= 100
        return round(value) if ok else None

    @field_validator("firmware", mode="before")
    @classmethod
    def _firmware(cls, value: Any) -> str | None:
        return value[:32] if isinstance(value, str) else None


ReadingResult = Literal["saved", "waiting", "duplicate", "ignored"]


class DeviceReportResponse(BaseModel):
    """보낸 순서대로. saved 저장, waiting 새를 정해야 함, duplicate 이미 받음, ignored 쓸 수 없는 값."""
    results: list[ReadingResult]
