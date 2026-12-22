from datetime import date, datetime
from uuid import UUID

from pydantic import BaseModel


class LastRun(BaseModel):
    """마지막으로 이어진 연속 기록. 이미 끊겼어도 있다."""
    length: int
    # 마지막 날과 그날 마지막으로 입력한 순간. 앱이 다음 기록을 이어 붙일 때 쓴다.
    day: date
    entered_at: datetime
    utc_offset_minutes: int


class StreakResponse(BaseModel):
    current: int  # 지금 이어지고 있는 일수. 끊겼으면 0. 오늘 아직 안 쟀어도 어제까지 이어졌으면 그대로다
    best: int
    last_run: LastRun | None
    recent_days: list[date]  # 마지막 날까지 최근 14일 중 센 날
    last_weighed: dict[UUID, date]  # 새마다 마지막으로 체중이 있는 날. 세지 않는 기록도 포함한다
    has_uncounted_history: bool  # 언제 입력했는지 몰라 세지 않은 기록이 있는지
