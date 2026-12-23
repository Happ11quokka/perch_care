from datetime import date, datetime, timedelta, timezone
from typing import Annotated, Literal

from pydantic import AfterValidator, BaseModel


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
    # as_of 날이나 그 뒤에 잰 체중(g)이 이보다 무겁지 않으면 크게 줄어든 것이다. 이미 줄어 있으면 돌아온
    # 값 하나로는 끝나지 않아서, 나올 수 있는 어떤 체중보다도 크다.
    weight: float | None
    moods: list[str]  # 오늘 고르면 바로 알릴 기운
    recovered_weight: float | None = None  # 이 체중부터는 줄기 전으로 돌아온 값이다
    usual_weight: float | None = None  # 줄기 전의 평소. 줄어든 값 하나 뒤에 이쪽에 더 가까운 값이 오면 잘못 잰 것이다
    # 오래전에 크게 줄고 그대로인 새(big_drop_held)는 이 체중까지 줄어야 다시 급한 알림이다
    held_weight: float | None = None
    low_days: int = 0  # as_of 전에 이미 크게 줄어 있으면 줄어든 값의 수(2까지). 시간이 지나도 0이 되지 않는다


CareKind = Literal["weaning", "laying", "planned_loss"]


class CareState(BaseModel):
    """보호자가 표시한 지금 상태: 이유 중, 산란기, 수의사와 정한 감량."""
    state: CareKind
    since: date
    ask_ended: bool = False  # 이유나 산란기로 보기에는 오래됐다. 끝났는지 묻는다


class EndedCare(BaseModel):
    """최근에 끝난 정한 감량. 잘못 표시한 것이면 DELETE .../care/{since}로 거둔다."""
    state: CareKind
    since: date
    until: date


class CheckWeight(BaseModel):
    """앞뒤와 너무 달라 잘못 적은 것 같은 체중. 계산에서는 뺐다."""
    date: date
    weight: float


def _not_in_the_future(day: date) -> date:
    # 서버는 UTC라 앞선 시간대의 "오늘"까지 받는다.
    if day > datetime.now(timezone.utc).date() + timedelta(days=1):
        raise ValueError("must not be in the future")
    return day


MarkedDay = Annotated[date, AfterValidator(_not_in_the_future)]


class CareStateUpdate(BaseModel):
    state: CareKind | None  # null이면 앞의 상태가 since에 끝났다
    since: MarkedDay


class VetVisit(BaseModel):
    date: MarkedDay


class HealthStateResponse(BaseModel):
    """최근 기록이 평소와 다른지. 진단이 아니고, stable은 건강하다는 뜻이 아니다."""
    as_of: date
    status: Literal["stable", "changed", "tracking"]
    # 화면에 쓸 문구의 키. status에서 바로 문구를 고르지 말고 이 값을 쓴다.
    # planned_loss는 수의사와 정한 감량 중이고 그밖에 알릴 것이 없다는 뜻이다. slightly_lighter는 알릴 만큼은
    # 아니지만 몇 달 전보다 가벼워 "비슷하다"고도 하지 않는다는 뜻이다. 몇 달 전보다인지는 아래에 있다.
    message: Literal["stable", "changed", "reweigh", "tracking", "need_records", "planned_loss", "slightly_lighter"]
    # 그 안에서 무엇을 말할지. null이면 message만큼만 말한다. 값이 늘 수 있으니 앱은 모르는 값을 더 조심스러운
    # 문구("조류 병원에 물어보세요")로 보여 준다. 뜻은 health_model.py에 있다.
    notice: str | None = None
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
    eating_but_losing: bool = False  # 먹이는 그대로거나 늘었는데 체중이 줄었는지
    # 마지막 체중이 이 새의 평소에서 얼마나 달라졌는지. −0.07 = −7%. 알림이 있으면 그 알림이 견준 평소다.
    # 몇 달 전과 견준 알림이거나, 비슷하다고 하는데 5% 넘게 다르면 null이다. 두 숫자가 나란히 보이지 않게 한다.
    change_from_usual: float | None = None
    # 몇 달 전과 견준 말(slowly_losing, lighter_than_before, slightly_lighter)일 때만: 얼마나 달라졌고, 몇 달 전보다인지
    change_from_months_ago: float | None = None
    compared_months: int | None = None
    dropped_on: date | None = None  # 크게 줄어든 상태가 시작된 날
    check_weight: CheckWeight | None = None
    care: CareState | None = None
    ended_care: list[EndedCare] = []
    vet_visits: list[date] = []  # 진료받았다고 표시한 날. 최근 것부터 다섯
    visit_resets_usual: bool = False  # 지금 진료를 표시하면 지금 체중이 새 평소가 되는지. 아니면 방문만 남는다
