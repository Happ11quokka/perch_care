from datetime import datetime
from typing import Annotated, Literal
from uuid import UUID

from pydantic import AfterValidator, BaseModel, Field, StringConstraints

FoodName = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=200)]


class NutrientAmount(BaseModel):
    value: float = Field(ge=0, allow_inf_nan=False)
    bound: Literal["min", "max"] | None = None  # 봉지에 적힌 "이상" / "이하"


def _at_most(limit: float):
    def check(amount: NutrientAmount) -> NutrientAmount:
        if amount.value > limit:
            raise ValueError(f"must be at most {limit}")
        return amount

    return AfterValidator(check)


Percent = Annotated[NutrientAmount, _at_most(100)]
# 순수한 지방도 1g에 약 9kcal이다. 더 크면 kcal/kg을 그대로 적은 값이다.
KcalPerGram = Annotated[NutrientAmount, _at_most(10)]


class Nutrients(BaseModel):
    """성분표에 적힌 값. 모르는 성분은 비워 둔다."""
    protein: Percent | None = None
    fat: Percent | None = None
    fiber: Percent | None = None
    ash: Percent | None = None
    calcium: Percent | None = None
    phosphorus: Percent | None = None
    moisture: Percent | None = None
    energy: KcalPerGram | None = None


class RegisteredFoodCreate(BaseModel):
    id: UUID
    name: FoodName
    kind: Literal["pellet", "seed", "formula", "treat"]
    nutrients: Nutrients = Nutrients()


class RegisteredFoodResponse(BaseModel):
    id: UUID
    name: str
    kind: str
    nutrients: Nutrients
    created_at: datetime

    model_config = {"from_attributes": True}
