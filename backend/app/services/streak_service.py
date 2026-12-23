"""연속 기록. 저장하지 않고 체중 측정에서 읽을 때마다 계산한다. 지운 새의 측정은 없으므로, 새를 지울 때
그 새를 제때 기록한 날만 `kept_streak_days`에 남겨 함께 센다.

제때 기록한 날만 센다: 입력한 순간의 기기 현지 날짜가 측정 날짜와 같은 측정이 있는 날.
어느 새인지, 하루에 몇 번인지는 상관없다. 입력한 순간을 모르는 측정(출시된 앱이 보냈거나
옛 표에서 옮긴 것)은 언제 적었는지 추정하지 않고 세지 않는다.

`_continues`와 일수를 잇는 규칙은 앱 `Streak`에도 있다(오프라인에서 바로 보여 주려고).
한쪽을 바꾸면 함께 바꾼다.
"""
from datetime import date, datetime, timedelta, timezone
from typing import NamedTuple
from uuid import UUID
from zoneinfo import ZoneInfo

from sqlalchemy import exists, func, select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.kept_streak_day import KeptStreakDay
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


async def counted_entries(db: AsyncSession, user_id: UUID) -> list[Entry]:
    """제때 기록한 체중을 날짜, 입력한 순서로 돌려준다. 같은 날이 여러 번 나올 수 있다."""
    k = KeptStreakDay
    kept = await db.execute(select(k.recorded_date, k.entered_at, k.utc_offset_minutes).where(k.user_id == user_id))
    measured = await _measured_entries(db, Pet.user_id == user_id)
    return sorted([*measured, *(Entry(*row) for row in kept.all())])


async def _measured_entries(db: AsyncSession, birds) -> list[Entry]:
    m = WeightMeasurement
    rows = await db.execute(
        select(m.recorded_date, m.entered_at, m.utc_offset_minutes, m.created_at)
        .join(Pet, Pet.id == m.pet_id)
        .where(birds, m.excluded_at.is_(None),
               m.entered_at.is_not(None), m.utc_offset_minutes.is_not(None))
        .order_by(m.recorded_date, m.entered_at)
    )
    return [
        Entry(day, at, offset) for day, at, offset, saved_at in rows.all()
        if _day_at(at, offset) == day and at <= saved_at + CLOCK_TOLERANCE
    ]


async def keep_days_of(db: AsyncSession, pet: Pet) -> None:
    """지우려는 새를 제때 기록한 날을 남긴다. 새를 잠근 뒤, 지우기 전에 부른다.

    손으로 지웠거나 뺀 측정은 이미 없으니 그날은 남지 않는다.
    """
    days: dict[date, list[Entry]] = {}
    for entry in await _measured_entries(db, Pet.id == pet.id):
        days.setdefault(entry.day, []).append(entry)
    # 앞뒤 날과 이어지는지는 하루의 첫 기록과 마지막 기록으로 정해진다.
    rows = [{"user_id": pet.user_id, "recorded_date": e.day, "entered_at": e.at, "utc_offset_minutes": e.offset}
            for entries in days.values() for e in {entries[0], entries[-1]}]
    if rows:
        await db.execute(insert(KeptStreakDay).on_conflict_do_nothing(), rows)


