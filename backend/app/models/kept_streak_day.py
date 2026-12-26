import uuid
from datetime import date, datetime

from sqlalchemy import Date, DateTime, ForeignKey, Integer
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base


class KeptStreakDay(Base):
    """지운 새를 제때 기록한 날. 새를 지워도 연속 기록이 줄지 않게 한다.

    체중도 어느 새였는지도 남기지 않는다. 하루에 첫 기록과 마지막 기록, 많아야 두 줄이다.
    """
    __tablename__ = "kept_streak_days"

    user_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), primary_key=True)
    recorded_date: Mapped[date] = mapped_column(Date, primary_key=True)
    entered_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), primary_key=True)
    utc_offset_minutes: Mapped[int] = mapped_column(Integer, nullable=False)
