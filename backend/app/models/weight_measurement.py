import uuid
from datetime import date, datetime, time, timezone
from sqlalchemy import CheckConstraint, Date, DateTime, Float, ForeignKey, Index, Integer, String, Time
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column
from app.models.base import Base

MANUAL = "manual"
SHELTER = "shelter"


class WeightMeasurement(Base):
    """잰 체중 하나. 하루에 여러 줄이 있을 수 있다.

    weight_records는 이 표에서 고른 하루 대표값이다. 이 표를 바꾸면 같은 트랜잭션에서
    weight_service.refresh_daily를 불러 대표값을 맞춘다.
    """
    __tablename__ = "weight_measurements"
    __table_args__ = (
        Index("ix_weight_measurements_pet_date", "pet_id", "recorded_date"),
        CheckConstraint("source IN ('manual', 'shelter')", name="ck_weight_measurements_source"),
    )

    # 새 앱과 쉼터가 만든 고유 ID. 같은 측정이 다시 와도 한 줄만 남는다.
    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    pet_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("pets.id", ondelete="CASCADE"), nullable=False)
    # 날짜와 시각은 잰 사람의 기기 시간대 기준이다. UTC로 바꾸지 않는다.
    recorded_date: Mapped[date] = mapped_column(Date, nullable=False)
    measured_time: Mapped[time | None] = mapped_column(Time, nullable=True)  # null = 시각 모름
    weight: Mapped[float] = mapped_column(Float, nullable=False)
    memo: Mapped[str | None] = mapped_column(String(500), nullable=True)
    source: Mapped[str] = mapped_column(String(10), nullable=False, default=MANUAL)
    # 값이 있으면 대표값과 목록에서 뺀 측정이다.
    excluded_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    # 기기에서 입력한 순간과 그때의 시간대(분). 출시된 앱이 보냈거나 옛 표에서 옮긴 측정은 둘 다 null이다.
    entered_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    utc_offset_minutes: Mapped[int | None] = mapped_column(Integer, nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, default=lambda: datetime.now(timezone.utc))
    # 새 앱에서 마지막으로 고친 순간. 고친 적이 없으면 null이다.
    edited_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)

    @property
    def updated_at(self) -> datetime:
        """지금 값을 적은 순간. 이보다 앞서 고치거나 지운 것이 늦게 오면 받지 않는다."""
        if self.edited_at is not None:
            return self.edited_at
        # 저장한 때는 도착한 때라, 오프라인 기록은 입력한 순간을 본다. 앞서가는 기기 시계는 믿지 않는다.
        return min(self.entered_at or self.created_at, self.created_at)
