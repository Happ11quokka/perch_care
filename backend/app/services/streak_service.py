"""연속 기록. 저장하지 않고 체중 측정에서 읽을 때마다 계산한다.

제때 기록한 날만 센다: 입력한 순간의 기기 현지 날짜가 측정 날짜와 같은 측정이 있는 날.
어느 새인지, 하루에 몇 번인지는 상관없다. 입력한 순간을 모르는 측정(출시된 앱이 보냈거나
옛 표에서 옮긴 것)은 언제 적었는지 추정하지 않고 세지 않는다.

`_continues`와 일수를 잇는 규칙은 앱 `Streak`에도 있다(오프라인에서 바로 보여 주려고).
한쪽을 바꾸면 함께 바꾼다.
"""
from collections.abc import Iterator
from datetime import date, datetime, timedelta, timezone
from typing import NamedTuple
from uuid import UUID
from zoneinfo import ZoneInfo

from sqlalchemy import exists, func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.pet import Pet
from app.models.user import User
from app.models.weight_measurement import WeightMeasurement
from app.models.weight_record import WeightRecord
from app.schemas.streak import LastRun, StreakResponse

# 앱의 한 주 칸이 쓴다. 기기와 서버의 오늘이 달라도 이번 주가 다 들어간다.
RECENT = timedelta(days=14)

# 기기 시계가 서버보다 이만큼 넘게 앞서 있으면 그 날짜를 믿지 않는다.
CLOCK_TOLERANCE = timedelta(days=1)


class Entry(NamedTuple):
    day: date
    at: datetime
    offset: int  # UTC와의 차이(분)


def _now() -> datetime:
    return datetime.now(timezone.utc)


def _day_at(at: datetime, offset: int) -> date:
    return (at.astimezone(timezone.utc) + timedelta(minutes=offset)).date()


def _continues(last: Entry, entry: Entry) -> bool:
    """`last` 다음에 온 `entry`가 연속인지. 날짜가 바로 이어지면 연속이다.

    동쪽으로 멀리 가면 달력의 하루를 건너뛴다. 그래서 두 곳 중 한 곳의 시간대로 보아 이어진
    날이면 끊긴 것으로 보지 않는다.
    """
    return (
        (entry.day - last.day).days <= 1
        or (_day_at(entry.at, last.offset) - last.day).days <= 1
        or (entry.day - _day_at(last.at, entry.offset)).days <= 1
    )


async def counted_entries(db: AsyncSession, user_id: UUID) -> Iterator[Entry]:
    """제때 기록한 체중을 날짜, 입력한 순서로 돌려준다. 같은 날이 여러 번 나올 수 있다."""
    m = WeightMeasurement
    rows = await db.execute(
        select(m.recorded_date, m.entered_at, m.utc_offset_minutes, m.created_at)
        .join(Pet, Pet.id == m.pet_id)
        .where(Pet.user_id == user_id, m.excluded_at.is_(None),
               m.entered_at.is_not(None), m.utc_offset_minutes.is_not(None))
        .order_by(m.recorded_date, m.entered_at)
    )
    return (
        Entry(day, at, offset) for day, at, offset, saved_at in rows.all()
        if _day_at(at, offset) == day and at <= saved_at + CLOCK_TOLERANCE
    )


async def get_streak(db: AsyncSession, user: User) -> StreakResponse:
    """권한을 확인하지 않는다. 친구에게는 `current`만 보여 준다."""
    run, best, last, days = 0, 0, None, []
    for entry in await counted_entries(db, user.id):
        if last is None or entry.day != last.day:
            run = run + 1 if last and _continues(last, entry) else 1
            best = max(best, run)
            days.append(entry.day)
        last = entry

    now = _now()
    current = 0
    if last:
        offset = last.offset
        if user.timezone:
            offset = int(now.astimezone(ZoneInfo(user.timezone)).utcoffset().total_seconds() // 60)
        if _continues(last, Entry(_day_at(now, offset), now, offset)):
            current = run

    weighed = await db.execute(
        select(WeightRecord.pet_id, func.max(WeightRecord.recorded_date))
        .join(Pet, Pet.id == WeightRecord.pet_id)
        .where(Pet.user_id == user.id)
        .group_by(WeightRecord.pet_id)
    )
    return StreakResponse(
        current=current,
        best=best,
        last_run=last and LastRun(
            length=run, day=last.day, entered_at=last.at, utc_offset_minutes=last.offset),
        recent_days=[day for day in days if day > last.day - RECENT],
        last_weighed={pet_id: day for pet_id, day in weighed.all()},
        has_uncounted_history=await _has_records_without_entry_time(db, user.id),
    )


async def _has_records_without_entry_time(db: AsyncSession, user_id: UUID) -> bool:
    m = WeightMeasurement
    return await db.scalar(select(
        exists().where(m.pet_id == Pet.id, Pet.user_id == user_id, m.entered_at.is_(None),
                       m.excluded_at.is_(None))
    ))
