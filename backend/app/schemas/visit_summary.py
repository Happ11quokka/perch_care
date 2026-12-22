from datetime import date

from pydantic import BaseModel


class VisitWeightMeasurement(BaseModel):
    time: str | None  # "09:12". null = 시각 모름
    weight: float
    source: str  # manual, shelter


class VisitWeightDay(BaseModel):
    date: date
    weight: float  # 하루 대표값
    measurements: list[VisitWeightMeasurement]


class VisitPhotoCheck(BaseModel):
    date: date
    target: str
    lines: list[str]


class VisitMemo(BaseModel):
    date: date
    mood: str | None
    memo: str | None


class VisitSummary(BaseModel):
    """병원 방문 요약. 앱 화면과 공유 링크가 같은 내용을 보인다. 글은 요청한 언어로 되어 있다."""
    bird_name: str
    bird_facts: list[str]  # 종, 나이, 성별. 모르는 것은 모른다고 적는다
    start: date
    end: date
    weights: list[VisitWeightDay]        # 오래된 순
    photo_checks: list[VisitPhotoCheck]  # 최근 순
    memos: list[VisitMemo]               # 최근 순
