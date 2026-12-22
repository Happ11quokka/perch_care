from datetime import date
from typing import Annotated, Literal

from pydantic import AfterValidator, BaseModel, StringConstraints

REQUIRED_TERMS = {"terms", "privacy"}


def _iso_date(value: str) -> str:
    if date.fromisoformat(value).isoformat() != value:
        raise ValueError("Version must be YYYY-MM-DD")
    return value


# 앱이 보여 주는 글의 시행일: "2026-03-07"
TermsVersion = Annotated[str, AfterValidator(_iso_date)]


class Agreement(BaseModel):
    kind: Literal["terms", "privacy", "marketing"]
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
    # terms, nickname, bird, weight, reminder. null이면 첫 사용 흐름이 없거나 끝났다.
    next_step: str | None
