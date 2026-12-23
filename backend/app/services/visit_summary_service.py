"""병원 방문 요약. 앱 화면(JSON)과 공유 링크(HTML)가 여기서 같은 내용을 받는다.

수의사가 읽고 링크를 아는 사람은 누구나 열 수 있다. 그래서 보호자가 적은 것과 사진에서 보이는 점만
담는다. 보호자를 알 수 있는 것, AI가 쓴 글, 상태 등급, 건강 점수는 넣지 않는다.
"""
from collections import defaultdict
from datetime import date, datetime, time, timedelta, timezone
from uuid import UUID
from zoneinfo import ZoneInfo

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import joinedload

from app.models.ai_health_check import AiHealthCheck
from app.models.pet import Pet
from app.models.user import User
from app.models.weight_measurement import WeightMeasurement
from app.schemas.visit_summary import (
    VisitMemo, VisitPhotoCheck, VisitSummary, VisitWeightDay, VisitWeightMeasurement,
)
from app.services import breed_standard_service, daily_record_service, health_check_service, photo_signs, weight_service
from app.services.growth_stage import birth_window
from app.services.record_reminder_service import OLD_APP_TIMEZONE

LANGUAGES = ("ko", "en", "zh")
DAYS = 30

_TEXT = {
    "ko": {
        "species_unknown": "종 모름", "age_unknown": "나이 모름", "sex_unknown": "성별 모름",
        "male": "수컷", "female": "암컷",
        "born": "{birth}생 ({age})", "day": "생후 1일", "days": "생후 {n}일", "month": "1개월",
        "months": "{n}개월", "under_month": "1개월 미만", "year": "1살", "years": "{n}살",
        "about": "약 {age}", "years_up_to": "{n}살 이하",
        "years_between": "약 {low}~{high}살", "years_or_more": "{n}살 이상",
        "not_included": "AI가 쓴 글이라 내용은 넣지 않았어요",
        "photo": "사진", "full_body": "전체 모습", "eye": "눈", "beak": "부리", "feather": "깃털", "foot": "발",
        "droppings": "배설물",
        "mood": {"great": "쌩쌩해요", "good": "좋아요", "normal": "보통", "bad": "처져요", "sick": "없어요"},
    },
    "en": {
        "species_unknown": "Species unknown", "age_unknown": "Age unknown", "sex_unknown": "Sex unknown",
        "male": "Male", "female": "Female",
        "born": "Born {birth} ({age})", "day": "1 day old", "days": "{n} days old", "month": "1 month old",
        "months": "{n} months old", "under_month": "less than a month old", "year": "1 year old",
        "years": "{n} years old", "about": "About {age}", "years_up_to": "{n} or younger",
        "years_between": "About {low} to {high} years old", "years_or_more": "{n} years or older",
        "not_included": "Written by AI, so the details are left out",
        "photo": "Photo", "full_body": "Whole body", "eye": "Eye", "beak": "Beak", "feather": "Feathers",
        "foot": "Foot", "droppings": "Droppings",
        "mood": {"great": "Lively", "good": "Good", "normal": "Normal", "bad": "Low", "sick": "None"},
    },
    "zh": {
        "species_unknown": "品种未知", "age_unknown": "年龄未知", "sex_unknown": "性别未知",
        "male": "雄性", "female": "雌性",
        "born": "{birth} 出生（{age}）", "day": "1天", "days": "{n}天", "month": "1个月", "months": "{n}个月",
        "under_month": "不到1个月", "year": "1岁", "years": "{n}岁",
        "about": "约{age}", "years_up_to": "{n}岁以下",
        "years_between": "约{low}~{high}岁", "years_or_more": "{n}岁以上",
        "not_included": "内容由AI撰写，因此未列出",
        "photo": "照片", "full_body": "全身", "eye": "眼睛", "beak": "喙", "feather": "羽毛", "foot": "脚",
        "droppings": "粪便",
        "mood": {"great": "很有精神", "good": "不错", "normal": "一般", "bad": "低落", "sick": "没精神"},
    },
}


def language_of(accept_language: str | None, default: str = "en") -> str:
    """Accept-Language의 첫 언어. 지원하지 않으면 영어."""
    if not accept_language:
        return default
    language = accept_language.split(",")[0].split(";")[0].split("-")[0].strip().lower()
    return language if language in LANGUAGES else "en"


def period_until(until: date | None) -> tuple[date, date]:
    """기기의 오늘([until])까지 최근 30일. 기기 날짜가 크게 틀리면 서버 날짜를 쓴다."""
    today = datetime.now(timezone.utc).date()
    end = until if until and abs((until - today).days) <= 1 else today
    return end - timedelta(days=DAYS - 1), end


async def get_visit_summary(
    db: AsyncSession, pet_id: UUID, user_id: UUID, start: date, end: date, language: str
) -> VisitSummary | None:
    """[user_id]의 새가 아니거나 지워졌으면 None."""
    row = (await db.execute(
        select(Pet, User.timezone).join(User, User.id == Pet.user_id)
        .where(Pet.id == pet_id, Pet.user_id == user_id).options(joinedload(Pet.breed_standard))
    )).one_or_none()
    if row is None:
        return None
    pet, zone_name = row
    words = _TEXT[language]
    return VisitSummary(
        bird_name=pet.name,
        bird_facts=[_species(pet, language), _age(pet, end, words), _sex(pet, words)],
        start=start,
        end=end,
        weights=await _weights(db, pet_id, start, end),
        photo_checks=await photo_checks(db, pet_id, start, end, ZoneInfo(zone_name or OLD_APP_TIMEZONE), language),
        memos=await memos(db, pet_id, start, end, language),
    )


