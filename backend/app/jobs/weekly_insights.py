"""Weekly insights job — generates AI health insights for all users' pets.

Run via Railway Cron Job: python -m app.jobs.weekly_insights
Schedule: 0 0 * * 1 (UTC 00:00 Monday = KST 09:00 Monday)
"""
import asyncio
import logging
from datetime import date, timedelta
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import async_session_factory
import app.models  # noqa: F401 — register all ORM mappers
from app.models.pet import Pet
from app.models.device_token import DeviceToken
from app.services.insights_service import generate_weekly_insight
from app.services.notification_settings_service import get_language
from app.services.notify_service import NotificationKind, deliver_pending, notify

logger = logging.getLogger(__name__)

MESSAGES = {
    "zh": {
        "title": "本周记录摘要来了 🐦",
        "body": "看看{pet_name}这一周的记录吧",
    },
    "ko": {
        "title": "이번 주 기록 요약이 도착했어요 🐦",
        "body": "{pet_name}의 한 주 기록을 확인해 보세요",
    },
    "en": {
        "title": "Your weekly summary is ready 🐦",
        "body": "See {pet_name}'s records for this week.",
    },
}


async def _get_users_with_pets(db: AsyncSession) -> dict[UUID, list[tuple[UUID, str]]]:
    """펫이 있는 사용자와 그 펫의 (id, 이름)."""
    users: dict[UUID, list[tuple[UUID, str]]] = {}
    for user_id, pet_id, name in await db.execute(select(Pet.user_id, Pet.id, Pet.name).order_by(Pet.created_at)):
        users.setdefault(user_id, []).append((pet_id, name))
    return users


async def _summarize(user_id: UUID, pets: list[tuple[UUID, str]]) -> int:
    """한 사용자의 인사이트와 알림을 저장하고 인사이트 수를 돌려준다."""
    # 같은 주에 두 번 돌아도 한 번만 보낸다. 기기가 없는 사용자에게는 남기지 않는다.
    today = date.today()
    week = (today - timedelta(days=today.weekday())).isoformat()
    described = []
    async with async_session_factory() as db:
        lang = await get_language(db, user_id)
        for pet_id, name in pets:
            try:
                await generate_weekly_insight(db, pet_id, user_id, lang)
                await db.commit()
                described.append((pet_id, name))
            except Exception as e:
                await db.rollback()
                logger.error(f"Failed to generate insight for pet {pet_id}: {e}")

        if described and await db.scalar(select(DeviceToken.id).where(DeviceToken.user_id == user_id).limit(1)):
            pet_id, pet_name = described[0]
            texts = {
                lang: {"title": text["title"], "body": text["body"].format(pet_name=pet_name)}
                for lang, text in MESSAGES.items()
            }
            await notify(
                db, [user_id], NotificationKind.WEEKLY_SUMMARY, texts,
                type="insight", data={"type": "weekly_insight", "pet_id": str(pet_id)}, once=week,
            )
            await db.commit()
    return len(described)


async def run():
    logger.info("=== Weekly insights job started ===")

    async with async_session_factory() as db:
        users = await _get_users_with_pets(db)
    logger.info(f"Users with pets: {len(users)}")

    # 사용자마다 세션과 commit을 나눈다. 한 사람의 실패가 다른 사람에게 번지지 않고, AI를 기다리는 동안
    # 다른 사람의 줄을 잡고 있지 않는다.
    insights_count = 0
    for user_id, pets in users.items():
        try:
            insights_count += await _summarize(user_id, pets)
        except Exception as e:
            logger.error(f"Failed weekly insights for user {user_id}: {e}")
    logger.info(f"Generated {insights_count} insights total")

    await deliver_pending()
    logger.info("=== Weekly insights job completed ===")


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO, format="%(asctime)s [%(levelname)s] %(message)s")
    asyncio.run(run())
