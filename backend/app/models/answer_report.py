import uuid
from datetime import datetime, timezone

from sqlalchemy import CheckConstraint, DateTime, ForeignKey, Index, String, Text, text
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base


class AnswerReport(Base):
    """AI가 만든 글(앵박사의 답, 사진 확인 결과)에 대한 신고. Google Play가 앱 안의 신고를 요구한다.

    글을 베껴 두지 않는다. 사용자가 대화, 새, 계정을 지우면 신고도 함께 없어진다.
    """

    __tablename__ = "ai_answer_reports"
    __table_args__ = (
        CheckConstraint("(message_id IS NULL) <> (health_check_id IS NULL)", name="ck_ai_answer_reports_one_target"),
        # 처리하기 전에 같은 글을 다시 신고하면 앞의 신고를 고친다. 두 대상 모두 주인이 한 명이다.
        Index("uq_ai_answer_reports_open_message", "message_id", unique=True,
              postgresql_where=text("resolved_at IS NULL")),
        Index("uq_ai_answer_reports_open_check", "health_check_id", unique=True,
              postgresql_where=text("resolved_at IS NULL")),
        Index("ix_ai_answer_reports_user_reported", "user_id", "reported_at"),
    )

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    message_id: Mapped[uuid.UUID | None] = mapped_column(
        UUID(as_uuid=True), ForeignKey("ai_chat_messages.id", ondelete="CASCADE")
    )
    health_check_id: Mapped[uuid.UUID | None] = mapped_column(
        UUID(as_uuid=True), ForeignKey("ai_health_checks.id", ondelete="CASCADE")
    )
    kind: Mapped[str] = mapped_column(String(20), nullable=False)  # schemas/answer_report.py의 AnswerReportKind
    detail: Mapped[str | None] = mapped_column(Text)
    reported_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, default=lambda: datetime.now(timezone.utc)
    )
    resolved_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
