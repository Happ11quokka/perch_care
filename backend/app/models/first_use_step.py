import uuid
from datetime import datetime, timezone

from sqlalchemy import DateTime, ForeignKey, String
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base


class FirstUseStep(Base):
    """첫 사용 흐름에서 마친 단계. 'start'가 없는 사용자는 이 흐름을 거치지 않는다.

    다른 표로 알 수 있는 단계(약관, 새, 첫 체중)는 여기에 남기지 않는다.
    """
    __tablename__ = "first_use_steps"

    user_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), primary_key=True
    )
    step: Mapped[str] = mapped_column(String(20), primary_key=True)
    done_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), nullable=False
    )
