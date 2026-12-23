import uuid
from datetime import date, datetime, timezone

from sqlalchemy import Date, DateTime, Float, ForeignKey, String
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base


class BirdCare(Base):
    """보호자가 표시한 새의 상태. 건강 상태가 무엇과 비교하고 무엇을 알릴지를 바꾼다.

    한 줄이 보호자가 한 번 누른 것이다: started_on부터 kind다. kind는 health_model의 값이나 "none"(끝났다)이다.
    어느 상태가 언제 끝났는지는 저장하지 않고 누른 차례대로 따라가 정한다(bird_care_service.follow). 그래서 줄
    하나를 지우면 그것을 누르지 않은 때와 똑같아진다. 진료받은 날(vet_seen, vet_visit)은 그날 하루의 표시이고 하루에
    하나다. weight는 vet_seen을 표시한 순간의 마지막 체중(g)이다.
    """
    __tablename__ = "bird_care"

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    pet_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("pets.id", ondelete="CASCADE"), nullable=False, index=True)
    kind: Mapped[str] = mapped_column(String(20), nullable=False)
    started_on: Mapped[date] = mapped_column(Date, nullable=False)
    weight: Mapped[float | None] = mapped_column(Float, nullable=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, default=lambda: datetime.now(timezone.utc))
