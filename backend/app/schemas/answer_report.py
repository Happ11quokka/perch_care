from datetime import datetime
from enum import StrEnum
from typing import Annotated
from uuid import UUID

from pydantic import BaseModel, StringConstraints, model_validator


class AnswerReportKind(StrEnum):
    HARMFUL = "harmful"      # 따라 하면 새나 사람에게 위험하다
    OFFENSIVE = "offensive"  # 불쾌하거나 부적절하다
    WRONG = "wrong"          # 사실과 다르다
    OTHER = "other"


class AnswerReportCreate(BaseModel):
    """answer_id(앵박사의 답)와 photo_check_id(사진 확인 결과) 가운데 하나만 보낸다."""
    answer_id: UUID | None = None
    photo_check_id: UUID | None = None
    kind: AnswerReportKind
    detail: Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=500)] | None = None

    @model_validator(mode="after")
    def check(self):
        if (self.answer_id is None) == (self.photo_check_id is None):
            raise ValueError("신고할 글을 하나만 골라 주세요")
        if self.kind == AnswerReportKind.OTHER and not self.detail:
            raise ValueError("무엇이 문제인지 적어 주세요")
        return self


class AdminAnswerReportResponse(BaseModel):
    """누가 보냈는지는 운영자에게도 보이지 않는다."""
    id: UUID
    kind: AnswerReportKind
    detail: str | None
    reported_at: datetime
    source: str           # answer | photo
    question: str | None  # 그 답을 받은 질문. 사진 확인과 출시된 앱의 답에는 없다
    text: str             # 신고한 글
