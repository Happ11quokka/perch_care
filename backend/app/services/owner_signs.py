"""이 대화에서 보호자의 말(owner_words)과 붙인 사진으로 알아들은 증상, 그래서 하면 안 되는 응급 안내.

새 앱의 답(consultation_answer)과 출시된 앱의 답(released_app_wording)이 함께 쓴다.
"""
from typing import NamedTuple

from app.schemas.consultation import AttachedPhoto
from app.services import first_aid, judgment_signs, owner_words


class Said(NamedTuple):
    """이 대화에서 보호자가 앞서 한 말. 답을 받지 못했어도 있다."""
    text: str
    photo: AttachedPhoto | None = None


class Heard(NamedTuple):
    signs: list[str]     # 이번 질문의 말과 붙인 사진에서. judgment_signs의 코드와 사진의 점
    limits: set[str]     # 이 대화에서 들은 모든 것에서
    urgent: bool
    maybe: bool          # 급하다고 알아듣지는 못했지만 증상의 낱말이나 사진의 점이 있다


def hear(now: Said, before: list[Said], names: list[str]) -> Heard:
    """보호자의 말과 사진에서 알아들은 것. 판단 카드가 꺼져 있어도 쓴다. 질문마다 한 번만 부른다.

    [before]는 이 대화에서 요 며칠 한 말, [names]는 연결된 새들의 이름. 앞에서 한 말은 누구의 이야기든 하면 안 되는
    안내에 언제나 더한다. 병원에 연락하라는 말은 이번에 새로 말한 증상이 있을 때만 같은 새의 앞선 증상과 합쳐서
    정한다. 그러지 않으면 그 뒤의 모든 답에 되풀이된다.
    """
    words, whose = owner_words.hear(now.text), _named(now, names)
    signs = words.now + _photo_signs(now)
    limited, same_bird = [*signs, *words.maybe], list(signs)
    for said in before:
        earlier = owner_words.hear(said.text)
        found = earlier.now + _photo_signs(said)
        limited += found + earlier.maybe
        if not _about_another(_named(said, names), whose):
            same_bird += found
    new = set(judgment_signs.signs_of(signs)) - {judgment_signs.AGAIN, judgment_signs.HOT}
    urgent = bool(new) and judgment_signs.level_of(same_bird) is judgment_signs.NOW
    return Heard(signs, first_aid.limits_of(limited), urgent, maybe=not urgent and bool(words.now or words.maybe or new))


def _photo_signs(said: Said) -> list[str]:
    return said.photo.signs if said.photo else []


def _named(said: Said, names: list[str]) -> set[str]:
    """[said]가 말한 새의 이름. 이름만으로 가릴 수 없으면 비운다."""
    if len(names) < 2 or any(len(name) < 2 or name in other for name in names for other in names if other is not name):
        return set()
    return {name for name in names if name in said.text} | (
        {said.photo.bird_name} & set(names) if said.photo else set())


def _about_another(before: set[str], now: set[str]) -> bool:
    """앞의 말과 이번 질문이 모두 새의 이름을 말했고 서로 다른 새인가. 하나라도 분명하지 않으면 같은 새로 본다."""
    return bool(before and now and not before & now)
