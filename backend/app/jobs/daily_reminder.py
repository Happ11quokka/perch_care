"""기록 알림을 한 번 확인하고 보낸다.

평소에는 웹 서버의 스케줄러(app/scheduler.py)가 1분마다 같은 일을 한다. Railway cron
(`python -m app.jobs.daily_reminder`, 매일 08:00 UTC)이 남아 있어도 두 번 보내지 않는다.
"""
import asyncio
import logging

import app.models  # noqa: F401 — register all ORM mappers
from app.services.notify_service import deliver_pending
from app.services.record_reminder_service import queue_due_reminders


async def run():
    await queue_due_reminders()
    await deliver_pending()


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO, format="%(asctime)s [%(levelname)s] %(message)s")
    asyncio.run(run())
