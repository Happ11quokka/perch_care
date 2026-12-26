"""기록 내보내기. 새 한 마리의 하루가 한 줄이다.

체중은 하루 대표값, 사료는 그날 먹은 양의 합이다. 값이 없거나 먹은 양을 모르면 0이 아니라 빈칸이다.
사진 확인 결과는 방문 요약과 같은 글을 쓴다. AI가 쓴 글과 등급은 넣지 않는다.
"""
import asyncio
import csv
import io
import math
import re
from collections import defaultdict
from dataclasses import dataclass
from datetime import date
from zoneinfo import ZoneInfo

import xlsxwriter
from fastapi import HTTPException, status
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.limiter import KeyLimit
from app.models.pet import Pet
from app.models.user import User
from app.schemas.record_export import RecordExportRequest
from app.services import food_record_service, visit_summary_service, weight_service
from app.services.record_reminder_service import OLD_APP_TIMEZONE

MAX_ROWS = 20_000  # 네 마리를 매일 13년 기록한 만큼
_limit = KeyLimit("record-export", "6/minute;60/day")

# "전체"의 양 끝. 엑셀의 날짜는 1900년부터다.
_FIRST, _LAST = date(1900, 1, 1), date(2999, 12, 31)

_TEXT = {
    "ko": {
        "sheet": "기록", "notes": "안내",
        "headers": ("날짜", "새 이름", "체중(g)", "사료(g)", "기운", "메모", "사진 확인 결과"),
        "row": "새 한 마리의 하루가 한 줄이에요. 빈칸은 기록이 없거나 양을 모르는 날이에요.",
        "weight": "체중을 여러 번 잰 날은 직접 잰 값 중 마지막 값이에요. "
                  "직접 잰 값이 없으면 체중계가 자동으로 잰 첫 값이에요.",
        "food": "사료는 그날 먹은 양을 모두 더한 값이에요.",
        "photo": "사진 확인 결과는 AI가 사진 한 장만 보고 적은 내용이에요. 진단이 아니에요.",
    },
    "en": {
        "sheet": "Records", "notes": "Notes",
        "headers": ("Date", "Bird", "Weight (g)", "Food (g)", "Energy", "Note", "Photo check"),
        "row": "Each row is one day for one bird. A blank cell means there is no record or the amount is unknown.",
        "weight": "On days with several weights, this is the last one measured by hand. "
                  "If there is none, it is the first one the scale took automatically.",
        "food": "Food is the total amount eaten that day.",
        "photo": "AI wrote each photo check from one photo only. It is not a diagnosis.",
    },
    "zh": {
        "sheet": "记录", "notes": "说明",
        "headers": ("日期", "鸟的名字", "体重(g)", "食物(g)", "精神", "备注", "照片查看结果"),
        "row": "每只鸟每天一行。空白表示没有记录或不知道食量。",
        "weight": "一天测量多次时，显示最后一次手动测量的数值。没有手动测量时，显示体重秤自动测量的第一个数值。",
        "food": "食物是当天吃的总量。",
        "photo": "照片查看结果由 AI 仅根据一张照片写成，不是诊断。",
    },
}


@dataclass
class _Row:
    day: date
    bird: str
    weight: float | None = None
    food: float | None = None
    mood: str | None = None
    memo: str | None = None
    photo: str | None = None


# 열의 순서. 뒤의 값은 그 열을 넣는 항목이고, 날짜와 이름은 언제나 있다.
_COLUMNS = (("day", None), ("bird", None), ("weight", "weight"), ("food", "food"),
            ("mood", "memo"), ("memo", "memo"), ("photo", "photo"))
_WIDTHS = {"day": 12, "bird": 14, "weight": 10, "food": 10, "mood": 12, "memo": 40, "photo": 50}


async def export(db: AsyncSession, user: User, request: RecordExportRequest, language: str) -> bytes | None:
    """파일 내용. 고른 조건에 기록이 없으면 None."""
    pets = await _own_pets(db, user, request)
    # 한 사용자가 한 번에 하나만 만든다. 트랜잭션이 끝나면 풀린다.
    if not await db.scalar(select(func.pg_try_advisory_xact_lock(
            func.hashtextextended(f"record-export:{user.id}", 0)))):
        raise HTTPException(status.HTTP_429_TOO_MANY_REQUESTS, "Another export is in progress")
    _limit.hit(str(user.id))

    zone = ZoneInfo(user.timezone or OLD_APP_TIMEZONE)
    rows = []
    for pet in pets:
        rows += await _rows(db, pet, request, zone, language)
        if len(rows) > MAX_ROWS:
            raise HTTPException(status.HTTP_413_REQUEST_ENTITY_TOO_LARGE, "Too many records to export at once")
    if not rows:
        return None
    rows.sort(key=lambda row: row.day)  # 같은 날은 고른 새의 순서
    columns = [i for i, (_, item) in enumerate(_COLUMNS) if item is None or item in request.items]
    write = _xlsx if request.format == "xlsx" else _csv
    # 줄이 많으면 몇 초 걸려서 다른 요청을 막지 않게 따로 돌린다.
    return await asyncio.to_thread(write, rows, columns, request.items, _TEXT[language])


async def _own_pets(db: AsyncSession, user: User, request: RecordExportRequest) -> list[Pet]:
    """고른 순서대로. 하나라도 이 사용자의 새가 아니면 404."""
    ids = list(dict.fromkeys(request.pet_ids))
    found = {pet.id: pet for pet in await db.scalars(select(Pet).where(Pet.id.in_(ids), Pet.user_id == user.id))}
    if len(found) != len(ids):
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Pet not found")
    return [found[pet_id] for pet_id in ids]


