"""판단 카드가 말할 수 있는 것의 전부: 단계와 그 이름, 어떤 징후가 어느 단계인지.

수의사 검토(#47) 전이라 `Feature.JUDGMENT_CARD`는 꺼져 있다. 꺼져 있으면 이 파일의 어떤 것도 AI에 보내지
않고 앱에도 보내지 않는다. 켜면 AI는 아래 코드만 고른다. 단계와 글은 AI가 아니라 이 표가 정하고,
읽을 때마다 새로 계산하므로 표를 고치면 지난 대화의 카드도 바뀐다.

"괜찮다"는 단계는 없다. 맞는 징후가 없으면 카드도 없다.
"""
from typing import NamedTuple

from app.schemas.consultation import Judgment
from app.services import photo_signs


class Level(NamedTuple):
    key: str  # 앱이 색을 고르는 이름
    ko: str
    en: str
    zh: str


# 가벼운 것부터. 카드의 막대는 이 순서의 칸 수다. TODO(#47): 이름과 단계 수
WATCH = Level("watch", "지켜보기", "Keep watching", "继续观察")
TODAY = Level("today", "오늘 안에 병원", "See a vet today", "今天去医院")
NOW = Level("now", "지금 병원", "See a vet now", "现在就去医院")
_LEVELS = (WATCH, TODAY, NOW)


class Sign(NamedTuple):
    level: Level
    description: str  # AI에 보내는 설명


# TODO(#47): 어떤 징후가 있고 어느 단계인지. 지금 값은 디자인의 예시와 응급 안내를 옮긴 것이다.
SIGNS: dict[str, Sign] = {
    "breathing": Sign(NOW, "trouble breathing: open beak, tail pumping, noisy or hard breathing"),
    "bleeding": Sign(NOW, "bleeding"),
    "seizure": Sign(NOW, "a seizure, collapse, or not responding"),
    "on_floor": Sign(NOW, "sitting on the cage floor or unable to perch"),
    "injury": Sign(NOW, "a burn, a bite, a fall or another injury"),
    "poison": Sign(NOW, "contact with fumes or poison, or eating something harmful"),
    "eating_less": Sign(TODAY, "eating less than usual or not eating"),
    "low_energy": Sign(TODAY, "sleepier or less active than usual"),
    "vomiting": Sign(TODAY, "vomiting"),
    "sneezing": Sign(TODAY, "repeated sneezing or a runny nose"),
    "droppings_color": Sign(TODAY, "droppings of an unusual color"),
    "droppings_loose": Sign(WATCH, "loose or watery droppings"),
    "plucking": Sign(WATCH, "plucking or losing feathers"),
}

# 사진에서 고른 점(photo_signs)의 표시가 어느 단계인지. NEUTRAL은 카드를 만들지 않는다. TODO(#47)
_PHOTO_LEVELS = {photo_signs.WATCH: WATCH, photo_signs.ASK_VET: TODAY}
_PHOTO_SIGNS = {code: sign for signs in photo_signs.SIGNS.values() for code, sign in signs.items()}


def card(signs: list[str], language: str) -> Judgment | None:
    """[signs]는 AI가 고른 징후와 사진에서 고른 점. 가장 급한 단계를 보인다."""
    levels = [SIGNS[code].level for code in signs if code in SIGNS]
    levels += [level for code in signs
               if code in _PHOTO_SIGNS and (level := _PHOTO_LEVELS.get(_PHOTO_SIGNS[code].level))]
    if not levels:
        return None
    step = max(_LEVELS.index(level) for level in levels)
    level = _LEVELS[step]
    return Judgment(level=level.key, step=step + 1, steps=len(_LEVELS), title=getattr(level, language))
