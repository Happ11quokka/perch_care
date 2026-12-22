from typing import Literal

from pydantic import BaseModel

from app.schemas.registered_food import Nutrients


class FoodLabelUsage(BaseModel):
    """오늘(사용자 시간대) 성분표 읽기."""
    daily_limit: int
    remaining: int
    # 왜 더 읽을 수 없는지. daily_limit은 횟수를 다 씀, failures는 실패가 너무 많음. 더 읽을 수 있으면 없다.
    blocked: Literal["daily_limit", "failures"] | None = None


class FoodLabelReadingResponse(BaseModel):
    """횟수를 쓰는 것은 read뿐이다."""
    outcome: Literal["read", "unreadable", "limit_reached"]
    nutrients: Nutrients | None = None  # read일 때만. 읽지 못한 성분은 키가 없다
    usage: FoodLabelUsage
