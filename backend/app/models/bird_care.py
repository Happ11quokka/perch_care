import uuid
from datetime import date, datetime, timezone

from sqlalchemy import Date, DateTime, ForeignKey, String, UniqueConstraint
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base


class BirdCare(Base):
    """보호자가 표시한 새의 상태. 건강 상태가 무엇과 비교하고 무엇을 알릴지를 바꾼다.

    이유 중, 산란기, 정한 감량은 started_on부터 ended_on 전날까지다. ended_on이 없으면 지금도 그렇고,
    한 마리에 하나뿐이다. 진료받은 날(vet_seen, vet_visit)은 그날 하루의 표시라 시작과 끝이 같다. kind는 health_model의 값이다.
    """
    __tablename__ = "bird_care"
    __table_args__ = (UniqueConstraint("pet_id", "kind", "started_on", name="uq_bird_care_start"),)

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    pet_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("pets.id", ondelete="CASCADE"), nullable=False)
    kind: Mapped[str] = mapped_column(String(20), nullable=False)
    started_on: Mapped[date] = mapped_column(Date, nullable=False)
    ended_on: Mapped[date | None] = mapped_column(Date, nullable=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, default=lambda: datetime.now(timezone.utc))
