"""체형 5단계. 최근 체중이 품종 참고 범위의 어디에 있는지 본다.

    1 마름 │ 2 조금 가벼움 │ 3 알맞음 │ 4 조금 통통함 │ 5 과체중
          min          ideal_min     ideal_max        max      (경계값은 3에 가까운 쪽)

min보다 가벼우면 얼마나 가볍든 1, max보다 무거우면 얼마나 무겁든 5다.

"평소와 다른지"를 보는 health_model과는 별개다. 늘 통통한 새는 상태가 "안정"이고 단계는 5다.
출시된 앱이 읽는 wci_level(5가 가장 좋음)과도 뜻이 다르다.

TODO(#47): 수의사 검토 전이다. 단계의 경계는 step_of와 breed_standards 표, 어떤 체중을 볼지는
아래 상수에만 있다.
"""
from collections.abc import Sequence
from datetime import date
from statistics import median
from typing import NamedTuple

# 한 번 무겁거나 잘못 잰 값에 단계가 바뀌지 않게 마지막 몇 번의 가운데 값을 쓴다.
RECENT_WEIGHTS = 5    # 하루 대표값 다섯 개까지
RECENT_DAYS = 90      # 이보다 오래된 체중은 지금의 체형으로 보지 않는다
# 경계 근처의 새는 하루하루의 작은 변동만으로도 두 단계를 오간다. 경계를 이만큼 넘어야 바꾼다.
BOUNDARY_MARGIN = 0.02


class WeightReference(NamedTuple):
    """품종의 성체 체중 범위(g)."""
    min: float
    ideal_min: float
    ideal_max: float
    max: float


class BodyShape(NamedTuple):
    step: int
    weight: float        # 단계를 정한 체중
    weights_used: int


def reference_of(breed) -> WeightReference | None:
    """품종 표의 한 줄. 값이 뒤바뀌었거나 0이면 쓰지 않는다."""
    if breed is None:
        return None
    r = WeightReference(breed.weight_min_g, breed.weight_ideal_min_g, breed.weight_ideal_max_g, breed.weight_max_g)
    return r if 0 < r.min <= r.ideal_min < r.ideal_max <= r.max else None


def step_of(weight: float, r: WeightReference) -> int:
    if weight < r.min:
        return 1
    if weight < r.ideal_min:
        return 2
    if weight <= r.ideal_max:
        return 3
    return 4 if weight <= r.max else 5


def evaluate(weights: Sequence[tuple[date, float]], today: date, reference: WeightReference) -> BodyShape | None:
    """weights는 날짜순 하루 대표값. 최근 체중이 없으면 None.

    앞 단계를 알아야 경계 근처에서 멈춰 있을 수 있어서, 첫 기록부터 차례로 따라온다.
    저장하지 않으므로 지난 기록을 고치면 결과도 함께 바뀐다.
    """
    if not weights or (today - weights[-1][0]).days > RECENT_DAYS:
        return None
    step = None
    for i, (day, _) in enumerate(weights):
        recent = [w for d, w in weights[max(i + 1 - RECENT_WEIGHTS, 0):i + 1] if (day - d).days <= RECENT_DAYS]
        weight = median(recent)
        lowest = step_of(weight * (1 - BOUNDARY_MARGIN), reference)
        highest = step_of(weight * (1 + BOUNDARY_MARGIN), reference)
        if step is None or not lowest <= step <= highest:
            step = step_of(weight, reference)
    return BodyShape(step, weight, len(recent))
