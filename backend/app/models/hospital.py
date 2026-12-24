import uuid
from datetime import date, datetime, timezone

from sqlalchemy import Boolean, CheckConstraint, Date, DateTime, Float, ForeignKey, Index, String, Text, text
from sqlalchemy.dialects.postgresql import JSONB, UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base


def _now() -> datetime:
    return datetime.now(timezone.utc)


class Hospital(Base):
    """조류 진료 병원. 자체 목록이며 지도 서비스의 검색 결과는 넣지 않는다."""

    __tablename__ = "hospitals"
    __table_args__ = (
        CheckConstraint("(latitude IS NULL) = (longitude IS NULL)", name="ck_hospitals_coordinates"),
        CheckConstraint("(phone IS NULL) = (phone_source IS NULL)", name="ck_hospitals_phone_source"),
        CheckConstraint("verification_status = 'pending' OR verified_on IS NOT NULL", name="ck_hospitals_verified"),
        # 야간 조류 진료는 전화로 확인한 날짜가 있어야 '가능'이 된다.
        CheckConstraint(
            "night_bird_care <> 'yes' OR (night_bird_care_verified_on IS NOT NULL AND verification_status = 'confirmed')",
            name="ck_hospitals_night_bird_care",
        ),
        # 당일 방문과 전화 상담도 전화로 확인해야 적을 수 있다.
        CheckConstraint(
            "(visit_policy = 'unknown' AND phone_consult = 'unknown') OR verification_status = 'confirmed'",
            name="ck_hospitals_visit",
        ),
    )

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    source_id: Mapped[str | None] = mapped_column(String(50), unique=True)  # 초안의 id. 운영자가 추가한 병원은 없다
    name: Mapped[str] = mapped_column(String(200), nullable=False)
    region: Mapped[str | None] = mapped_column(String(20))
    address: Mapped[str | None] = mapped_column(String(300))
    latitude: Mapped[float | None] = mapped_column(Float)
    longitude: Mapped[float | None] = mapped_column(Float)
    coordinate_source: Mapped[str | None] = mapped_column(String(50))
    phone: Mapped[str | None] = mapped_column(String(30))
    # official_channel | operator | 공공 자료 이름. 앞의 둘만 확인된 번호다
    phone_source: Mapped[str | None] = mapped_column(String(30))
    phone_as_of: Mapped[date | None] = mapped_column(Date)  # 확인한 날, 공공 자료면 그 자료의 기준일

    # 시간을 모르면 null. 형태는 schemas/hospital.py의 WeekHours
    hours: Mapped[dict | None] = mapped_column(JSONB(none_as_null=True))
    bird_hours: Mapped[dict | None] = mapped_column(JSONB(none_as_null=True))  # 조류 진료 시간이 병원과 다를 때만
    hours_text: Mapped[str | None] = mapped_column(Text)

    open_24h: Mapped[bool | None] = mapped_column(Boolean)  # 병원 운영. 야간 조류 진료와 관계없다
    listed_after_hours: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)  # 원본 목록의 야간 표시. 참고용
    night_bird_care: Mapped[str] = mapped_column(String(10), nullable=False, default="unknown")  # unknown | yes | no
    night_bird_care_verified_on: Mapped[date | None] = mapped_column(Date)
    night_bird_care_note: Mapped[str | None] = mapped_column(Text)
    # unknown | walk_in(예약 없이) | same_day_call(당일 전화 후) | reservation(예약해야). 확인일은 verified_on을 함께 쓴다
    visit_policy: Mapped[str] = mapped_column(String(20), nullable=False, default="unknown", server_default="unknown")
    phone_consult: Mapped[str] = mapped_column(String(10), nullable=False, default="unknown", server_default="unknown")  # unknown | yes | no

    verification_status: Mapped[str] = mapped_column(String(10), nullable=False, default="pending")  # pending | confirmed
    verified_on: Mapped[date | None] = mapped_column(Date)
    evidence_level: Mapped[str | None] = mapped_column(String(20))  # official_page | source_visit | listed
    evidence: Mapped[str | None] = mapped_column(Text)
    source: Mapped[str] = mapped_column(String(30), nullable=False)  # aengga | own_research | operator
    source_url: Mapped[str | None] = mapped_column(String(500))
    source_checked_on: Mapped[date | None] = mapped_column(Date)
    note: Mapped[str | None] = mapped_column(Text)  # 운영자 메모. 앱에 보내지 않는다

    is_active: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    operator_fields: Mapped[list] = mapped_column(JSONB, nullable=False, default=list)  # 재등록이 덮어쓰지 않을 항목
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, default=_now)
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, default=_now, onupdate=_now)


class HospitalChange(Base):
    """병원 정보 변경 내역. 운영자 키를 함께 쓰므로 사람은 구분하지 못한다."""

    __tablename__ = "hospital_changes"
    __table_args__ = (Index("ix_hospital_changes_hospital_changed", "hospital_id", "changed_at"),)

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    hospital_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("hospitals.id", ondelete="CASCADE"), nullable=False
    )
    action: Mapped[str] = mapped_column(String(10), nullable=False)  # created | updated
    actor: Mapped[str] = mapped_column(String(10), nullable=False)  # import | operator
    changes: Mapped[dict] = mapped_column(JSONB, nullable=False)  # {항목: {"before": ..., "after": ...}}
    changed_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, default=_now)


class HospitalReport(Base):
    """보호자가 알려 준 틀린 정보. 병원 정보는 운영자가 확인한 뒤에만 바뀐다."""

    __tablename__ = "hospital_reports"
    __table_args__ = (
        # 같은 사람이 같은 것을 다시 보내면 처리 전인 신고를 고친다.
        Index("uq_hospital_reports_open", "user_id", "hospital_id", "kind", unique=True,
              postgresql_where=text("resolved_at IS NULL")),
        Index("ix_hospital_reports_user_reported", "user_id", "reported_at"),
    )

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    hospital_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("hospitals.id", ondelete="CASCADE"), nullable=False
    )
    user_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    kind: Mapped[str] = mapped_column(String(20), nullable=False)  # schemas/hospital.py의 ReportKind
    detail: Mapped[str | None] = mapped_column(Text)
    reported_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, default=_now)
    resolved_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))


class HolidayOverride(Base):
    """계산으로 알 수 없는 공휴일(임시공휴일)과, 계산이 틀렸을 때의 예외."""

    __tablename__ = "holiday_overrides"

    day: Mapped[date] = mapped_column(Date, primary_key=True)
    name: Mapped[str] = mapped_column(String(100), nullable=False)
    is_holiday: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
