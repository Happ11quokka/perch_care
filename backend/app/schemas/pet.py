from datetime import date, datetime, timedelta, timezone
from typing import Annotated, Literal
from uuid import UUID

from pydantic import BaseModel, StringConstraints, model_validator


class _BirthInput(BaseModel):
    """생일 입력. `birth_precision`은 새 앱만 보낸다.

    - day: `birth_date`
    - month: `birth_date`(그 달의 아무 날)
    - approximate: `birth_date` 없이 태어났을 수 있는 기간. 더 이른 쪽을 모르면 earliest를 뺀다
    """
    birth_date: date | None = None
    birth_precision: Literal["day", "month", "approximate"] | None = None
    birth_date_earliest: date | None = None
    birth_date_latest: date | None = None

    @model_validator(mode="after")
    def _check_birth(self):
        earliest, latest = self.birth_date_earliest, self.birth_date_latest
        if self.birth_precision == "approximate":
            if self.birth_date is not None or latest is None:
                raise ValueError("approximate birth needs birth_date_latest and no birth_date")
            if earliest is not None and earliest > latest:
                raise ValueError("birth_date_earliest must not be after birth_date_latest")
            newest = latest
        else:
            if earliest is not None or latest is not None:
                raise ValueError("birth_date_earliest and birth_date_latest need approximate precision")
            if self.birth_precision is None:
                return self
            if self.birth_date is None:
                raise ValueError("birth_precision needs birth_date")
            newest = self.birth_date
        # 서버는 UTC라 앞선 시간대의 "오늘"까지 받는다.
        if newest > datetime.now(timezone.utc).date() + timedelta(days=1):
            raise ValueError("birth must not be in the future")
        return self


# DB 칸의 크기. 앱은 50자까지 쓰게 한다(maxNameLength).
PetName = Annotated[str, StringConstraints(max_length=100)]


class PetCreate(_BirthInput):
    id: UUID | None = None  # 새 앱이 만든다. 다시 보내도 한 마리로 남는다
    name: PetName
    species: str
    breed: str | None = None
    breed_id: UUID | None = None
    adoption_date: date | None = None
    gender: str | None = None
    growth_stage: str | None = None
    profile_image_url: str | None = None


class PetUpdate(_BirthInput):
    name: PetName | None = None
    species: str | None = None
    breed: str | None = None
    breed_id: UUID | None = None
    adoption_date: date | None = None
    gender: str | None = None
    growth_stage: str | None = None
    profile_image_url: str | None = None
    is_active: bool | None = None


class PetResponse(BaseModel):
    id: UUID
    user_id: UUID
    name: str
    species: str
    breed: str | None = None
    breed_id: UUID | None = None
    breed_key: str | None = None  # 언어와 관계없는 품종 이름. 앱이 종별 그림을 고른다
    birth_date: date | None = None
    birth_precision: str | None = None
    birth_date_earliest: date | None = None
    birth_date_latest: date | None = None
    adoption_date: date | None = None
    gender: str | None = None
    growth_stage: str | None = None
    current_growth_stage: str | None = None  # 오늘 나이로 계산한 단계. 저장하지 않는다
    profile_image_url: str | None = None
    is_active: bool
    created_at: datetime
    updated_at: datetime

    model_config = {"from_attributes": True}
