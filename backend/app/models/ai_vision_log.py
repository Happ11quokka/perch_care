import uuid
from datetime import date, datetime, timezone
from sqlalchemy import Date, DateTime, Float, Index, Integer, String, ForeignKey, text
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column
from app.models.base import Base


class AiVisionLog(Base):
    __tablename__ = "ai_vision_logs"
    __table_args__ = (Index("uq_ai_vision_logs_photo", "user_id", "image_sha256", unique=True),)

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    pet_id: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True), ForeignKey("pets.id", ondelete="SET NULL"), nullable=True)
    mode: Mapped[str] = mapped_column(String(20), nullable=False)  # full_body, part_specific, droppings, food
    part: Mapped[str | None] = mapped_column(String(20), nullable=True)  # eye, beak, feather, foot
    image_size_bytes: Mapped[int] = mapped_column(Integer, nullable=False)
    response_time_ms: Mapped[int] = mapped_column(Integer, nullable=False)
    model: Mapped[str] = mapped_column(String(50), nullable=False)
    tier: Mapped[str] = mapped_column(String(10), nullable=False, server_default="free")
    confidence_score: Mapped[float | None] = mapped_column(Float, nullable=True)
    overall_status: Mapped[str | None] = mapped_column(String(20), nullable=True)  # normal, warning, danger
    # 사진 확인(photo_checks)만 쓴다. 서버가 받은 파일의 해시가 같으면 같은 사진이다.
    # overall_status가 없으면 아직 결과를 한 번도 내지 못한 예약이다.
    image_sha256: Mapped[str | None] = mapped_column(String(64), nullable=True)
    in_flight: Mapped[int] = mapped_column(Integer, nullable=False, default=0, server_default="0")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), index=True)
    # 어느 달의 한도에서 뺐는지(그 달 1일). 사용자 시간대로 정하고 나중에 바꾸지 않는다.
    quota_month: Mapped[date] = mapped_column(Date, nullable=False, server_default=text("date_trunc('month', now() AT TIME ZONE 'UTC')::date"))
