import uuid
from datetime import datetime, timezone
from sqlalchemy import CheckConstraint, DateTime, ForeignKey, String
from sqlalchemy.dialects.postgresql import JSONB, UUID
from sqlalchemy.orm import Mapped, mapped_column
from app.models.base import Base


class RegisteredFood(Base):
    """보호자가 등록한 사료. 새가 아니라 사용자의 것이다."""
    __tablename__ = "registered_foods"
    __table_args__ = (
        CheckConstraint("kind IN ('pellet', 'seed', 'formula', 'treat')", name="ck_registered_foods_kind"),
    )

    # 앱이 만든 고유 ID. 오프라인에서 등록하고 다시 보내도 한 줄만 남는다.
    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True)
    user_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    name: Mapped[str] = mapped_column(String(200), nullable=False)
    kind: Mapped[str] = mapped_column(String(10), nullable=False)
    # {"protein": {"value": 18, "bound": "min"}, ...}. 형태는 schemas/registered_food.Nutrients.
    nutrients: Mapped[dict] = mapped_column(JSONB, nullable=False, default=dict)
    deleted_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, default=lambda: datetime.now(timezone.utc))
