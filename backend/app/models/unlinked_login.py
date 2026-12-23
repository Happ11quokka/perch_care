import uuid
from datetime import datetime, timezone

from sqlalchemy import DateTime, ForeignKey, String
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base


class UnlinkedLogin(Base):
    """다른 로그인이 자동으로 연결되거나 비밀번호를 다시 만들면서 계정에서 지워진 소셜 로그인. 이것으로는 로그인할 수 없다.

    이메일을 가린 Apple처럼 주소로 계정을 찾을 수 없는 로그인이 다시 들어올 때, 새 앱이 빈 계정을 만들지
    않고 안내하는 데만 쓴다. 다시 연결하거나 계정을 지우면 함께 지워진다.
    """
    __tablename__ = "unlinked_logins"

    provider: Mapped[str] = mapped_column(String(50), primary_key=True)
    provider_id: Mapped[str] = mapped_column(String(255), primary_key=True)
    user_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False, default=lambda: datetime.now(timezone.utc))
