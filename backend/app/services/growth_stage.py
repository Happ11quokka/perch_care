"""나이로 성장 단계를 정한다.

나이는 계속 늘어나므로 계산한 단계를 저장하지 않고 읽을 때마다 구한다.
`pets.growth_stage`에는 출시된 앱에서 보호자가 직접 고른 값만 있다.
"""
from calendar import monthrange
from datetime import date
from typing import NamedTuple

RAPID_GROWTH = "rapid_growth"  # 이유 전
POST_GROWTH = "post_growth"    # 이유 뒤 ~ 성체 전
ADULT = "adult"


class StageAges(NamedTuple):
    weaning_days: int   # 이 날수가 지나면 급성장기가 끝난다
    adult_months: int   # 이 개월 수가 지나면 성체로 본다


# TODO(#47): 수의사 검토 전 값이다. 성장 단계 기준은 이 표만 고치면 바뀐다.
# - weaning_days: 아래 두 자료 중 늦은 쪽
#   https://www.unusualpetvets.com.au/hand-rearing-companion-birds (2026-12-23 확인), knowledge/species/*
#   카이크는 이유 시기 자료가 없어 몸집이 비슷한 세네갈앵무 값을 쓴다.
#   보호자가 "이유 중"을 표시하면 그것이 이 표보다 우선한다(health_state_service).
# - adult_months: 체중이 성체 수준이 된 나이다. 성성숙 나이로 잡으면 그때까지 살이 찌는 것을 자라는 것으로 본다.
#   왕관앵무까지의 소형은 6개월, 그보다 큰 새는 12개월을 넘기지 않는다. 이 두 값은 읽은 자료에 없는 제품의 결정이다.
STAGE_AGES: dict[str, StageAges] = {  # 키는 breed_standards.breed_name_en
    "Budgerigar": StageAges(42, 6),
    "Bourke's Parakeet": StageAges(56, 6),
    "Lineolated Parakeet": StageAges(56, 6),
    "Lovebird": StageAges(56, 6),
    "Cockatiel": StageAges(70, 6),
    "Monk Parakeet": StageAges(60, 12),
    "Green-cheeked Conure": StageAges(75, 12),
    "Sun Conure": StageAges(75, 12),
    "Indian Ringneck": StageAges(90, 12),
    "Senegal Parrot": StageAges(98, 12),
    "Caique": StageAges(98, 12),
    "Alexandrine Parakeet": StageAges(100, 12),
    "Eclectus": StageAges(90, 12),
    "African Grey": StageAges(120, 12),
}
# 이 나이부터는 종을 몰라도 자라는 새로 보지 않는다.
OLDEST_ADULT_MONTHS = max(ages.adult_months for ages in STAGE_AGES.values())

# 기존 건강 점수와 출시된 앱의 AI가 쓰는 성체 나이. 이미 있는 새의 점수가 바뀌지 않게 그대로 둔다. 고치지 않는다.
_RELEASED_AGES: dict[str, StageAges] = STAGE_AGES | {
    "Bourke's Parakeet": StageAges(56, 8),
    "Lineolated Parakeet": StageAges(56, 12),
    "Lovebird": StageAges(56, 10),
    "Cockatiel": StageAges(70, 9),
    "Sun Conure": StageAges(75, 24),
    "Senegal Parrot": StageAges(98, 24),
    "Caique": StageAges(98, 24),
    "Alexandrine Parakeet": StageAges(100, 24),
    "Eclectus": StageAges(90, 24),
    "African Grey": StageAges(120, 36),
}
_RELEASED_UNKNOWN_SPECIES = StageAges(120, 12)


def birth_window(pet) -> tuple[date | None, date] | None:
    """태어났을 수 있는 가장 이른 날과 늦은 날. 이른 쪽을 모르면 None. 생일을 모르면 None."""
    if pet.birth_precision == "approximate":
        return pet.birth_date_earliest, pet.birth_date_latest
    if pet.birth_date is None:
        return None
    if pet.birth_precision == "month":
        first = pet.birth_date.replace(day=1)
        return first, first.replace(day=monthrange(first.year, first.month)[1])
    return pet.birth_date, pet.birth_date


def _ages_of(pet, table: dict[str, StageAges]) -> StageAges | None:
    """`pet.breed_standard`를 미리 불러와야 한다. 종을 모르거나 표에 없으면 None."""
    return table.get(pet.breed_standard.breed_name_en) if pet.breed_standard else None


def _stage_by_age(pet, ages: StageAges | None, on: date) -> str | None:
    """생일로 계산한 단계. 나이나 종을 모르면 None.

    나이가 대략적이라 두 단계에 걸치면 단정하지 않고 가운데 단계로 둔다.
    """
    window = birth_window(pet)
    if window is None or ages is None:
        return None
    earliest, latest = window
    if _stage_if_born(latest, ages, on) == ADULT:
        return ADULT
    if earliest is not None and _stage_if_born(earliest, ages, on) == RAPID_GROWTH:
        return RAPID_GROWTH
    return POST_GROWTH


def current_stage(pet, on: date) -> str | None:
    """새 화면과 건강 모델이 쓰는 단계. 나이를 알면 나이로, 모르면 보호자가 고른 값.

    나이를 알아도 종을 모르면 단계를 말하지 않는다. 이유하는 나이와 다 자라는 나이가 종마다 다르다.
    """
    if birth_window(pet) is None:
        return pet.growth_stage
    return _stage_by_age(pet, _ages_of(pet, STAGE_AGES), on)


def may_be_growing(pet, on: date) -> bool:
    """단계는 모르지만 아직 자라는 중일 수 있는 나이인지."""
    window = birth_window(pet)
    return window is not None and window[1] > _months_before(on, OLDEST_ADULT_MONTHS)


def released_app_stage(pet, on: date) -> str | None:
    """기존 건강 점수가 쓰는 단계. 이미 있던 새의 점수가 바뀌지 않게 저장된 값을 먼저 쓰고,
    새 앱에서 생일을 넣은 새만 나이로 계산한다."""
    if pet.growth_stage or pet.birth_precision is None:
        return pet.growth_stage
    return _stage_by_age(pet, _ages_of(pet, _RELEASED_AGES) or _RELEASED_UNKNOWN_SPECIES, on)


def _stage_if_born(birth: date, ages: StageAges, on: date) -> str:
    if (on - birth).days < ages.weaning_days:
        return RAPID_GROWTH
    return POST_GROWTH if birth > _months_before(on, ages.adult_months) else ADULT


def _months_before(day: date, months: int) -> date:
    year, month = divmod(day.year * 12 + day.month - 1 - months, 12)
    return date(year, month + 1, min(day.day, monthrange(year, month + 1)[1]))
