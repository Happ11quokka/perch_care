import uuid
from datetime import date, datetime, timezone
from sqlalchemy import CheckConstraint, Date, DateTime, ForeignKey, String
from sqlalchemy.dialects.postgresql import JSONB, UUID
from sqlalchemy.orm import Mapped, mapped_column
from app.models.base import Base


class FoodLabelReading(Base):
    """성분표를 한 번 읽은 것. 하루 횟수를 세는 데만 쓰고 지난 날의 것은 지운다. 사진은 담지 않는다."""
    __tablename__ = "food_label_readings"
    __table_args__ = (
        CheckConstraint("state IN ('reading', 'read', 'failed')", name="ck_food_label_readings_state"),
    )

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    day: Mapped[date] = mapped_column(Date, nullable=False)  # 사용자 시간대의 날짜
    state: Mapped[str] = mapped_column(String(10), nullable=False)
    # 답을 못 받은 앱이 같은 파일을 다시 보내면 저장한 값을 준다.
    photo_sha256: Mapped[str] = mapped_column(String(64), nullable=False)
    nutrients: Mapped[dict | None] = mapped_column(JSONB, nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, default=lambda: datetime.now(timezone.utc))
