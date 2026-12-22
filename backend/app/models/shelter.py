import uuid
from datetime import date, datetime, time

from sqlalchemy import Boolean, Date, DateTime, Float, ForeignKey, Index, Integer, LargeBinary, String, Time, func, text
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base


class Shelter(Base):
    """출고된 Lopi 쉼터 하나. 여기에 없는 기기는 등록할 수 없다. 주인이 바뀌어도 줄은 남는다."""

    __tablename__ = "shelters"

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    serial: Mapped[str] = mapped_column(String(32), nullable=False, unique=True)
    # 공장에서 기기마다 다르게 넣은 키. 등록할 때 기기가 가까이 있다는 증명에만 쓴다.
    device_key: Mapped[bytes] = mapped_column(LargeBinary, nullable=False)
    is_virtual: Mapped[bool] = mapped_column(Boolean, nullable=False, server_default=text("false"))

    owner_id: Mapped[uuid.UUID | None] = mapped_column(
        UUID(as_uuid=True), ForeignKey("users.id", ondelete="SET NULL"), nullable=True, index=True
    )
    # 등록 한 번의 ID. 연결을 끊고 다시 등록하면 바뀐다. 이전 주인 때 잰 값을 가려낸다.
    claim_id: Mapped[uuid.UUID | None] = mapped_column(UUID(as_uuid=True), nullable=True)
    claimed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    # 측정을 보낼 때 쓰는 토큰의 SHA-256. 원문은 기기에만 있다. null이면 아무것도 보낼 수 없다.
    token_hash: Mapped[str | None] = mapped_column(String(64), nullable=True, unique=True)
    # 쉼터가 있는 곳의 시간대(IANA). 측정의 현지 날짜와 시각을 정한다.
    timezone: Mapped[str | None] = mapped_column(String(64), nullable=True)
    # 값이 있으면 운영자가 막은 기기다. 측정도 등록도 받지 않는다.
    blocked_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)

    last_seen_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    battery_percent: Mapped[int | None] = mapped_column(Integer, nullable=True)
    firmware: Mapped[str | None] = mapped_column(String(32), nullable=True)
    # 주인이 고른 "쉼터 알림". 누구인지 묻는 알림과 배터리 알림을 함께 켜고 끈다.
    alerts_enabled: Mapped[bool] = mapped_column(Boolean, nullable=False, server_default=text("true"))
    # 이번 방전에서 배터리 부족을 알린 시각. 충전하면 지운다.
    low_battery_notified_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    # 누구인지 마지막으로 물어본 알림의 시각.
    question_notified_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now(), nullable=False)


class ShelterBird(Base):
    """쉼터를 쓰는 새."""

    __tablename__ = "shelter_birds"

    shelter_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("shelters.id", ondelete="CASCADE"), primary_key=True
    )
    pet_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("pets.id", ondelete="CASCADE"), primary_key=True, index=True
    )


class ShelterReading(Base):
    """쉼터가 보낸 안정된 값 하나. 같은 측정이 다시 왔는지는 이 표로 안다.

    pet_id가 있으면 같은 id의 weight_measurements가 있고 화면과 대표값은 그쪽을 본다. pet_id가 null이면
    어느 새인지 정하지 못한 값이라 여기에만 있다. 새를 정하거나 옮길 때는 두 표를 함께 바꾼다.
    새가 정해진 값을 뺀 것은 weight_measurements.excluded_at에만 적고 pet_id는 그대로 둔다.
    """

    __tablename__ = "shelter_readings"
    __table_args__ = (
        Index("ix_shelter_readings_unassigned", "user_id", postgresql_where=text("pet_id IS NULL")),
    )

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True)
    shelter_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("shelters.id", ondelete="CASCADE"), nullable=False, index=True
    )
    # 잰 때의 주인. 기기 주인이 바뀌어도 그대로다.
    user_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    pet_id: Mapped[uuid.UUID | None] = mapped_column(
        UUID(as_uuid=True), ForeignKey("pets.id", ondelete="CASCADE"), nullable=True, index=True
    )
    # 보호자가 어느 새도 아니라고 한 시각. pet_id가 null인 값에만 있고, 다시 묻지 않는다.
    dismissed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    weight: Mapped[float] = mapped_column(Float, nullable=False)
    measured_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    # measured_at을 쉼터가 있는 곳의 시간대로 옮긴 것. weight_measurements의 같은 이름 칸과 뜻이 같다.
    recorded_date: Mapped[date] = mapped_column(Date, nullable=False)
    measured_time: Mapped[time] = mapped_column(Time, nullable=False)
    utc_offset_minutes: Mapped[int] = mapped_column(Integer, nullable=False)
    received_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now(), nullable=False)
