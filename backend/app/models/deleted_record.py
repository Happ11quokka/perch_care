import uuid
from datetime import date, datetime, timezone
from sqlalchemy import Date, DateTime, ForeignKey, Index
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column
from app.models.base import Base


class DeletedRecord(Base):
    """지운 체중 측정이나 끼니의 ID. 내용은 남기지 않는다.

    오프라인에서 늦게 도착한 저장이나 수정이 지운 기록을 되살리지 않게 한다.
    """
    __tablename__ = "deleted_records"
    __table_args__ = (Index("ix_deleted_records_pet_date", "pet_id", "recorded_date"),)

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True)
    pet_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("pets.id", ondelete="CASCADE"), primary_key=True)
    recorded_date: Mapped[date | None] = mapped_column(Date, nullable=True)
    # 끼니만: 이름, 양, 시각으로 만든 값. 출시된 앱은 항목의 ID를 버리므로 이것으로 알아본다.
    entry_key: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True), nullable=True)
    deleted_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, default=lambda: datetime.now(timezone.utc))
