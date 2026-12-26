import uuid
from datetime import datetime

from sqlalchemy import DateTime, ForeignKey, Index, String, UniqueConstraint, func, text
from sqlalchemy.dialects.postgresql import JSONB, UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base


class PushOutbox(Base):
    """보낼 푸시. 원래 동작과 같은 트랜잭션으로 저장되고, 발송 작업이 따로 꺼내 보낸다."""

    __tablename__ = "push_outbox"
    __table_args__ = (
        UniqueConstraint("user_id", "once_key", name="uq_push_outbox_once"),
        Index("ix_push_outbox_waiting", "created_at", postgresql_where=text("taken_at IS NULL")),
    )

    id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), primary_key=True, default=uuid.uuid4, server_default=text("gen_random_uuid()")
    )
    user_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    # 같은 사용자에게 같은 키로는 한 번만 저장된다. null은 제한 없음.
    once_key: Mapped[str | None] = mapped_column(String(150), nullable=True)
    # {"ko": {"title", "body"}, "en": ..., "zh": ...}. 기기마다 언어가 다를 수 있어 보낼 때 고른다.
    texts: Mapped[dict] = mapped_column(JSONB, nullable=False)
    data: Mapped[dict] = mapped_column(JSONB, nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now(), nullable=False)
    # 발송 작업이 꺼낸 시각. 꺼낸 것은 실패해도 다시 보내지 않는다(두 번 보내는 것보다 낫다).
    taken_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
