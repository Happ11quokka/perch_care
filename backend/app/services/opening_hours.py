"""병원이 지금 진료 중인지 계산한다. DB를 쓰지 않는다.

시간을 모르는 날은 '진료 종료'가 아니라 '모름'이다. 추측해서 채우지 않는다.
"""
from datetime import date, datetime, time, timedelta, timezone

import holidays

from app.schemas.hospital import Country, DayHours, OpenState, OpenStatus, WeekHours

# 병원 시간대. 한국은 +9, 중국 본토·홍콩·대만은 +8이고 모두 서머타임이 없다.
KST = timezone(timedelta(hours=9))
_CHINESE_TIME = timezone(timedelta(hours=8))
WEEKDAYS = ("mon", "tue", "wed", "thu", "fri", "sat", "sun")
LOOKAHEAD_DAYS = 14

# 음력 명절과 대체공휴일을 연도마다 계산한다. 해마다 자료를 넣을 필요가 없다.
# 임시공휴일은 미리 알 수 없어 holiday_overrides로 더한다.
_HOLIDAYS = {
    country: holidays.country_holidays(country, language=language)
    for country, language in (("KR", "ko"), ("CN", "zh_CN"), ("HK", "zh_HK"), ("TW", "zh_TW"))
}
# 설날(除夕, 春节, 農曆年初一)과 추석(中秋节)
_MAJOR = ("설날", "추석", "除夕", "春节", "春節", "農曆年初", "中秋")
_SPRING_FESTIVAL_DAYS = 8


class HolidayCalendar:
    """한 나라의 공휴일과 시간대. overrides는 운영자가 적은 한국의 임시공휴일이다."""

    def __init__(self, country: Country = "KR", overrides: dict[date, tuple[str, bool]] | None = None):
        self.country = country
        self.zone = KST if country == "KR" else _CHINESE_TIME
        self.overrides = overrides or {}

    def name(self, day: date) -> str | None:
        if day in self.overrides:
            name, is_holiday = self.overrides[day]
            return name if is_holiday else None
        name = _HOLIDAYS[self.country].get(day)
        # 본토의 춘절 연휴에는 이름 없는 주말과 '休息日'(대체 휴일)이 섞여 있다. 그날의 평소 시간을 믿지 않게 모두 춘절로 본다.
        if self.country == "CN" and (name is None or name.startswith("休息日")) and any(
            "除夕" in _HOLIDAYS["CN"].get(day - timedelta(days=i), "") for i in range(1, _SPRING_FESTIVAL_DAYS)
        ):
            return "春节"
        return name

    def calculated(self, year: int) -> dict[date, str]:
        return dict(holidays.country_holidays("KR", years=year, language="ko"))


def day_hours(week: WeekHours, day: date, calendar: HolidayCalendar) -> DayHours | None:
    holiday = calendar.name(day)
    if holiday is None:
        return getattr(week, WEEKDAYS[day.weekday()])
    if any(name in holiday for name in _MAJOR):
        if week.major_holiday:
            return week.major_holiday
        # 공휴일에 쉬는 곳은 명절에도 쉰다. 공휴일에 여는 곳이 명절에도 여는지는 모른다.
        return week.holiday if week.holiday and week.holiday.closed else None
    return week.holiday


def open_status(
    hours: WeekHours | None, bird_hours: WeekHours | None, now: datetime, calendar: HolidayCalendar
) -> OpenStatus:
    """조류 진료 시간이 있으면 그것으로, 없으면 병원 시간으로 계산한다."""
    def _at(day: date, minute: int) -> datetime:
        return datetime.combine(day, time(), calendar.zone) + timedelta(minutes=minute)

    now = now.astimezone(calendar.zone)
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
