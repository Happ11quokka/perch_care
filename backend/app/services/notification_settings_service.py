"""사용자의 알림 설정, 시간대, 언어. 다른 기능은 여기서 언어를, `User.timezone`에서 시간대를 읽는다."""
from datetime import datetime, timezone
from uuid import UUID

from sqlalchemy import func, select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.device_token import DeviceToken
from app.models.notification_settings import DEFAULT_REMINDER_TIME, NotificationSettings
from app.models.terms_agreement import TermsAgreement
from app.models.user import User
from app.schemas.notification_settings import NotificationSettingsResponse, NotificationSettingsUpdate

# 언어를 알려 준 적이 없고 기기도 없는 사용자. 출시된 앱과 같다.
DEFAULT_LANGUAGE = "zh"

DEFAULTS = {
    "record_reminder": True,
    "reminder_time": DEFAULT_REMINDER_TIME,
    "friend_news": True,
    "together_streak": True,
    "answer_arrived": True,
    "weekly_summary": True,
    "marketing": False,
}


def language_of_user():
    """SQL에서 쓰는 사용자 언어: 앱에서 고른 언어, 없으면 마지막에 등록한 기기의 언어."""
    latest_device = (
        select(DeviceToken.language)
        .where(DeviceToken.user_id == User.id)
        .order_by(DeviceToken.updated_at.desc())
        .limit(1)
        .correlate(User)
        .scalar_subquery()
    )
    return func.coalesce(User.language, latest_device, DEFAULT_LANGUAGE)


async def get_language(db: AsyncSession, user_id: UUID) -> str:
    language = await db.scalar(select(language_of_user()).where(User.id == user_id))
    return language or DEFAULT_LANGUAGE


async def get_settings(db: AsyncSession, user_id: UUID) -> NotificationSettingsResponse:
    user_timezone, language, *values = (await db.execute(
        select(User.timezone, User.language, *(getattr(NotificationSettings, name) for name in DEFAULTS))
        .outerjoin(NotificationSettings, NotificationSettings.user_id == User.id)
        .where(User.id == user_id)
    )).one()
    chosen = {
        name: default if value is None else value
        for (name, default), value in zip(DEFAULTS.items(), values)
    }
    return NotificationSettingsResponse(**chosen, timezone=user_timezone, language=language)


async def update_settings(
    db: AsyncSession, user: User, request: NotificationSettingsUpdate
) -> NotificationSettingsResponse:
    changes = request.model_dump(exclude_none=True)
    # 날짜와 언어는 알림 말고도 쓰는 곳이 많아 사용자에 둔다.
    for name in ("timezone", "language"):
        if name in changes:
            setattr(user, name, changes.pop(name))
    version = changes.pop("marketing_version", None)
    if version and "marketing" in changes:
        db.add(TermsAgreement(user_id=user.id, kind="marketing", version=version, agreed=changes["marketing"]))
    if changes:
        now = datetime.now(timezone.utc)
        if "record_reminder" in changes or "reminder_time" in changes:
            changes["reminder_changed_at"] = now
        if "marketing" in changes:
            changes["marketing_changed_at"] = now
        await db.execute(
            insert(NotificationSettings)
            .values(user_id=user.id, **changes)
            .on_conflict_do_update(index_elements=[NotificationSettings.user_id], set_=changes)
        )
    await db.flush()
    return await get_settings(db, user.id)
