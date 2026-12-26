import uuid
from datetime import datetime, time

from sqlalchemy import Boolean, DateTime, ForeignKey, Time, false, true
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base

DEFAULT_REMINDER_TIME = time(20, 0)  # 앱의 reminder_prompt_view_model, reminder_time_sheet와 같다


class NotificationSettings(Base):
    """사용자가 고른 알림 설정. 한 번도 바꾸지 않은 사용자는 행이 없고 기본값을 쓴다."""

    __tablename__ = "notification_settings"

    user_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), primary_key=True
    )
    record_reminder: Mapped[bool] = mapped_column(Boolean, server_default=true(), nullable=False)
    reminder_time: Mapped[time] = mapped_column(Time, server_default="20:00", nullable=False)
    # 이 시각 이전의 알림 시간은 이미 지난 것으로 본다(8시 10분에 "8시"를 고르면 내일부터).
    reminder_changed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    friend_news: Mapped[bool] = mapped_column(Boolean, server_default=true(), nullable=False)
    together_streak: Mapped[bool] = mapped_column(Boolean, server_default=true(), nullable=False)
    answer_arrived: Mapped[bool] = mapped_column(Boolean, server_default=true(), nullable=False)
    weekly_summary: Mapped[bool] = mapped_column(Boolean, server_default=true(), nullable=False)
    marketing: Mapped[bool] = mapped_column(Boolean, server_default=false(), nullable=False)
    marketing_changed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