def _now_for(user: User, offset: int) -> Entry:
    """이 사용자의 지금. 시간대를 모르면 마지막 기록의 시간대인 `offset`을 쓴다."""
    now = _now()
    if user.timezone:
        offset = int(now.astimezone(ZoneInfo(user.timezone)).utcoffset().total_seconds() // 60)
    return Entry(_day_at(now, offset), now, offset)


def _count(entries: list[Entry]) -> tuple[int, int, Entry | None, list[date]]:
    """마지막으로 이어진 일수, 가장 길었던 일수, 마지막 기록, 센 날짜들."""
    run, best, last, days = 0, 0, None, []
    for entry in entries:
        if last is None or entry.day != last.day:
            run = run + 1 if last and _continues(last, entry) else 1
            best = max(best, run)
            days.append(entry.day)
        last = entry
    return run, best, last, days


async def get_streak(db: AsyncSession, user: User) -> StreakResponse:
    """권한을 확인하지 않는다. 친구에게는 `for_friend`만 보여 준다."""
    run, best, last, days = _count(await counted_entries(db, user.id))
    current = run if last and _continues(last, _now_for(user, last.offset)) else 0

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


# ── 친구 ──────────────────────────────────────────────────────────────

class ForFriend(NamedTuple):
    current: int
    today: date  # 이 사람의 오늘
    recorded_today: bool | None  # 공유하지 않으면 None


async def for_friend(db: AsyncSession, user: User) -> ForFriend:
    """친구에게 보여도 되는 것.

    오늘 기록했는지는 세지 않는 체중(출시된 앱의 기록)도 본다. 이미 잰 사람을 콕 찌르지 않게 한다.
    오늘 잰 새를 지웠어도 기록한 날이다. 그것을 공유하지 않으면 일수도 오늘 기록하지 않은 사람처럼
    센다. 일수가 오르는 것을 보고 알 수 있기 때문이다.
    """
    if not user.shares_recorded_today:
        entries, now = await _until_yesterday(db, user)
        run, _, last, _ = _count(entries)
        return ForFriend(run if last and _continues(last, now) else 0, now.day, None)
    streak = await get_streak(db, user)
    today = _now_for(user, streak.last_run.utc_offset_minutes if streak.last_run else 0).day
    recorded = [*streak.last_weighed.values(), *streak.recent_days]
    return ForFriend(streak.current, today, any(day >= today for day in recorded))


async def _until_yesterday(db: AsyncSession, user: User) -> tuple[list[Entry], Entry]:
    """이 사람의 어제까지의 기록과 지금."""
    entries = await counted_entries(db, user.id)
    now = _now_for(user, entries[-1].offset if entries else 0)
    return [entry for entry in entries if entry.day < now.day], now


class Days(NamedTuple):
    """한 사람이 자기 시간대로 산 날짜들."""
    recorded: set[date]  # 제때 기록한 날
    flown_over: set[date]  # 동쪽으로 옮겨 가며 겪지 않은 날. 개인 연속 기록도 끊지 않는다
    today: date

    def keeps(self, day: date) -> bool:
        """이 날 때문에 끊기지 않는지. 아직 끝나지 않은 날은 기다린다."""
        return day in self.recorded or day in self.flown_over or day >= self.today


async def get_days(db: AsyncSession, user: User) -> Days:
    """함께 연속 기록에 쓸 날짜들. 오늘 기록했는지를 공유하지 않으면 오늘은 내일부터 센다."""
    if user.shares_recorded_today:
        entries = await counted_entries(db, user.id)
        now = _now_for(user, entries[-1].offset if entries else 0)
    else:
        entries, now = await _until_yesterday(db, user)
    flown_over = set()
    for last, entry in zip(entries, [*entries[1:], now]):
        if _continues(last, entry):
            flown_over.update(last.day + timedelta(days=i) for i in range(1, (entry.day - last.day).days))
    return Days({entry.day for entry in entries}, flown_over, now.day)


def count_together(one: Days, other: Days, since: date) -> int:
    """`since`부터 두 사람이 함께 이어 온 일수.

    날짜는 각자의 달력 날짜다. 서울의 9일과 로스앤젤레스의 9일은 같은 날로 본다. 둘 다 그 날짜에
    제때 기록했으면 하루를 더한다. 한 사람이라도 기록 없이 그날을 끝냈으면 처음부터 다시 센다.
    """
    days = (one, other)
    until = max(day for d in days for day in (d.today, *d.recorded))
    run = 0
    for i in range((until - since).days + 1):
        day = since + timedelta(days=i)
        if all(day in d.recorded for d in days):
            run += 1
        elif not all(d.keeps(day) for d in days):
            run = 0
    return run
