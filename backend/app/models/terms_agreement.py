import uuid
from datetime import datetime, timezone

from sqlalchemy import Boolean, DateTime, ForeignKey, String
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base


class TermsAgreement(Base):
    """약관 하나에 동의했거나 동의하지 않은 기록. 고치지 않고 쌓는다.

    행이 없는 사용자는 물은 적이 없는 것이다. 출시된 앱은 동의를 서버에 보내지 않았다.
    지금 소식을 받는지는 notification_settings.marketing을 본다.
    """
    __tablename__ = "terms_agreements"

    id: Mapped[uuid.UUID] = mapped_column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id: Mapped[uuid.UUID] = mapped_column(
        UUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    kind: Mapped[str] = mapped_column(String(20), nullable=False)  # age_14, terms, privacy, marketing
    version: Mapped[str] = mapped_column(String(10), nullable=False)  # 화면에 보여 준 글의 시행일
    agreed: Mapped[bool] = mapped_column(Boolean, nullable=False)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), default=lambda: datetime.now(timezone.utc), nullable=False
    )
