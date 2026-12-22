from datetime import date, datetime
from typing import Annotated, Literal
from uuid import UUID

from pydantic import BaseModel, Field, StringConstraints, model_validator

from app.schemas.visit_summary import VisitPhotoCheck


class QuestionCreate(BaseModel):
    """질문 하나. 새 대화면 bird_ids, 이어서 묻는 것이면 conversation_id를 보낸다."""
    id: UUID  # 앱이 만든다. 같은 id를 다시 보내면 질문을 새로 만들지 않는다
    text: Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=2000, pattern=r"^[^\x00]*$")]
    conversation_id: UUID | None = None
    bird_ids: list[UUID] = Field(default_factory=list, max_length=2)

    @model_validator(mode="after")
    def _one_way_to_say_which_birds(self):
        if self.conversation_id and self.bird_ids:
            raise ValueError("bird_ids cannot be changed in an existing conversation")
        if len(set(self.bird_ids)) != len(self.bird_ids):
            raise ValueError("bird_ids must be different birds")
        return self


# ── 답에 쓴 기록 ──────────────────────────────────────────────────────

class RecordedWeight(BaseModel):
    date: date
    weight: float


class WeightChange(BaseModel):
    start_date: date
    end_date: date
    grams: float


class RecordedMeals(BaseModel):
    date: date
    grams: float


class RecordedNote(BaseModel):
    date: date
    energy: str | None  # great, good, normal, bad, sick
    memo: str | None


class BirdRecords(BaseModel):
    """AI에 보낸 한 마리의 기록. 답과 함께 저장하고, 화면은 이것으로 "붙인 기록"을 그린다."""
    bird_id: UUID
    name: str
    facts: list[str]  # 종, 나이, 성별
    start: date
    end: date
    weights: list[RecordedWeight]        # 하루 대표값, 오래된 순
    weight_change: WeightChange | None   # 이 기간의 첫 기록과 마지막 기록의 차이
    weight_change_7d: WeightChange | None
    meals: list[RecordedMeals]           # 먹은 양을 아는 날, 오래된 순
    notes: list[RecordedNote]            # 최근 순
    photo_checks: list[VisitPhotoCheck]  # 최근 순
    compared_with_usual: str             # health_state의 message
    accuracy: float | None               # health_state의 accuracy. AI에는 보내지 않는다


# ── 답 ────────────────────────────────────────────────────────────────

class BirdFindings(BaseModel):
    bird_id: UUID
    name: str
    lines: list[str]


class ConsultationAnswer(BaseModel):
    headline: str
    from_records: list[BirdFindings]  # 새마다 따로. 말할 것이 없는 새는 없다
    care: list[str]
    see_vet: list[str]


# ── 대화 ──────────────────────────────────────────────────────────────

class ConversationBird(BaseModel):
    id: UUID | None  # 지운 새는 null
    name: str


class ConversationSummary(BaseModel):
    id: UUID
    title: str
    birds: list[ConversationBird]
    started_at: datetime
    last_message_at: datetime
    message_count: int


class ConversationMessage(BaseModel):
    id: UUID
    role: Literal["user", "assistant"]
    content: str  # 답도 글로 다 들어 있다
    created_at: datetime
    # 질문에만 있다. unanswered: 답을 받지 못했다. 같은 id로 다시 보내면 답을 받는다
    state: Literal["answered", "answering", "unanswered"] | None = None
    # 답에만 있다. 출시된 앱에서 받은 답이거나 AI가 형식을 지키지 않았으면 answer가 null이다
    answer: ConsultationAnswer | None = None
    records: list[BirdRecords] | None = None


class Conversation(ConversationSummary):
    messages: list[ConversationMessage]


class AskResponse(BaseModel):
    """limit_reached면 질문을 저장하지 않는다."""
    outcome: Literal["answered", "limit_reached"]
    conversation: ConversationSummary | None = None
    question: ConversationMessage | None = None
    answer: ConversationMessage | None = None
    monthly_limit: int | None = None
    resets_at: datetime | None = None
