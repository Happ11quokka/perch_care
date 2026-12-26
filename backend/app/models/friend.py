import uuid
from datetime import date, datetime, timezone

from sqlalchemy import Boolean, CheckConstraint, Date, DateTime, ForeignKey, String, UniqueConstraint, text
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base


def _now() -> datetime:
    return datetime.now(timezone.utc)


def _user(**options):
    return mapped_column(UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), **options)


class FriendCode(Base):
    """친구에게 알려 주는 코드. 처음 볼 때 만들므로, 출시된 앱만 쓴 사용자에게는 행이 없다."""
    __tablename__ = "friend_codes"

    user_id: Mapped[uuid.UUID] = _user(primary_key=True)
    code: Mapped[str] = mapped_column(String(4), nullable=False, unique=True)  # "PERCH-"를 뺀 네 글자
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, default=_now)


class FriendRequest(Base):
    """답을 기다리거나 거절한 친구 요청. 수락하면 지우고 `Friendship`을 만든다.

    거절한 줄은 남겨 같은 사람이 바로 다시 보내지 못하게 한다. 보낸 사람에게는 알리지 않는다.
    """
    __tablename__ = "friend_requests"
    __table_args__ = (
        UniqueConstraint("sender_id", "receiver_id", name="uq_friend_requests_pair"),
        CheckConstraint("sender_id <> receiver_id", name="ck_friend_requests_not_self"),
    )

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    sender_id: Mapped[uuid.UUID] = _user(nullable=False)
    receiver_id: Mapped[uuid.UUID] = _user(nullable=False, index=True)
    sent_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, default=_now)
    declined_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)


class Friendship(Base):
    """친구인 두 사람. 작은 id를 앞에 두어 두 사람에 한 줄만 생긴다."""
    __tablename__ = "friendships"
    __table_args__ = (
        UniqueConstraint("user_a_id", "user_b_id", name="uq_friendships_pair"),
        CheckConstraint("user_a_id < user_b_id", name="ck_friendships_ordered"),
    )

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_a_id: Mapped[uuid.UUID] = _user(nullable=False)
    user_b_id: Mapped[uuid.UUID] = _user(nullable=False, index=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, default=_now)
    # 함께 연속 기록. 날짜부터 두 사람이 함께 센다. 일수는 저장하지 않고 측정에서 계산한다.
    together_since: Mapped[date | None] = mapped_column(Date, nullable=True)
    # 시작하기 전의 요청. 거절한 요청도 남겨, 보낸 사람에게는 답이 없는 것과 같아 보인다.
    together_asked_by: Mapped[uuid.UUID | None] = _user(nullable=True)
    together_asked_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True), nullable=True)
    together_declined: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False, server_default=text("false"))


class FriendBlock(Base):
    """`user_id`가 `blocked_id`를 막았다. 서로 코드로 찾거나 요청할 수 없고, 막힌 사람은 알 수 없다."""
    __tablename__ = "friend_blocks"

    user_id: Mapped[uuid.UUID] = _user(primary_key=True)
    blocked_id: Mapped[uuid.UUID] = _user(primary_key=True, index=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, default=_now)


class FriendNudge(Base):
    """마지막으로 콕 찌르거나 응원한 날. `day`는 받는 사람의 날짜다.

    친구 관계가 아니라 두 사람에 붙여, 끊었다가 다시 친구가 되어도 하루 한 번이다.
    """
    __tablename__ = "friend_nudges"

    sender_id: Mapped[uuid.UUID] = _user(primary_key=True)
    receiver_id: Mapped[uuid.UUID] = _user(primary_key=True, index=True)
    kind: Mapped[str] = mapped_column(String(10), primary_key=True)  # poke, cheer
    day: Mapped[date] = mapped_column(Date, nullable=False)
