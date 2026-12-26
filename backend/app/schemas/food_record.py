from pydantic import AwareDatetime, BaseModel, Field
from datetime import date, datetime, time
from typing import Literal
from uuid import UUID
from app.schemas.registered_food import FoodName


class FoodRecordCreate(BaseModel):
    recorded_date: date
    total_grams: float
    target_grams: float
    count: int = 1
    entries_json: str | None = None


class FoodRecordResponse(BaseModel):
    id: UUID
    pet_id: UUID
    recorded_date: date
    total_grams: float
    target_grams: float
    count: int
    entries_json: str | None = None
    created_at: datetime
    updated_at: datetime

    model_config = {"from_attributes": True}


class FoodDayTotal(BaseModel):
    recorded_date: date
    eaten_grams: float | None  # 준 양만 적어 먹은 양을 모르는 날은 null


class MealCreate(BaseModel):
    id: UUID
    recorded_date: date
    recorded_time: time | None = None
    food_id: UUID | None = None
    food_name: FoodName
    grams: float = Field(ge=0, le=100_000, allow_inf_nan=False)
    memo: str | None = Field(default=None, max_length=500)
    # 앱에서 적거나 고친 순간. 이미 저장된 끼니보다 나중이면 사료와 양을 이 값으로 바꾼다.
    edited_at: AwareDatetime | None = None


class MealEdit(BaseModel):
    recorded_date: date  # 출시된 앱의 항목은 날짜로 찾는다. 날짜는 바꿀 수 없다.
    food_id: UUID | None = None
    food_name: FoodName
    grams: float = Field(ge=0, le=100_000, allow_inf_nan=False)
    edited_at: AwareDatetime  # 앱에서 고친 순간


class MealResponse(BaseModel):
    id: UUID
    recorded_date: date
    recorded_time: time | None
    food_id: UUID | None
    food_name: str
    grams: float
    memo: str | None
    type: Literal["eating", "serving"]
    updated_at: datetime | None  # 출시된 앱의 항목은 적은 순간을 몰라 null
    legacy: bool  # 출시된 앱이 적은 항목. 내용이 바뀌면 id도 바뀐다.

    model_config = {"from_attributes": True}