async def _weights(db: AsyncSession, pet_id: UUID, start: date, end: date) -> list[VisitWeightDay]:
    days = await weight_service.get_records_by_range(db, pet_id, start, end)
    result = await db.execute(
        select(WeightMeasurement).where(
            WeightMeasurement.pet_id == pet_id, WeightMeasurement.excluded_at.is_(None),
            WeightMeasurement.weight > 0,
            WeightMeasurement.recorded_date >= start, WeightMeasurement.recorded_date <= end,
        ).order_by(WeightMeasurement.measured_time.asc().nulls_first(), WeightMeasurement.created_at)
    )
    measured = defaultdict(list)
    for m in result.scalars():
        measured[m.recorded_date].append(VisitWeightMeasurement(
            time=m.measured_time.strftime("%H:%M") if m.measured_time else None, weight=m.weight, source=m.source))
    return [VisitWeightDay(date=d.recorded_date, weight=d.weight, measurements=measured[d.recorded_date])
            for d in days if d.weight > 0]


async def photo_checks(
    db: AsyncSession, pet_id: UUID, start: date, end: date, zone: ZoneInfo, language: str
) -> list[VisitPhotoCheck]:
    """사진마다 부위와 보이는 점. 최근 순. 기록 내보내기도 쓴다."""
    checks = await health_check_service.get_checks_by_date_range(
        db, pet_id, datetime.combine(start, time.min, zone), datetime.combine(end, time.max, zone))
    words = _TEXT[language]
    shown = []
    for check in checks:
        # 먹이 사진은 새를 본 것이 아니고, error는 결과를 받지 못한 기록이다.
        if check.check_type == "food" or check.status == "error":
            continue
        target = _target(check)
        shown.append(VisitPhotoCheck(
            date=check.checked_at.astimezone(zone).date(),
            target=words[target or "photo"],
            lines=_observed(check, language) or [words["not_included"]],
        ))
    return shown


def _target(check: AiHealthCheck) -> str | None:
    result = check.result or {}
    known = (value for value in (result.get("target"), result.get("part"), check.check_type)
             if value in photo_signs.TARGETS)
    return next(known, None)


def _observed(check: AiHealthCheck, language: str) -> list[str]:
    """photo_signs에 정해 둔 문장만 쓴다. 의료 문구 스위치가 켜져 있어도 같다. 없으면 빈 목록이다."""
    result = check.result or {}
    if result.get("wording") == "observed" and "target" not in result:
        return [photo_signs.NOT_SEEN[language]]
    seen = photo_signs.codes_of(result)
    return photo_signs.observations(*seen, language) if seen else []


def energy_name(mood: str, language: str) -> str:
    return _TEXT[language]["mood"][mood]


async def memos(db: AsyncSession, pet_id: UUID, start: date, end: date, language: str) -> list[VisitMemo]:
    """기운이나 메모가 있는 날. 최근 순. 기록 내보내기도 쓴다."""
    moods = _TEXT[language]["mood"]
    days = await daily_record_service.get_records_by_range(db, pet_id, start, end)
    found = [VisitMemo(date=d.recorded_date, mood=moods.get(d.mood), memo=(d.notes or "").strip() or None)
             for d in reversed(days)]
    return [m for m in found if m.mood or m.memo]


# ── 새 정보 ──────────────────────────────────────────────────────────

def _species(pet: Pet, language: str) -> str:
    if pet.breed_standard:
        return breed_standard_service._get_localized_name(pet.breed_standard, language)
    if pet.breed:
        return pet.breed
    # 종을 모르면 "bird"로 저장된다.
    return pet.species if pet.species and pet.species != "bird" else _TEXT[language]["species_unknown"]


def _sex(pet: Pet, words: dict) -> str:
    return words[pet.gender] if pet.gender in ("male", "female") else words["sex_unknown"]


def _age(pet: Pet, on: date, words: dict) -> str:
    """앱의 `bird_age_text.dart`와 같은 규칙이다. 아는 만큼만, 가장 어린 쪽으로 센다."""
    window = birth_window(pet)
    if window is None:
        return words["age_unknown"]
    earliest, latest = window
    months = _months(latest, on)
    years = _count(words, "year", months // 12)
    if pet.birth_precision == "approximate":
        low = months // 12
        if earliest is None:
            return words["years_or_more"].format(n=low)
        high = _months(earliest, on) // 12
        if low == high:
            return words["about"].format(age=years)
        return words["years_between" if low else "years_up_to"].format(low=low, high=high, n=high)

    days = max((on - latest).days, 0)
    if pet.birth_precision != "month" and days < 100:
        age = _count(words, "day", days)
    elif months == 0:
        age = words["under_month"]
    else:
        age = _count(words, "month", months) if months < 12 else years
    birth = earliest.strftime("%Y-%m") if pet.birth_precision == "month" else earliest
    return words["born"].format(birth=birth, age=age)


def _count(words: dict, unit: str, n: int) -> str:
    return words[unit] if n == 1 else words[f"{unit}s"].format(n=n)


def _months(since: date, on: date) -> int:
    return max((on.year - since.year) * 12 + on.month - since.month - (on.day < since.day), 0)
