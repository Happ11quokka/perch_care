import uuid
from datetime import datetime

from sqlalchemy import CheckConstraint, DateTime, ForeignKey, String, func
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base


class FeatureSwitch(Base):
    """운영자가 정한 기능 상태. 행이 없으면 꺼짐이다."""

    __tablename__ = "feature_switches"
    __table_args__ = (CheckConstraint("state IN ('off', 'testers', 'on')", name="ck_feature_switches_state"),)

    key: Mapped[str] = mapped_column(String(50), primary_key=True)
    state: Mapped[str] = mapped_column(String(10), nullable=False)
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now(), nullable=False)


class FeatureTester(Base):
    """'테스트 사용자만' 상태인 기능을 볼 수 있는 사용자."""

    __tablename__ = "feature_testers"

    user_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), primary_key=True
    )
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now(), nullable=False)
