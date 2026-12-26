from datetime import time
from functools import lru_cache
from typing import Annotated, Literal
from zoneinfo import available_timezones

from pydantic import AfterValidator, BaseModel, field_serializer

from app.schemas.first_use import TermsVersion


@lru_cache
def _known_timezones() -> set[str]:
    return available_timezones()


def _check_timezone(value: str) -> str:
    if value not in _known_timezones():
        raise ValueError("Unknown timezone")
    return value


def _to_local_minute(value: time) -> time:
    if value.tzinfo is not None:
        raise ValueError("Time must not include an offset")
    return value.replace(second=0, microsecond=0)


TimezoneName = Annotated[str, AfterValidator(_check_timezone)]
MinuteOfDay = Annotated[time, AfterValidator(_to_local_minute)]


class NotificationSettingsResponse(BaseModel):
    record_reminder: bool
    reminder_time: time
    friend_news: bool
    together_streak: bool
    answer_arrived: bool
    weekly_summary: bool
    marketing: bool
    timezone: str | None
    language: str | None

    @field_serializer("reminder_time")
    def _hour_and_minute(self, value: time) -> str:
        return f"{value:%H:%M}"


class NotificationSettingsUpdate(BaseModel):
    """보낸 항목만 바꾼다."""

    record_reminder: bool | None = None
    reminder_time: MinuteOfDay | None = None
    friend_news: bool | None = None
    together_streak: bool | None = None
    answer_arrived: bool | None = None
    weekly_summary: bool | None = None
    marketing: bool | None = None
    marketing_version: TermsVersion | None = None  # marketing과 함께 보내면 동의 기록에도 남긴다
    timezone: TimezoneName | None = None
    language: Literal["ko", "en", "zh"] | None = None
