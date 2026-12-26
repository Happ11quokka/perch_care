from datetime import date
from typing import Annotated, Literal

from pydantic import AfterValidator, BaseModel, StringConstraints

# age_14는 읽을 글이 없는 확인("만 14세 이상이에요")이고 버전은 함께 보여 준 약관의 것이다.
REQUIRED_TERMS = {"age_14", "terms", "privacy"}


def _iso_date(value: str) -> str:
    if date.fromisoformat(value).isoformat() != value:
        raise ValueError("Version must be YYYY-MM-DD")
    return value


# 앱이 보여 주는 글의 시행일: "2026-03-07"
TermsVersion = Annotated[str, AfterValidator(_iso_date)]


class Agreement(BaseModel):
    kind: Literal["age_14", "terms", "privacy", "marketing"]
    version: TermsVersion
    agreed: bool


def _complete(agreements: list[Agreement]) -> list[Agreement]:
    kinds = [a.kind for a in agreements]
    if len(kinds) != len(set(kinds)):
        raise ValueError("Each document may appear only once")
    if not REQUIRED_TERMS <= {a.kind for a in agreements if a.agreed}:
        raise ValueError("Required terms must be agreed")
    return agreements


Agreements = Annotated[list[Agreement], AfterValidator(_complete)]


class TermsRequest(BaseModel):
    agreements: Agreements


class NicknameRequest(BaseModel):
    nickname: Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=50)]


class FirstUseResponse(BaseModel):
    # terms, nickname, bird, weight, reminder. 바뀐 약관에 다시 동의해야 하면 reagree. null이면 할 것이 없다.
    next_step: str | None
