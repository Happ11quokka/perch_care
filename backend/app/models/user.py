import uuid
from datetime import datetime, timezone
from sqlalchemy import Boolean, Integer, String, DateTime, true
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column, relationship
from app.models.base import Base


class User(Base):
    __tablename__ = "users"

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    email: Mapped[str] = mapped_column(String(255), unique=True, nullable=False, index=True)
    hashed_password: Mapped[str | None] = mapped_column(String(255), nullable=True)
    nickname: Mapped[str | None] = mapped_column(String(100), nullable=True)
    avatar_url: Mapped[str | None] = mapped_column(String(500), nullable=True)
    # 앱이 알려 준 시간대(예: "Asia/Seoul")와 언어(ko, en, zh). 옛 앱만 쓴 사용자는 null이다.
    timezone: Mapped[str | None] = mapped_column(String(64), nullable=True)
    language: Mapped[str | None] = mapped_column(String(5), nullable=True)
    # 이메일 주인이 확인된 시각: 메일로 받은 코드로 가입했거나 비밀번호를 다시 만들었을 때, 또는
    # 이메일을 확인해 주는 소셜 로그인으로 가입했을 때. NULL은 확인한 적이 없거나 알 수 없다는 뜻이다.
    email_verified_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    # 토큰의 ver와 다르면 그 토큰은 끝난 것이다. 로그아웃시킬 때 1씩 올린다(auth_service.sign_out).
    token_version: Mapped[int] = mapped_column(Integer, nullable=False, default=0, server_default="0")
    # 마지막으로 로그아웃시킬 때 남겨 둔 기기(토큰의 sid). 이 기기의 토큰은 ver가 옛것이어도 쓸 수 있다.
    kept_session_id: Mapped[str | None] = mapped_column(String(32), nullable=True)
    # 친구에게 보일지: 대략적인 상태(안정, 변화 있음)와 오늘 기록했는지. 서버의 `friend_service`가 지킨다.
    shares_state: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True, server_default=true())
    shares_recorded_today: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True, server_default=true())
    # 설정에서 이용 통계를 끄면 false. 모아도 되는지는 usage_stats_service가 동의와 함께 정한다.
    usage_stats_enabled: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True, server_default="true")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc))
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), onupdate=lambda: datetime.now(timezone.utc))

    pets = relationship("Pet", back_populates="user", cascade="all, delete-orphan")
    notifications = relationship(
        "Notification", back_populates="user", foreign_keys="Notification.user_id", cascade="all, delete-orphan"
    )
    social_accounts = relationship("SocialAccount", back_populates="user", cascade="all, delete-orphan")

    @property
    def has_password(self) -> bool:
        return self.hashed_password is not None
