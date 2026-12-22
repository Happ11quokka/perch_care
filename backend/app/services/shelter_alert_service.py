"""쉼터 알림: 어느 새인지 물어볼 측정이 있을 때와 배터리가 부족할 때.

- 물어보기는 쉼터마다 하루 한 번이다. 그날 뒤에 온 측정은 앱의 안내 줄에 쌓이고, 이미 알린 측정만
  남아 있으면 다음 날 다시 알리지 않는다.
- 배터리는 한 번 방전될 때 한 번이다(shelter_service의 LOW_BATTERY, RECHARGED).
- 밤에는 보내지 않고 아침까지 미룬다. 그사이 답했거나 충전했으면 보내지 않는다.
"""
import logging
from datetime import datetime, time, timezone
from uuid import UUID
from zoneinfo import ZoneInfo

from sqlalchemy import exists, func, or_, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import async_session_factory
from app.models.shelter import Shelter, ShelterReading
from app.models.user import User
from app.services.feature_switch_service import Feature, enabled_features
from app.services.notify_service import notify
from app.services.shelter_reading_service import undecided
from app.services.shelter_service import DISCONNECTED_AFTER, LOW_BATTERY

logger = logging.getLogger(__name__)

# 주인의 현지 시각으로 이 사이에는 알리지 않는다.
QUIET_FROM = time(21, 0)
QUIET_UNTIL = time(8, 0)


async def queue_due_alerts(now: datetime | None = None) -> int:
    """지금 알릴 것을 저장한다. 1분마다 돌고, 겹쳐 돌아도 한 번만 저장된다."""
    now = now or datetime.now(timezone.utc)
    async with async_session_factory() as db:
        due = list(await db.scalars(select(Shelter.id).where(*_due(now))))
    queued = 0
    for shelter_id in due:
        async with async_session_factory() as db:
            try:
                queued += await _alert(db, shelter_id, now)
                await db.commit()
            except Exception:
                logger.exception("Shelter alert failed for %s", shelter_id)
                await db.rollback()
    return queued


def _due(now: datetime) -> list:
    return [Shelter.owner_id.is_not(None), Shelter.alerts_enabled, or_(_battery_due(now), _question_due(now))]


def _battery_due(now: datetime):
    # 연락이 끊긴 기기의 배터리는 지금 값이 아니다.
    return ((Shelter.battery_percent <= LOW_BATTERY) & Shelter.low_battery_notified_at.is_(None)
            & (Shelter.last_seen_at > now - DISCONNECTED_AFTER))


def _question_due(now: datetime):
    not_told = or_(Shelter.question_notified_at.is_(None),
                   ShelterReading.received_at > Shelter.question_notified_at)
    return exists().where(*undecided(now), not_told).correlate(Shelter)


async def _alert(db: AsyncSession, shelter_id: UUID, now: datetime) -> int:
    row = (await db.execute(
        select(Shelter, _battery_due(now), _question_due(now), User.timezone)
        .join(User, User.id == Shelter.owner_id)
        .where(Shelter.id == shelter_id, *_due(now))
        .with_for_update(of=Shelter, skip_locked=True)
    )).one_or_none()
    if row is None:
        return 0
    shelter, battery_due, question_due, owner_timezone = row
    if Feature.SHELTER not in await enabled_features(db, shelter.owner_id):
        return 0
    zone = ZoneInfo(owner_timezone or shelter.timezone)
    local = now.astimezone(zone)
    if not QUIET_UNTIL <= local.time() < QUIET_FROM:
        return 0

    async def tell(kind: str, texts: dict) -> bool:
        return bool(await notify(db, [shelter.owner_id], None, texts, type=kind,
                                 data={"shelter_id": str(shelter.id)}))

    queued = 0
    if battery_due and await tell("shelter_battery", _battery_texts(shelter.battery_percent)):
        shelter.low_battery_notified_at = now
        queued += 1
    last = shelter.question_notified_at
    told_today = last is not None and last.astimezone(zone).date() == local.date()
    if question_due and not told_today:
        count, latest = await _undecided_readings(db, shelter.id, now)
        if await tell("shelter_question", _question_texts(count, latest)):
            shelter.question_notified_at = now
            queued += 1
    return queued


async def _undecided_readings(db: AsyncSession, shelter_id: UUID, now: datetime) -> tuple[int, time]:
    where = (Shelter.id == shelter_id, *undecided(now))
    count = await db.scalar(select(func.count(ShelterReading.id)).where(*where))
    latest = await db.scalar(
        select(ShelterReading.measured_time).where(*where).order_by(ShelterReading.measured_at.desc()).limit(1))
    return count, latest


def _battery_texts(percent: int) -> dict:
    return {
        "ko": {"title": f"Lopi 쉼터 배터리 {percent}%",
               "body": "충전해 주세요. 꺼지면 체중이 기록되지 않아요."},
        "en": {"title": f"Lopi Shelter battery at {percent}%",
               "body": "Please charge it. Weights aren't recorded while it's off."},
        "zh": {"title": f"Lopi 休息屋电量 {percent}%",
               "body": "请充电。没电时无法记录体重。"},
    }


def _question_texts(count: int, at: time) -> dict:
    hour, minute = at.hour % 12 or 12, f"{at.minute:02d}"
    if count == 1:
        ko = f"{'오전' if at.hour < 12 else '오후'} {hour}:{minute} 측정 · 누구였나요?"
        en = f"Reading at {hour}:{minute} {'AM' if at.hour < 12 else 'PM'} · Who was it?"
        zh = f"{'上午' if at.hour < 12 else '下午'}{hour}:{minute} 的测量 · 是哪只鸟？"
    else:
        ko, en, zh = f"쉼터 측정 {count}개 · 누구였나요?", f"{count} shelter readings · Who was it?", f"休息屋有 {count} 次测量 · 是哪只鸟？"
    return {
        "ko": {"title": ko, "body": "새를 골라 주면 체중에 기록해요."},
        "en": {"title": en, "body": "Pick the bird to save the weight."},
        "zh": {"title": zh, "body": "选择鸟儿后会记录体重。"},
    }
