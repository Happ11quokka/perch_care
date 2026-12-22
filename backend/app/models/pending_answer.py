import uuid
from datetime import datetime

from sqlalchemy import DateTime, ForeignKey, Index, SmallInteger, String, text
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base


class PendingAnswer(Base):
    """앵박사가 답하는 중이거나, 답했지만 아직 본 화면이 없는 질문.

    서버가 답하다 꺼져도 이 줄이 남아 다른 서버가 이어서 답한다. 보았거나 알렸으면 지운다.
    """
    __tablename__ = "pending_answers"
    __table_args__ = (
        Index("ix_pending_answers_answering", "taken_at", postgresql_where=text("answered_at IS NULL")),
        Index("ix_pending_answers_unseen", "answered_at", postgresql_where=text("answered_at IS NOT NULL")),
    )

    question_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("ai_chat_messages.id", ondelete="CASCADE"), primary_key=True)
    language: Mapped[str] = mapped_column(String(5), nullable=False)
    # 몇 번째로 답하는 중인지. 맡은 서버만 이 번호로 끝낼 수 있다.
    attempt: Mapped[int] = mapped_column(SmallInteger, nullable=False)
    taken_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    answered_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
