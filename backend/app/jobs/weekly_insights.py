"""Weekly insights job — generates AI health insights for all users' pets.

Run via Railway Cron Job: python -m app.jobs.weekly_insights
Schedule: 0 0 * * 1 (UTC 00:00 Monday = KST 09:00 Monday)
"""
import asyncio
import logging
from datetime import date, timedelta

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import async_session_factory
import app.models  # noqa: F401 — register all ORM mappers
from app.models.pet import Pet
from app.models.user import User
from app.models.device_token import DeviceToken
from app.services.insights_service import generate_weekly_insight
from app.services.notification_settings_service import get_language
from app.services.notify_service import NotificationKind, deliver_pending, notify

logger = logging.getLogger(__name__)

MESSAGES = {
    "zh": {
        "title": "本周健康洞察已生成 🐦",
        "body": "查看{pet_name}的每周健康变化分析吧～",
    },
    "ko": {
        "title": "이번 주 건강 인사이트가 도착했어요 🐦",
        "body": "{pet_name}의 주간 건강 변화를 확인해보세요~",
    },
    "en": {
        "title": "Weekly health insights ready 🐦",
        "body": "Check {pet_name}'s weekly health analysis!",
    },
}


async def _get_users_with_pets(db: AsyncSession) -> list[tuple[User, list[Pet]]]:
    """전체 사용자와 그 사용자의 펫 목록을 반환."""
    user_result = await db.execute(select(User))
    users = list(user_result.scalars().all())

    result = []
    for user in users:
        pet_result = await db.execute(
            select(Pet).where(Pet.user_id == user.id)
        )
        pets = list(pet_result.scalars().all())
        if pets:
            result.append((user, pets))

    return result


async def run():
    logger.info("=== Weekly insights job started ===")

    async with async_session_factory() as db:
        # 1. 전체 사용자 + 펫 조회
        user_pets = await _get_users_with_pets(db)
        logger.info(f"Users with pets: {len(user_pets)}")

        if not user_pets:
            logger.info("No users to generate insights for. Exiting.")
            return

        insights_count = 0
        user_ids_notified = []

        # 2. 각 펫에 대해 인사이트 생성
        for user, pets in user_pets:
            lang = await get_language(db, user.id)

            described = []
            for pet in pets:
                try:
                    await generate_weekly_insight(db, pet.id, user.id, lang)
                    insights_count += 1
                    described.append(pet)
                    logger.info(f"Generated insight for pet {pet.name} (user {user.id})")
                except Exception as e:
                    logger.error(f"Failed to generate insight for pet {pet.id}: {e}")

            if described:
                user_ids_notified.append((user.id, described[0].id, described[0].name))

        await db.commit()
        logger.info(f"Generated {insights_count} insights total")

        # 3. 알림. 같은 주에 두 번 돌아도 한 번만 보낸다. 기기가 없는 사용자에게는 남기지 않는다.
        today = date.today()
        week = (today - timedelta(days=today.weekday())).isoformat()
        with_device = set((await db.scalars(select(DeviceToken.user_id).distinct())).all())
        notified = 0
        for user_id, pet_id, pet_name in user_ids_notified:
            if user_id not in with_device:
                continue
            texts = {
                lang: {"title": text["title"], "body": text["body"].format(pet_name=pet_name)}
                for lang, text in MESSAGES.items()
            }
            notified += len(await notify(
                db, [user_id], NotificationKind.WEEKLY_SUMMARY, texts,
                type="insight", data={"type": "weekly_insight", "pet_id": str(pet_id)}, once=week,
            ))
        await db.commit()
        logger.info(f"Notified {notified} users")

    await deliver_pending()
    logger.info("=== Weekly insights job completed ===")


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO, format="%(asctime)s [%(levelname)s] %(message)s")
    asyncio.run(run())
