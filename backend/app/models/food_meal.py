import uuid
from datetime import date, datetime, time, timezone
from sqlalchemy import Date, DateTime, Float, ForeignKey, Index, String, Time
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column
from app.models.base import Base


class FoodMeal(Base):
    """새 앱이 기록한 한 끼. 하루에 여러 줄이 있을 수 있다.

    food_records는 출시된 앱의 항목과 이 표를 합친 하루치다. 이 표를 바꾸면 같은
    트랜잭션에서 food_record_service가 하루치를 다시 쓴다.
    """
    __tablename__ = "food_meals"
    __table_args__ = (Index("ix_food_meals_pet_date", "pet_id", "recorded_date"),)

    # 앱이 만든 고유 ID. 같은 기록이 다시 와도 한 줄만 남는다.
    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True)
    pet_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("pets.id", ondelete="CASCADE"), nullable=False)
    # 날짜와 시각은 기록한 사람의 기기 시간대 기준이다. UTC로 바꾸지 않는다.
    recorded_date: Mapped[date] = mapped_column(Date, nullable=False)
    recorded_time: Mapped[time | None] = mapped_column(Time, nullable=True)  # null = 시각 모름
    # 사료 등록보다 기록이 먼저 도착할 수 있어 외래 키로 묶지 않는다.
    food_id: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True), nullable=True)
    # 기록할 때의 이름과 양. 사료를 지우거나 바꿔도 그대로다.
    food_name: Mapped[str] = mapped_column(String(200), nullable=False)
    grams: Mapped[float] = mapped_column(Float, nullable=False)
    memo: Mapped[str | None] = mapped_column(String(500), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, default=lambda: datetime.now(timezone.utc))
    # 지금 값을 앱에서 적은 순간. 이보다 앞서 고치거나 지운 것이 늦게 오면 받지 않는다.
    edited_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)

    @property
    def updated_at(self) -> datetime:
        return self.edited_at or self.created_at
