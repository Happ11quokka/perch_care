from datetime import date, datetime
from typing import Annotated, Literal
from uuid import UUID

from pydantic import AwareDatetime, BaseModel, Field, StringConstraints, field_validator

from app.schemas.visit_summary import VisitPhotoCheck


class QuestionCreate(BaseModel):
    """질문 하나. 두 id는 앱이 만든다. 답을 못 받아 다시 보내도 질문과 대화가 하나로 남는다."""
    id: UUID
    # 없는 대화면 새로 만든다.
    conversation_id: UUID
    # 새 대화에 연결할 새. 이미 있는 대화의 새는 바뀌지 않는다.
    bird_ids: list[UUID] = Field(default_factory=list, max_length=2)
    text: Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=2000, pattern=r"^[^\x00]*$")]

    @field_validator("bird_ids")
    @classmethod
    def _different_birds(cls, birds: list[UUID]) -> list[UUID]:
        if len(set(birds)) != len(birds):
            raise ValueError("bird_ids must be different birds")
        return birds


class AnswerSeen(BaseModel):
    """이 답이 켜져 있는 화면에 보였다. 보내지 않으면 도착 알림이 간다."""
    answer_id: UUID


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
    can_continue: bool  # false: 출시된 앱에서 나눈 대화라 읽기만 한다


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
    has_earlier: bool  # 더 앞의 메시지가 있다. before에 첫 메시지의 id를 주면 온다


# ── 휴대폰에만 있는 대화 ──────────────────────────────────────────────

class PhoneMessage(BaseModel):
    role: Literal["user", "assistant"]
    text: Annotated[str, StringConstraints(min_length=1, max_length=20000, pattern=r"^[^\x00]*$")]
    sent_at: AwareDatetime


class PhoneConversation(BaseModel):
    """출시된 앱이 휴대폰에 남긴 한 새의 대화. 서버에 이미 있는 것도 섞여 있다."""
    bird_id: UUID
    messages: list[PhoneMessage] = Field(min_length=1, max_length=200)  # 오래된 순


class AskResponse(BaseModel):
    """limit_reached면 질문을 저장하지 않는다."""
    outcome: Literal["answered", "limit_reached"]
    conversation: ConversationSummary | None = None
    question: ConversationMessage | None = None
    answer: ConversationMessage | None = None
    monthly_limit: int | None = None
    resets_at: datetime | None = None
