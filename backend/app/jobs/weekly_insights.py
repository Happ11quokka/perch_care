"""한 주 기록을 돌아보라는 알림. 지난 한 주에 기록이 있고 이 알림을 켠 사용자에게만 보낸다.

기록을 외부로 보내거나 글을 만들지 않는다. 파일 이름은 cron이 부르는 이름이라 그대로 둔다.

Run via Railway Cron Job: python -m app.jobs.weekly_insights
Schedule: 0 0 * * 1 (UTC 00:00 Monday = KST 09:00 Monday)
"""
import asyncio
import logging
from datetime import date
from uuid import UUID

from sqlalchemy import exists, or_, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import async_session_factory
import app.models  # noqa: F401 — register all ORM mappers
from app.models.device_token import DeviceToken
from app.models.pet import Pet
from app.services.insights_service import last_week
from app.services.notify_service import NotificationKind, deliver_pending, notify
from app.services.record_reminder_service import RECORDS

logger = logging.getLogger(__name__)

# 출시된 앱에는 보여 줄 요약이 없고 새 앱은 그래프를 연다. 요약이 왔다고 말하지 않는다.
MESSAGES = {
    "zh": {
        "title": "回顾一下这一周的记录吧 🐦",
        "body": "看看{pet_name}这一周的记录吧",
    },
    "ko": {
        "title": "한 주 기록을 돌아볼까요? 🐦",
        "body": "{pet_name}의 한 주 기록을 확인해 보세요",
    },
    "en": {
        "title": "Look back at the week 🐦",
        "body": "See {pet_name}'s records from the past week.",
    },
}


async def _recorded_birds(db: AsyncSession, start: date, end: date) -> dict[UUID, tuple[UUID, str]]:
    """그 기간에 기록이 있는 사용자마다 먼저 등록한 새의 (id, 이름). 기기가 없는 사용자는 뺀다."""
    recorded = or_(*(
        exists().where(record.pet_id == Pet.id, record.recorded_date.between(start, end), written)
        for record, written in RECORDS
    ))
    birds: dict[UUID, tuple[UUID, str]] = {}
    for user_id, pet_id, name in await db.execute(
        select(Pet.user_id, Pet.id, Pet.name)
        .where(recorded, exists().where(DeviceToken.user_id == Pet.user_id))
        .order_by(Pet.created_at)
    ):
        birds.setdefault(user_id, (pet_id, name))
    return birds


async def run():
    logger.info("=== Weekly summary job started ===")
    start, end = last_week()
    async with async_session_factory() as db:
        birds = await _recorded_birds(db, start, end)

    # 사용자마다 세션과 commit을 나눈다. 한 사람의 실패가 다른 사람에게 번지지 않는다.
    saved = 0
    for user_id, (pet_id, pet_name) in birds.items():
        texts = {
            language: {"title": text["title"], "body": text["body"].format(pet_name=pet_name)}
            for language, text in MESSAGES.items()
        }
        try:
            async with async_session_factory() as db:
                # 같은 주에 두 번 돌아도 한 번만 보낸다.
                saved += len(await notify(
                    db, [user_id], NotificationKind.WEEKLY_SUMMARY, texts,
                    type="insight", data={"type": "weekly_insight", "pet_id": str(pet_id)}, once=start.isoformat(),
                ))
                await db.commit()
        except Exception:
            logger.exception("Failed weekly summary for user %s", user_id)
    logger.info("Saved %d weekly notifications for %d users with records", saved, len(birds))

    await deliver_pending()
    logger.info("=== Weekly summary job completed ===")


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO, format="%(asctime)s [%(levelname)s] %(message)s")
    asyncio.run(run())
