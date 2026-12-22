from datetime import date
from typing import Literal, Self
from uuid import UUID

from pydantic import BaseModel, Field, model_validator

ExportItem = Literal["weight", "food", "memo", "photo"]  # memo는 기운과 메모 두 열이다


class RecordExportRequest(BaseModel):
    pet_ids: list[UUID] = Field(min_length=1, max_length=100)
    start: date | None = None  # 둘 다 없으면 전체 기간
    end: date | None = None
    items: list[ExportItem] = Field(min_length=1)
    format: Literal["xlsx", "csv"]

    @model_validator(mode="after")
    def _in_order(self) -> Self:
        if self.start and self.end and self.end < self.start:
            raise ValueError("end must be on or after start")
        return self
