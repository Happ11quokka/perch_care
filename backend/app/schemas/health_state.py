from datetime import date
from typing import Literal

from pydantic import BaseModel


class ChangeProbabilities(BaseModel):
    """합은 1이다. 화면에 숫자로 보여 주지 않는다."""
    stable: float
    weight_loss: float
    weight_gain: float
    food_or_mood: float  # 체중은 그대로인데 먹이나 기운이 나빠졌을 확률


class WeightReference(BaseModel):
    """품종의 성체 체중 범위(g). 1단계는 min보다 가볍고, 3단계는 ideal_min~ideal_max, 5단계는 max보다 무겁다."""
    min: float
    ideal_min: float
    ideal_max: float
    max: float


class BodyShapeResponse(BaseModel):
    """체형 단계. 기존 wci_level(5가 가장 좋음)과 뜻이 다르고, status와도 따로 본다."""
    step: int | None  # 1 마름, 2 조금 가벼움, 3 알맞음, 4 조금 통통함, 5 과체중
    # 단계가 없는 까닭. 자라는 새, 참고할 품종 체중이 없음, 품종 체중을 검토하는 중, 성체인지 모름, 최근 체중이 없음
    unavailable: Literal[
        "growing", "no_reference", "reference_under_review", "age_unknown", "no_recent_weight"] | None
    weight: float | None  # 단계를 정한 체중. 마지막 몇 번의 가운데 값이라 last_weight와 다를 수 있다
    weights_used: int
    reference: WeightReference | None  # 성체이고 믿을 만한 품종 체중이 있을 때만 있다


class ImmediateAlert(BaseModel):
    """서버의 답을 기다리지 않고 앱이 바로 알릴 기준. 서버의 답이 오면 그것을 따른다."""
    weight: float | None  # as_of 날이나 그 뒤에 잰 체중(g)이 이보다 무겁지 않으면 크게 줄어든 것이다
    moods: list[str]  # 오늘 고르면 바로 알릴 기운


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
    body_shape: BodyShapeResponse
    growth_stage: str | None
    # 계산에 쓴 기록
    last_weight: float | None
    last_weight_date: date | None
    food_change: float | None
    recent_mood: str | None
    immediate_alert: ImmediateAlert | None = None
