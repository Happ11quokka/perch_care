import uuid
from datetime import date, datetime, timezone
from sqlalchemy import Date, DateTime, Integer, String, ForeignKey, text
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column
from app.models.base import Base


class AiEncyclopediaLog(Base):
    __tablename__ = "ai_encyclopedia_logs"

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    pet_id: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True), ForeignKey("pets.id", ondelete="SET NULL"), nullable=True)
    query_length: Mapped[int] = mapped_column(Integer, nullable=False)
    response_length: Mapped[int] = mapped_column(Integer, nullable=False)
    response_time_ms: Mapped[int] = mapped_column(Integer, nullable=False)
    model: Mapped[str] = mapped_column(String(50), nullable=False)
    tokens_used: Mapped[int | None] = mapped_column(Integer, nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), index=True)
    # 어느 달의 한도에서 뺐는지(그 달 1일). 사용자 시간대로 정하고 나중에 바꾸지 않는다.
    quota_month: Mapped[date] = mapped_column(Date, nullable=False, server_default=text("date_trunc('month', now() AT TIME ZONE 'UTC')::date"))
    # 앵박사 대화의 질문(ai_chat_messages.id). 대화를 지워도 쓴 횟수는 남아야 해서 외래 키가 아니다.
    question_id: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True), nullable=True, unique=True)