async def _rows(
    db: AsyncSession, pet: Pet, request: RecordExportRequest, zone: ZoneInfo, language: str
) -> list[_Row]:
    start, end = max(request.start or _FIRST, _FIRST), min(request.end or _LAST, _LAST)
    name = _clean(pet.name)
    days: dict[date, _Row] = {}

    def on(day: date) -> _Row:
        return days.setdefault(day, _Row(day, name))

    if "weight" in request.items:
        for record in await weight_service.get_records_by_range(db, pet.id, start, end):
            if record.weight > 0 and (weight := _number(record.weight)) is not None:
                on(record.recorded_date).weight = weight
    if "food" in request.items:
        for day, grams in (await food_record_service.eaten_by_day(db, pet.id, start, end)).items():
            if (eaten := _number(grams)) is not None:
                on(day).food = eaten
    if "memo" in request.items:
        for memo in await visit_summary_service.memos(db, pet.id, start, end, language):
            on(memo.date).mood = memo.mood
            on(memo.date).memo = _clean(memo.memo or "") or None
    if "photo" in request.items:
        photos = defaultdict(list)
        for check in await visit_summary_service.photo_checks(db, pet.id, start, end, zone, language):
            photos[check.date].insert(0, f"{check.target}: {', '.join(check.lines)}")
        for day, lines in photos.items():
            on(day).photo = "\n".join(lines)
    return list(days.values())


def _number(value: float) -> float | None:
    return round(value, 2) if math.isfinite(value) else None


# ── 사용자가 쓴 글 ─────────────────────────────────────────────────────

# 줄바꿈과 탭이 아닌 제어 문자, XML에 쓸 수 없는 글자.
_UNPRINTABLE = re.compile("[\x00-\x08\x0b-\x1f\x7f\ufffe\uffff]")
# 표 계산 프로그램이 수식의 시작으로 읽는 글자. 한국어·중국어 엑셀은 전각 글자도 바꿔 읽는다.
_FORMULA_START = tuple("=+-@\t\r＝＋－＠")
# 부호로 시작해도 수식일 수 없는 글: "-", "-3g", "+2g 늘었어요". 괄호나 연산자가 있으면 해당하지 않는다.
_SIGNED_TEXT = re.compile(r"[-+](\s*\d[\w\s.,%~?!]*)?")


def _clean(text: str) -> str:
    """앞뒤 빈칸과 보이지 않는 제어 문자를 뺀다. 남은 글은 그대로다."""
    text = text.replace("\r\n", "\n").replace("\r", "\n")
    return _UNPRINTABLE.sub("", text).strip()


def _csv_text(text: str) -> str:
    """CSV에는 글이라는 표시가 없어서 수식으로 읽힐 글 앞에 작은따옴표를 붙인다."""
    if text.startswith(_FORMULA_START) and not _SIGNED_TEXT.fullmatch(text):
        return "'" + text
    return text


# ── 파일 ─────────────────────────────────────────────────────────────

def _csv(rows: list[_Row], columns: list[int], items: list[str], words: dict) -> bytes:
    out = io.StringIO()
    writer = csv.writer(out, lineterminator="\r\n")
    writer.writerow(words["headers"][i] for i in columns)
    for row in rows:
        values = (getattr(row, _COLUMNS[i][0]) for i in columns)
        writer.writerow(_csv_text(v) if isinstance(v, str) else v for v in values)
    # BOM이 있어야 윈도우 엑셀이 UTF-8로 읽는다. 날짜(2026-12-09)는 어느 지역 설정에서도 같은 날로 읽힌다.
    return out.getvalue().encode("utf-8-sig")


def _xlsx(rows: list[_Row], columns: list[int], items: list[str], words: dict) -> bytes:
    out = io.BytesIO()
    # in_memory: 서버 디스크에 임시 파일을 만들지 않는다.
    with xlsxwriter.Workbook(out, {"in_memory": True}) as book:
        header = book.add_format({"bold": True})
        day = book.add_format({"num_format": "yyyy-mm-dd", "valign": "top", "align": "left"})
        grams = book.add_format({"num_format": "0.0#", "valign": "top"})
        text = book.add_format({"text_wrap": True, "valign": "top"})
        # 글로 저장한 칸은 수식으로 실행되지 않는다. 이 표시는 엑셀에서 그 칸을 고쳐도 글로 남게 한다.
        kept_text = book.add_format({"text_wrap": True, "valign": "top", "quote_prefix": True})

        sheet = book.add_worksheet(words["sheet"])
        sheet.freeze_panes(1, 0)
        for x, i in enumerate(columns):
            name = _COLUMNS[i][0]
            sheet.set_column(x, x, _WIDTHS[name])
            sheet.write_string(0, x, words["headers"][i], header)
            for y, row in enumerate(rows, start=1):
                value = getattr(row, name)
                if isinstance(value, str):
                    sheet.write_string(y, x, value, kept_text if value.startswith(_FORMULA_START) else text)
                elif isinstance(value, date):
                    sheet.write_datetime(y, x, value, day)
                elif value is not None:
                    sheet.write_number(y, x, value, grams)

        notes = book.add_worksheet(words["notes"])
        notes.set_column(0, 0, 90)
        for y, key in enumerate(["row", *(k for k in ("weight", "food", "photo") if k in items)]):
            notes.write_string(y, 0, words[key], text)
    return out.getvalue()
