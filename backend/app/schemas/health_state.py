from datetime import date
from typing import Literal

from pydantic import BaseModel


class ChangeProbabilities(BaseModel):
    """합은 1이다. 화면에 숫자로 보여 주지 않는다."""
    stable: float
    weight_loss: float
    weight_gain: float
    food_or_mood: float  # 체중은 그대로인데 먹이나 기운이 나빠졌을 확률


class HealthStateResponse(BaseModel):
    """최근 기록이 평소와 다른지. 진단이 아니고, stable은 건강하다는 뜻이 아니다."""
    as_of: date
    status: Literal["stable", "changed", "tracking"]
    # 화면에 쓸 문구의 키. status에서 바로 문구를 고르지 말고 이 값을 쓴다.
    message: Literal["stable", "changed", "reweigh", "tracking", "need_records"]
    reweigh: bool
    big_weight_drop: bool
    no_energy: bool
    records_needed: int
    # 아래 넷은 추이만 볼 때(tracking, 기록 없음) null이다.
    change_7d: float | None
    change_7d_error: float | None
    accuracy: float | None
    probabilities: ChangeProbabilities | None
    # 1 마름 ~ 5 과체중. 성체이고 품종을 알 때만 있다. 기존 wci_level과 뜻이 다르다.
    body_step: int | None
    growth_stage: str | None
    # 계산에 쓴 기록
    last_weight: float | None
    last_weight_date: date | None
    food_change: float | None
    recent_mood: str | None
