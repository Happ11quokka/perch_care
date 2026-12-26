"""다른 사용자에게 보여 줄 이름. 닉네임은 아무 글이나 들어올 수 있어 그대로 내보내지 않는다."""
import unicodedata

_JOINER = "\u200d"  # 가족 그림문자처럼 여럿을 하나로 잇는다
_BLANK_LETTERS = set("\u115f\u1160\u3164\uffa0\u2800")  # 글자로 분류되지만 보이지 않는다
_MAX_MARKS = 3  # 한 글자에 겹치는 부호. 더 많으면 위아래 줄을 덮는다


def display_name(nickname: str | None, limit: int = 50) -> str | None:
    """줄바꿈, 글 방향을 뒤집는 문자, 보이지 않는 글자를 빼고 줄인다. 남는 것이 없으면 None."""
    kept, marks = [], 0
    for char in nickname or "":
        category = unicodedata.category(char)
        marks = marks + 1 if category in ("Mn", "Me") else 0
        if category[0] == "Z" or category == "Cc":
            kept.append(" ")
        elif marks <= _MAX_MARKS and char not in _BLANK_LETTERS and (
            char == _JOINER or category not in ("Cf", "Cs", "Co")
        ):
            kept.append(char)
    name = " ".join("".join(kept).split())
    if not any(unicodedata.category(char)[0] in "LNPS" for char in name):
        return None
    return name if len(name) <= limit else name[:limit - 1].rstrip(_JOINER + " ") + "…"
