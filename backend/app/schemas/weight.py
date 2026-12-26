from pydantic import AwareDatetime, BaseModel, Field
from datetime import date, datetime, time
from uuid import UUID


class WeightRecordCreate(BaseModel):
    recorded_date: date
    weight: float
    memo: str | None = None
    # 출시된 앱이 전부터 보내던 측정 시각. 이상한 값이어도 전처럼 받는다.
    recorded_hour: object = None
    recorded_minute: object = None

    @property
    def measured_time(self) -> time | None:
        try:
            return time(self.recorded_hour, self.recorded_minute)
        except (TypeError, ValueError):
            return None


class WeightRecordResponse(BaseModel):
    id: UUID
    pet_id: UUID
    recorded_date: date
    weight: float
    memo: str | None = None
    created_at: datetime
    updated_at: datetime

    model_config = {"from_attributes": True}


class MonthlyAverage(BaseModel):
    month: int
    avg_weight: float


class WeeklyData(BaseModel):
    recorded_date: date
    weight: float


class WeightMeasurementCreate(BaseModel):
    id: UUID
    recorded_date: date
    measured_time: time | None = None
    weight: float = Field(gt=0, le=100_000, allow_inf_nan=False)
    memo: str | None = Field(default=None, max_length=500)
    entered_at: AwareDatetime
    utc_offset_minutes: int = Field(ge=-1440, le=1440)
    # 보내기 전에 고쳤으면 고친 순간. 이미 저장된 측정이면 체중과 시각을 이 값으로 바꾼다.
    edited_at: AwareDatetime | None = None


class WeightMeasurementEdit(BaseModel):
    weight: float = Field(gt=0, le=100_000, allow_inf_nan=False)
    measured_time: time | None
    edited_at: AwareDatetime  # 앱에서 고친 순간


class WeightMeasurementResponse(BaseModel):
    id: UUID
    pet_id: UUID
    recorded_date: date
    measured_time: time | None
    weight: float
    memo: str | None
    source: str
    created_at: datetime
    updated_at: datetime

    model_config = {"from_attributes": True}
