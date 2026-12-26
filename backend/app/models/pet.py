import uuid
from datetime import date, datetime, timezone
from sqlalchemy import String, Date, DateTime, Boolean, ForeignKey
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship
from app.models.base import Base
from app.services import growth_stage as growth_stage_rules


class Pet(Base):
    __tablename__ = "pets"

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    name: Mapped[str] = mapped_column(String(100), nullable=False)
    species: Mapped[str] = mapped_column(String(50), nullable=False)
    breed: Mapped[str | None] = mapped_column(String(100), nullable=True)
    birth_date: Mapped[date | None] = mapped_column(Date, nullable=True)
    # 생일을 어디까지 아는지: day, month(birth_date는 그 달 1일), approximate(birth_date는 null이고
    # 태어났을 수 있는 기간만 안다). null은 이 구분이 생기기 전에 저장한 생일이다.
    birth_precision: Mapped[str | None] = mapped_column(String(12), nullable=True)
    birth_date_earliest: Mapped[date | None] = mapped_column(Date, nullable=True)
    birth_date_latest: Mapped[date | None] = mapped_column(Date, nullable=True)
    adoption_date: Mapped[date | None] = mapped_column(Date, nullable=True)
    gender: Mapped[str | None] = mapped_column(String(20), nullable=True)
    profile_image_url: Mapped[str | None] = mapped_column(String(500), nullable=True)
    # 출시된 앱에서 보호자가 고른 값. 지금 단계는 services/growth_stage.py가 나이로 계산한다.
    growth_stage: Mapped[str | None] = mapped_column(String(30), nullable=True)
    breed_id: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True), ForeignKey("breed_standards.id", ondelete="SET NULL"), nullable=True, index=True)
    is_active: Mapped[bool] = mapped_column(Boolean, default=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), onupdate=lambda: datetime.now(timezone.utc))

    user = relationship("User", back_populates="pets")
    breed_standard = relationship("BreedStandard", foreign_keys=[breed_id])
    weight_records = relationship("WeightRecord", back_populates="pet", cascade="all, delete-orphan")
    daily_records = relationship("DailyRecord", back_populates="pet", cascade="all, delete-orphan")
    health_checks = relationship("AiHealthCheck", back_populates="pet", cascade="all, delete-orphan")
    food_records = relationship("FoodRecord", back_populates="pet", cascade="all, delete-orphan")
    water_records = relationship("WaterRecord", back_populates="pet", cascade="all, delete-orphan")
    schedules = relationship("Schedule", back_populates="pet", cascade="all, delete-orphan")

    @property
    def current_growth_stage(self) -> str | None:
        """오늘 나이로 계산한 성장 단계. `breed_standard`를 미리 불러와야 한다."""
        return growth_stage_rules.current_stage(self, date.today())

    @property
    def breed_key(self) -> str | None:
        """품종 표의 영어 이름. `breed_standard`를 미리 불러와야 한다."""
        return self.breed_standard.breed_name_en if self.breed_standard else None
