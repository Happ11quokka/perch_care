"""기록 알림: 사용자가 정한 시각에, 그날 기록이 없을 때만 하루 한 번."""
import logging
from datetime import date, datetime, time, timedelta, timezone
from uuid import UUID
from zoneinfo import ZoneInfo

from sqlalchemy import exists, func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import async_session_factory
from app.models.daily_record import DailyRecord
from app.models.food_record import FoodRecord
from app.models.notification_settings import DEFAULT_REMINDER_TIME, NotificationSettings
from app.models.pet import Pet
from app.models.push_outbox import PushOutbox
from app.models.user import User
from app.models.water_record import WaterRecord
from app.models.weight_record import WeightRecord
from app.services.notify_service import NotificationKind, notify

logger = logging.getLogger(__name__)

TEXTS = {
    "zh": {
        "title": "今天还没有记录哦 🐦",
        "body": "经常输入数据，鹦鹉博士才能为您提供更准确的健康分析哦～",
    },
    "ko": {
        "title": "오늘 아직 기록이 없어요 🐦",
        "body": "자주 데이터를 입력할수록 앵박사가 더 정확한 건강 분석을 해드릴 수 있어요~",
    },
    "en": {
        "title": "No records yet today 🐦",
        "body": "The more data you log, the better health insights Parrot Doctor can provide!",
    },
}

# 시간대를 모르는 사용자(옛 앱)는 전과 같이 08:00 UTC(한국 17시)에, UTC 날짜로 본다.
OLD_APP_TIMEZONE = "UTC"
OLD_APP_REMINDER_TIME = time(8, 0)

# 배포나 재시작으로 제시각을 놓쳤을 때 늦게라도 보내는 한도.
GRACE = timedelta(minutes=30)

_RECORDS = (WeightRecord, FoodRecord, DailyRecord, WaterRecord)


async def queue_due_reminders(now: datetime | None = None) -> int:
    """지금 알릴 사용자에게 알림을 저장한다. 1분마다 돌고, 겹쳐 돌아도 하루 한 번만 저장된다."""
    now = now or datetime.now(timezone.utc)
    queued = 0
    async with async_session_factory() as db:
        zones = (await db.scalars(select(User.timezone).distinct())).all()
        for name in zones:
            try:
                for day, start, end in _local_window(now, ZoneInfo(name or OLD_APP_TIMEZONE)):
                    due = await _users_due(db, name, day, start, end)
                    if due:
                        queued += len(await notify(
                            db, due, NotificationKind.RECORD_REMINDER, TEXTS,
                            type="reminder", data={"type": "daily_reminder"}, once=day.isoformat(),
                        ))
                await db.commit()
            except Exception:
                logger.exception("Record reminder failed for timezone %s", name)
                await db.rollback()
    if queued:
        logger.info("Queued %d record reminders", queued)
    return queued


def _local_window(now: datetime, zone: ZoneInfo) -> list[tuple[date, time, time]]:
    """최근 GRACE 동안을 현지 날짜별로 나눈다. 자정을 넘으면 어제와 오늘 두 구간이다."""
    start, end = (now - GRACE).astimezone(zone), now.astimezone(zone)
    if start.date() == end.date():
        return [(end.date(), start.time(), end.time())]
    return [(start.date(), start.time(), time.max), (end.date(), time.min, end.time())]


async def _users_due(db: AsyncSession, zone_name: str | None, day: date, start: time, end: time) -> list[UUID]:
    """그 시간대에서 알림 시각이 구간 (start, end] 안이고, 그날 기록도 알림도 없는 사용자."""
    query = (
        select(User.id, NotificationSettings.reminder_time, NotificationSettings.reminder_changed_at)
        .outerjoin(NotificationSettings, NotificationSettings.user_id == User.id)
        .where(
            func.coalesce(NotificationSettings.record_reminder, True),
            exists().where(Pet.user_id == User.id),
            *(~exists().where(Pet.user_id == User.id, record.pet_id == Pet.id, record.recorded_date == day)
              for record in _RECORDS),
            ~exists().where(
                PushOutbox.user_id == User.id,
                PushOutbox.once_key == f"{NotificationKind.RECORD_REMINDER.value}:{day.isoformat()}",
            ),
        )
    )
    if zone_name is None:
        if not start < OLD_APP_REMINDER_TIME <= end:
            return []
        return list((await db.scalars(query.where(User.timezone.is_(None)))).all())

    reminder_time = func.coalesce(NotificationSettings.reminder_time, DEFAULT_REMINDER_TIME)
    at_or_after_start = reminder_time >= start if start == time.min else reminder_time > start
    rows = (await db.execute(
        query.where(User.timezone == zone_name, at_or_after_start, reminder_time <= end)
    )).all()
    zone = ZoneInfo(zone_name)
    return [
        user_id for user_id, chosen, changed_at in rows
        if changed_at is None
        or changed_at <= datetime.combine(day, chosen or DEFAULT_REMINDER_TIME, tzinfo=zone)
    ]
