import logging

from apscheduler.schedulers.asyncio import AsyncIOScheduler
from apscheduler.triggers.cron import CronTrigger
from apscheduler.triggers.interval import IntervalTrigger

logger = logging.getLogger(__name__)

scheduler = AsyncIOScheduler()


async def daily_image_cleanup_job():
    """매일 03:00 UTC에 실행: 30일 초과 건강체크 이미지를 정리한다 (전체 사용자 동일 보존 정책)."""
    from app.database import async_session_factory
    from app.services.image_cleanup_service import (
        cleanup_expired_health_check_images,
        delete_files_of_deleted_accounts,
    )

    logger.info("Starting daily image cleanup job")
    try:
        async with async_session_factory() as db:
            expired = await cleanup_expired_health_check_images(db)
            logger.info(f"Health check image cleanup completed: {expired} expired images deleted")
    except Exception as e:
        logger.error(f"Health check image cleanup failed: {e}", exc_info=True)

    try:
        async with async_session_factory() as db:
            await delete_files_of_deleted_accounts(db)
    except Exception:
        logger.exception("Cleanup of deleted accounts' files failed")


async def record_reminder_job():
    """1분마다 실행: 지금이 알림 시각이고 그날 기록이 없는 사용자의 알림을 저장한다."""
    from app.services.record_reminder_service import queue_due_reminders

    try:
        await queue_due_reminders()
    except Exception:
        logger.exception("Record reminder job failed")


async def shelter_alert_job():
    """1분마다 실행: 어느 새인지 물어볼 측정이나 배터리 부족이 있는 쉼터의 알림을 저장한다."""
    from app.services.shelter_alert_service import queue_due_alerts

    try:
        await queue_due_alerts()
    except Exception:
        logger.exception("Shelter alert job failed")


async def push_delivery_job():
    """5초마다 실행: 저장된 푸시를 보낸다."""
    from app.services.notify_service import deliver_pending

    try:
        await deliver_pending()
    except Exception:
        logger.exception("Push delivery job failed")


async def consultation_job():
    """5초마다 실행: 꺼진 서버가 답하던 질문을 이어서 답하고, 보지 않은 답을 알린다."""
    from app.database import async_session_factory
    from app.services import consultation_service, pending_answer_service

    try:
        await consultation_service.recover()  # 답하는 작업은 따로 돈다. 여기서 기다리지 않는다
        async with async_session_factory() as db:
            await pending_answer_service.announce_unseen(db)
            await db.commit()
    except Exception as e:
        logger.error("Consultation job failed: %s", type(e).__name__)


async def daily_push_purge_job():
    from app.services.notify_service import purge_old_pushes

    try:
        await purge_old_pushes()
    except Exception:
        logger.exception("Push purge job failed")


def start_scheduler():
    """스케줄러 시작."""
    from app.services import push_service

    scheduler.add_job(
        daily_image_cleanup_job,
        trigger=CronTrigger(hour=3, minute=0),  # 매일 03:00 UTC
        id="daily_image_cleanup",
        replace_existing=True,
    )
    scheduler.add_job(
        record_reminder_job,
        trigger=CronTrigger(second=0),  # 매분 0초
        id="record_reminder",
        replace_existing=True,
        misfire_grace_time=30,
    )
    scheduler.add_job(
        shelter_alert_job,
        trigger=CronTrigger(second=30),
        id="shelter_alert",
        replace_existing=True,
        misfire_grace_time=30,
    )
    scheduler.add_job(
        push_delivery_job,
        trigger=IntervalTrigger(seconds=5),
        id="push_delivery",
        replace_existing=True,
        max_instances=3,  # 많은 알림을 보내는 동안에도 새 알림이 기다리지 않게
        coalesce=True,
    )
    scheduler.add_job(
        consultation_job,
        trigger=IntervalTrigger(seconds=5),
        id="consultation",
        replace_existing=True,
        coalesce=True,
    )
    scheduler.add_job(
        daily_push_purge_job,
        trigger=CronTrigger(hour=3, minute=10),
        id="daily_push_purge",
        replace_existing=True,
    )
    scheduler.start()
    logger.info("Scheduler started: image cleanup, record reminders, shelter alerts, push delivery, consultations")
    if not push_service.is_configured():
        logger.warning("FIREBASE_CREDENTIALS_JSON not set — this process saves notifications but sends no push")


def stop_scheduler():
    """스케줄러 종료."""
    if scheduler.running:
        scheduler.shutdown(wait=False)
        logger.info("Scheduler stopped")
