"""쉼터에 앉은 새를 최근 체중으로 추정하는 규칙. 기준값은 모두 여기에 있다.

틀린 새에게 조용히 넣는 것이 한 번 더 묻는 것보다 나쁘다. 두 새의 기록이 함께 틀어지고, 한 마리가
아픈 것처럼 보이거나 정말 아픈 것을 가리기 때문이다. 그래서 아래를 모두 만족할 때만 정하고
나머지는 모른다고 한다.

1. 쉼터를 쓰는 새 모두의 최근 체중(RECENT_DAYS 안)을 안다. 하나라도 모르면 그 새일 수 있다.
2. 꼭 한 마리의 최근 체중과 SAME_BIRD 안으로 같다. 하루 변동은 2%쯤이고, 10% 넘게 달라졌으면
   손이나 장난감이거나, 정말 그 새라면 보호자가 알아야 할 변화다.
3. 다른 새들과는 CLEARLY_OTHER보다 멀다. 다른 새가 며칠 새 크게 줄거나 늘어도 겹치지 않는 거리다.
4. 다른 새 두 마리가 함께 앉은 무게와도 다르다.

가려내지 못하는 것: 그 새와 무게가 같은 손이나 장난감, 큰 새와 함께 앉은 아주 작은 새.
"""
from bisect import bisect_right
from collections.abc import Collection, Mapping, Sequence
from datetime import date, time, timedelta
from itertools import combinations
from typing import NamedTuple, Protocol, TypeVar
from uuid import UUID

RECENT_DAYS = 30
SAME_BIRD = 0.10
CLEARLY_OTHER = 0.20
# 이만큼 안에서 비슷한 값끼리만 한 질문으로 묶는다.
SAME_QUESTION = 0.05


class Known(NamedTuple):
    """새가 정해진 측정 하나. 시각을 모르면 그날의 맨 앞으로 본다."""
    day: date
    at: time
    weight: float


def recent_weight(known: Sequence[Known], day: date, at: time) -> float | None:
    """그 순간보다 앞선 마지막 체중. 시간순으로 늘어놓은 `known`에서 찾는다.

    늦게 온 측정은 그 뒤에 잰 값이 아니라 그때의 체중과 비교한다.
    """
    i = bisect_right(known, (day, at, float("inf")))
    if i == 0 or known[i - 1].day < day - timedelta(days=RECENT_DAYS):
        return None
    return known[i - 1].weight


def guess_bird(weight: float, recent: Mapping[UUID, float | None]) -> UUID | None:
    """`recent`는 쉼터를 쓰는 새 모두의 최근 체중. 정할 수 없으면 None."""
    if not recent or None in recent.values():
        return None
    same = [bird for bird, usual in recent.items() if _gap(weight, usual) <= SAME_BIRD]
    if len(same) != 1:
        return None
    others = [usual for bird, usual in recent.items() if bird != same[0]]
    if any(_gap(weight, usual) <= CLEARLY_OTHER for usual in others):
        return None
    if any(_gap(weight, a + b) <= SAME_BIRD for a, b in combinations(others, 2)):
        return None
    return same[0]


def _gap(weight: float, usual: float) -> float:
    return abs(weight - usual) / usual


class _Reading(Protocol):
    shelter_id: UUID
    recorded_date: date
    weight: float


R = TypeVar("R", bound=_Reading)


def group_questions(readings: Collection[R]) -> list[list[R]]:
    """한 번에 물어볼 측정끼리 묶는다: 같은 쉼터, 같은 날, 비슷한 무게.

    새 한 마리가 온종일 드나들어도 질문은 하나다. 무게가 비슷한 두 마리가 섞일 수 있어서 앱은
    묶음 안의 값을 하나씩 고를 수 있게 한다.
    """
    groups: list[list[R]] = []
    for r in sorted(readings, key=lambda r: (str(r.shelter_id), r.recorded_date, r.weight)):
        first = groups[-1][0] if groups else None
        if (first and (first.shelter_id, first.recorded_date) == (r.shelter_id, r.recorded_date)
                and _gap(r.weight, first.weight) <= SAME_QUESTION):
            groups[-1].append(r)
        else:
            groups.append([r])
    return groups
