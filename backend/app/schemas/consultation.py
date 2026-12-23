from datetime import date, datetime
from typing import Annotated, Literal
from uuid import UUID

from pydantic import AwareDatetime, BaseModel, Field, StringConstraints, field_validator

from app.schemas.visit_summary import VisitPhotoCheck

Date = date  # 항목 이름이 date인 곳에서 쓴다


class QuestionCreate(BaseModel):
    """질문 하나. 두 id는 앱이 만든다. 답을 못 받아 다시 보내도 질문과 대화가 하나로 남는다."""
    id: UUID
    # 없는 대화면 새로 만든다.
    conversation_id: UUID
    # 새 대화에 연결할 새. 이미 있는 대화의 새는 바뀌지 않는다.
    bird_ids: list[UUID] = Field(default_factory=list, max_length=2)
    # 붙인 사진 확인 결과(대화에 연결한 새의 것)와, 어느 날의 기록을 묻는지. 다시 보낼 때는 처음 것을 쓴다.
    photo_check_id: UUID | None = None
    about_date: Date | None = None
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
    percent: float | None = None  # 첫 기록에서 몇 % 달라졌는지. 예전에 저장한 답에는 없다


class RecordedMeals(BaseModel):
    date: date
    grams: float


class RecordedNote(BaseModel):
    date: date
    energy: str | None  # great, good, normal, bad, sick
    memo: str | None


class AskedDay(BaseModel):
    """보호자가 "이날"을 물었을 때 그 하루의 기록. 30일보다 오래된 날일 수 있다."""
    date: date
    weight: float | None  # 하루 대표값
    measured: list[float]
    grams_eaten: float | None
    energy: str | None
    memo: str | None
    photo_checks: list[VisitPhotoCheck]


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
    asked_day: AskedDay | None = None
    compared_with_usual: str             # health_state의 message
    accuracy: float | None               # health_state의 accuracy. AI에는 보내지 않는다


# ── 답 ────────────────────────────────────────────────────────────────

class BirdFindings(BaseModel):
    bird_id: UUID
    name: str
    lines: list[str]


class AnswerBasis(BaseModel):
    """답의 근거. 보호자가 말한 것과 기록에서 확인한 것을 섞지 않는다. AI가 형식을 지키지 않아도 있다."""
    owner_said: list[str]
    from_records: list[BirdFindings]


class Judgment(BaseModel):
    """판단 카드. 단계와 글은 judgment_signs에서 나온다."""
    level: str  # book, today, now. 앱은 모르는 값을 가장 급한 것으로 본다
    step: int
    steps: int
    title: str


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


class AttachedPhoto(BaseModel):
    """질문에 붙인 사진 확인 결과. 물었을 때의 내용이라 나중에 부위를 바꿔도 그대로다."""
    check_id: UUID
    deleted: bool = False  # 결과나 새를 지웠다. 아래는 비어 있다
    bird_id: UUID | None = None
    bird_name: str | None = None
    date: Date | None = None
    target: str | None = None
    signs: list[str] = []
    lines: list[str] = []  # photo_signs의 관찰 문장
    image_url: str | None = None  # 보관 기간이 지나면 null


class ConversationMessage(BaseModel):
    id: UUID
    role: Literal["user", "assistant"]
    content: str  # 답도 글로 다 들어 있다
    created_at: datetime
    # 질문에만 있다. unanswered: 답을 받지 못했다. 같은 id로 다시 보내면 답을 받는다
    state: Literal["answered", "answering", "unanswered"] | None = None
    photo: AttachedPhoto | None = None
    about_date: Date | None = None
    # 답에만 있다. 출시된 앱에서 받은 답이거나 AI가 형식을 지키지 않았으면 answer가 null이다
    answer: ConsultationAnswer | None = None
    records: list[BirdRecords] | None = None
    basis: AnswerBasis | None = None
    suggest_photo: bool = False  # 사진으로 보면 도움이 되는 질문이다
    judgment: Judgment | None = None  # 판단 카드 스위치가 켜져 있을 때만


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
    """answered가 아니면 질문을 저장하지 않고 횟수도 쓰지 않는다.
    photo_unavailable: 붙인 사진 결과가 지워졌거나 관찰한 내용이 없다. 사진 없이 다시 물을 수 있다."""
    outcome: Literal["answered", "limit_reached", "photo_unavailable"]
    conversation: ConversationSummary | None = None
    question: ConversationMessage | None = None
    answer: ConversationMessage | None = None
    monthly_limit: int | None = None
    resets_at: datetime | None = None
    # limit_reached인데 지금 병원에 가야 하는 증상을 말했을 때 한도 안내 위에 보이는 정해 둔 글. AI가 쓰지 않았고 저장하지 않는다
    guidance: ConsultationAnswer | None = None
