from pydantic import BaseModel, Field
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


class MealCreate(BaseModel):
    id: UUID
    recorded_date: date
    recorded_time: time | None = None
    food_id: UUID | None = None
    food_name: FoodName
    grams: float = Field(ge=0, le=100_000, allow_inf_nan=False)
    memo: str | None = Field(default=None, max_length=500)


class MealResponse(BaseModel):
    id: UUID | None  # null이면 출시된 앱이 적은 항목
    recorded_date: date
    recorded_time: time | None
    food_id: UUID | None
    food_name: str
    grams: float
    memo: str | None
    type: Literal["eating", "serving"]

    model_config = {"from_attributes": True}
