import uuid
from datetime import date, datetime, timezone
from sqlalchemy import CheckConstraint, Date, DateTime, String, Text, ForeignKey
from sqlalchemy.dialects.postgresql import UUID, JSONB
from sqlalchemy.orm import Mapped, mapped_column, relationship
from app.models.base import Base


class AiChatMessage(Base):
    __tablename__ = "ai_chat_messages"
    __table_args__ = (
        CheckConstraint("role IN ('user', 'assistant')", name="ck_chat_message_role"),
    )

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    session_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("ai_chat_sessions.id", ondelete="CASCADE"), nullable=False, index=True)
    role: Mapped[str] = mapped_column(String(20), nullable=False)
    content: Mapped[str] = mapped_column(Text, nullable=False)
    metadata_: Mapped[dict | None] = mapped_column("metadata", JSONB, nullable=True)
    # 답이면 어느 질문의 답인지. 질문 하나에 답은 하나다. 출시된 앱이 저장한 글에는 없다.
    reply_to_id: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True), ForeignKey("ai_chat_messages.id", ondelete="CASCADE"), nullable=True, unique=True)
    # 질문에 붙인 사진 확인 결과. 외래 키가 아니다: 결과를 지워도 붙였던 것은 안다. 그때 읽은 내용은 metadata에 있다.
    photo_check_id: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True), nullable=True, index=True)
    # "이날"에 대해 물은 질문이면 그 날짜.
    about_date: Mapped[date | None] = mapped_column(Date, nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))

    session = relationship("AiChatSession", back_populates="messages")

    @property
    def released_app_metadata(self) -> dict | None:
        """출시된 앱이 스스로 저장한 것만. 서버가 쓴 것에는 판단 카드의 근거가 있어 보내지 않는다."""
        return None if self.reply_to_id or self.photo_check_id else self.metadata_
