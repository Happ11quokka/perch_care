"""병원이 지금 진료 중인지 계산한다. DB를 쓰지 않는다.

시간을 모르는 날은 '진료 종료'가 아니라 '모름'이다. 추측해서 채우지 않는다.
"""
from datetime import date, datetime, time, timedelta, timezone

import holidays

from app.schemas.hospital import DayHours, OpenState, OpenStatus, WeekHours

# 병원 시간대. 첫 범위가 한국뿐이고 한국은 서머타임이 없다.
KST = timezone(timedelta(hours=9))
WEEKDAYS = ("mon", "tue", "wed", "thu", "fri", "sat", "sun")
LOOKAHEAD_DAYS = 14

# 음력 명절과 대체공휴일을 연도마다 계산한다. 해마다 자료를 넣을 필요가 없다.
# 임시공휴일은 미리 알 수 없어 holiday_overrides로 더한다.
_KOREA = holidays.country_holidays("KR", language="ko")


class HolidayCalendar:
    def __init__(self, overrides: dict[date, tuple[str, bool]] | None = None):
        self.overrides = overrides or {}

    def name(self, day: date) -> str | None:
        if day in self.overrides:
            name, is_holiday = self.overrides[day]
            return name if is_holiday else None
        return _KOREA.get(day)

    def calculated(self, year: int) -> dict[date, str]:
        return dict(holidays.country_holidays("KR", years=year, language="ko"))


def day_hours(week: WeekHours, day: date, calendar: HolidayCalendar) -> DayHours | None:
    holiday = calendar.name(day)
    if holiday is None:
        return getattr(week, WEEKDAYS[day.weekday()])
    if "설날" in holiday or "추석" in holiday:
        if week.major_holiday:
            return week.major_holiday
        # 공휴일에 쉬는 곳은 명절에도 쉰다. 공휴일에 여는 곳이 명절에도 여는지는 모른다.
        return week.holiday if week.holiday and week.holiday.closed else None
    return week.holiday


def _at(day: date, minute: int) -> datetime:
    return datetime.combine(day, time(), KST) + timedelta(minutes=minute)


def open_status(
    hours: WeekHours | None, bird_hours: WeekHours | None, now: datetime, calendar: HolidayCalendar
) -> OpenStatus:
    """조류 진료 시간이 있으면 그것으로, 없으면 병원 시간으로 계산한다."""
    now = now.astimezone(KST)
    today = now.date()
    week = bird_hours or hours
    result = dict(basis=None, today=None, today_holiday=calendar.name(today), next_change_at=None, next_open_at=None)
    if week is None:
        return OpenStatus(state=OpenState.UNKNOWN, **result)

    days = {d: day_hours(week, d, calendar) for d in (today + timedelta(days=i) for i in range(-1, LOOKAHEAD_DAYS + 1))}

    def state_at(t: datetime) -> OpenState:
        # 전날 밤에 열어 새벽까지 보는 경우가 있어 전날부터 본다.
        for day in (t.date() - timedelta(days=1), t.date()):
            h = days.get(day)
            if h is None or h.closed:
                continue
            start, end = h.span()
            if _at(day, start) <= t < _at(day, end):
                in_break = any(_at(day, s) <= t < _at(day, e) for s, e in map(h.break_span, h.breaks))
                return OpenState.BREAK if in_break else OpenState.OPEN
        return OpenState.CLOSED if days[t.date()] else OpenState.UNKNOWN

    limit = _at(today, LOOKAHEAD_DAYS * 1440)
    boundaries = set()
    for day, h in days.items():
        boundaries.add(_at(day, 0))
        if h and not h.closed:
            for span in (h.span(), *map(h.break_span, h.breaks)):
                boundaries.update(_at(day, m) for m in span)

    state = state_at(now)
    next_change = next_open = None
    for t in sorted(b for b in boundaries if now < b < limit):
        upcoming = state_at(t)
        if next_change is None and upcoming != state:
            next_change = t
        if state in (OpenState.BREAK, OpenState.CLOSED) and upcoming == OpenState.OPEN:
            next_open = t
        # 휴게·종료는 다음에 여는 때까지 찾되, 모르는 날을 건너뛰지 않는다.
        if next_open or (upcoming == OpenState.UNKNOWN != state) or (next_change and state in (OpenState.OPEN, OpenState.UNKNOWN)):
            break
    result.update(basis="bird" if bird_hours else "hospital", today=days[today], next_change_at=next_change, next_open_at=next_open)
    return OpenStatus(state=state, **result)
