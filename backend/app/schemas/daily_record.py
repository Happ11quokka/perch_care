from pydantic import AwareDatetime, BaseModel, Field
from datetime import date, datetime
from typing import Literal
from uuid import UUID


class DailyRecordCreate(BaseModel):
    recorded_date: date
    notes: str | None = None
    mood: str | None = None
    activity_level: int | None = None


class DailyRecordEdit(BaseModel):
    """하루 기록에서 바꿀 항목만 담는다. 안 보낸 항목은 그대로 두고 null은 지운다."""
    mood: Literal["great", "good", "normal", "bad", "sick"] | None = None
    notes: str | None = Field(default=None, max_length=2000)
    edited_at: AwareDatetime  # 앱에서 입력한 순간. 늦게 도착해도 더 나중 값을 덮지 않게 한다.


class DailyRecordResponse(BaseModel):
    id: UUID
    pet_id: UUID
    recorded_date: date
    notes: str | None = None
    mood: str | None = None
    activity_level: int | None = None
    created_at: datetime
    updated_at: datetime
    mood_edited_at: datetime | None = None
    notes_edited_at: datetime | None = None

    model_config = {"from_attributes": True}
