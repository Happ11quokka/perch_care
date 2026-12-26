"""조류 진료 병원 목록. 초안 등록, 운영자 수정과 변경 내역, 앱에 보낼 목록."""
import csv
import json
import re
from datetime import date, datetime, timedelta
from functools import cache
from pathlib import Path
from uuid import UUID

from fastapi import HTTPException, status
from sqlalchemy import func, select, text
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.hospital import HolidayOverride, Hospital, HospitalChange, HospitalReport
from app.schemas.hospital import (
    AdminHospitalResponse,
    AdminReportResponse,
    HolidayResponse,
    HospitalCreate,
    HospitalListResponse,
    HospitalResponse,
    HospitalUpdate,
    ImportResult,
    Region,
    RegionCount,
    ReportCreate,
    WeekHours,
    country_of,
)
from app.services.opening_hours import KST, HolidayCalendar, open_status

DATA = Path(__file__).resolve().parents[1] / "data" / "hospitals"
SOURCE_CHECKED_ON = date(2026, 12, 23)  # 초안 조사일

REGIONS = {
    "서울": Region.SEOUL, "경기": Region.GYEONGGI, "인천": Region.INCHEON, "강원": Region.GANGWON,
    "충북": Region.CHUNGBUK, "충남": Region.CHUNGNAM, "대전": Region.DAEJEON, "세종": Region.SEJONG,
    "전북": Region.JEONBUK, "전남": Region.JEONNAM, "광주": Region.GWANGJU, "경북": Region.GYEONGBUK,
    "경남": Region.GYEONGNAM, "대구": Region.DAEGU, "울산": Region.ULSAN, "부산": Region.BUSAN, "제주": Region.JEJU,
    "미상": None,
}
OVERSEAS_CHECKED_ON = date(2026, 12, 24)
# 국가번호 없이 적으면 안 된다. 베이징의 010은 한국에서 누르면 한국 휴대폰으로 걸린다.
DIAL_CODES = {"CN": "+86", "HK": "+852", "TW": "+886"}
EVIDENCE_LEVELS = {"공식 페이지": "official_page", "앵가 대면 확인": "source_visit", "목록만": "listed"}

# 앱에 보여 줄 출처. 앵가는 CC BY 4.0이라 이름, 링크, 라이선스, 수정 사실을 적어야 한다.
ATTRIBUTIONS = {
    "aengga": dict(name="앵가(Aengga)", url="https://aengga.org/data/", license="CC BY 4.0",
                   license_url="https://creativecommons.org/licenses/by/4.0/", modified=True),
    "seoul_open_data": dict(name="서울특별시 동물병원 인허가 정보", url="https://data.seoul.go.kr/dataList/OA-16007/S/1/datasetView.do",
                            license="이용허락범위 제한 없음", license_url=None, modified=True),
    "national_agents": dict(name="전국동물등록대행기관표준데이터", url="https://www.data.go.kr/data/15155659/standard.do",
                            license="공공데이터포털 이용정책", license_url="https://www.data.go.kr/ugs/selectPortalPolicyView.do",
                            modified=False),
    "national_permits": dict(name="행정안전부 동물병원 인허가 정보", url="https://www.data.go.kr/data/15045050/fileData.do",
                             license="이용허락범위 제한 없음", license_url=None, modified=True),
}

# 주소와 좌표는 한 묶음이다. 하나를 운영자가 고치면 재등록이 나머지를 옛 주소 기준으로 되돌리지 않게 함께 지킨다.
LOCATION = {"address", "latitude", "longitude", "coordinate_source"}
# 전화번호와 그 출처, 날짜도 한 묶음이다.
PHONE = {"phone", "phone_source", "phone_as_of"}
# 병원 공식 채널에서 옮겼거나 운영자가 확인한 번호. 나머지(공공 자료)는 '확인 안 됨'이다.
CONFIRMED_PHONE_SOURCES = {"official_channel", "operator"}


# 야간 조류 진료를 전화로 확인한 뒤 응급 필터에 두는 기간. 지나면 다시 전화해 확인일을 고칠 때까지 빠진다.
NIGHT_CARE_VALID_FOR = timedelta(days=180)
# 병원 정보를 확인한 것으로 보여 주는 기간. 지나면 앱이 "확인한 지 오래됐어요 · 전화로 확인하세요"라고 한다.
# 앱은 두 기간을 응답의 *_until 날짜로 받으므로 여기만 고치면 된다.
VERIFIED_FOR = timedelta(days=180)

REPORTS_PER_DAY = 10  # 한 사람이 24시간 동안 보낼 수 있는 틀린 정보 신고


def now() -> datetime:
    return datetime.now(KST)


def _invalid(message: str) -> HTTPException:
    return HTTPException(status_code=status.HTTP_422_UNPROCESSABLE_ENTITY, detail=message)


def _json(value):
    return value.isoformat() if isinstance(value, date) else value


def _apply(hospital: Hospital, values: dict) -> dict:
    """달라진 값만 넣고 {항목: {before, after}}를 돌려준다."""
    changes = {}
    for field, value in values.items():
        before = getattr(hospital, field)
        if before != value:
            changes[field] = {"before": _json(before), "after": _json(value)}
            setattr(hospital, field, value)
    return changes


# ── 등록 ─────────────────────────────────────────────────────────────

def _read_matches(name: str) -> dict[str, dict]:
    with (DATA / name).open(encoding="utf-8") as f:
        return {r["id"]: r for r in csv.DictReader(f)}


def _draft_phone(draft: dict, listed: dict | None) -> dict:
    """공식 채널의 번호를 먼저 쓰고, 없으면 공공 자료의 번호를 쓴다."""
    if draft["phone"]:
        return dict(phone=draft["phone"], phone_source="official_channel", phone_as_of=SOURCE_CHECKED_ON)
    if listed and listed["address"] == draft["address"]:
        return dict(phone=listed["phone"], phone_source=listed["source"], phone_as_of=date.fromisoformat(listed["as_of"]))
    return dict(phone=None, phone_source=None, phone_as_of=None)


def _read_draft() -> dict[str, dict]:
    coordinates, phones = _read_matches("coordinates.csv"), _read_matches("phones.csv")
    opening = json.loads((DATA / "hours.json").read_text(encoding="utf-8"))
    draft = {}
    with (DATA / "hospitals-draft.csv").open(encoding="utf-8-sig") as f:
        for row in csv.DictReader(f):
            r = {k: v.strip() or None for k, v in row.items()}
            if r["id"] in draft:
                raise ValueError(f"초안에 같은 id가 두 번 있습니다: {r['id']}")
            point = coordinates.get(r["id"])
            if point and point["address"] != r["address"]:
                point = None  # 주소가 바뀌었으면 옛 주소의 좌표를 쓰지 않는다
            week = opening.get(r["id"], {})
            if week.get("source_text") != r["hours"]:
                week = {}  # 원문이 바뀌었으면 옛 원문을 옮긴 시간을 쓰지 않는다
            draft[r["id"]] = dict(
                name=r["name"],
                region=REGIONS[r["region"]],
                address=r["address"],
                latitude=float(point["latitude"]) if point else None,
                longitude=float(point["longitude"]) if point else None,
                coordinate_source=point["source"] if point else None,
                **_draft_phone(r, phones.get(r["id"])),
                hours=_dump_week(week.get("hours")),
                bird_hours=_dump_week(week.get("bird_hours")),
                hours_text=r["hours"],
                open_24h=week.get("open_24h"),
                # 원본 목록의 야간 표시와 병원의 응급 안내는 참고로만 남긴다. night_bird_care는 전화로 확인해야 바뀐다.
                listed_after_hours=r["after_hours_in_list"] == "Y",
                night_bird_care_note=r["bird_emergency"],
                evidence_level=EVIDENCE_LEVELS[r["evidence_level"]],
                evidence=r["bird_evidence"],
                source="aengga",
                source_url=r["source_url"],
                source_checked_on=SOURCE_CHECKED_ON,
                note=r["note"],
            )
    return draft


def _international(phone: str, country: str) -> str:
    if not phone.startswith("+"):
        phone = f"{DIAL_CODES[country]}-{phone.removeprefix('0')}"
    return phone.replace(" ", "-")


def _read_overseas_draft() -> dict[str, dict]:
    """중국어권 초안. 앱에는 _overseas_with_evidence의 병원만 보인다."""
    draft = {}
    with (DATA / "hospitals-cn-draft.csv").open(encoding="utf-8-sig") as f:
        for row in csv.DictReader(f):
            r = {k: v.strip() or None for k, v in row.items()}
            if r["name"].startswith("（"):
                continue  # 아직 이름을 모르는 병원
            country, city = r["id"].split("-")[:2]
            region = {"hk": Region.HONGKONG, "tw": Region.TAIPEI}.get(country) or Region(city)
            official = r["evidence_level"] == "공식 페이지"
            phone = _international(r["phone"], country_of(region)) if r["phone"] else None
            draft[r["id"]] = dict(
                name=r["name"],
                region=region,
                address=r["address"],
                phone=phone,
                phone_source=("official_channel" if official else "unofficial_page") if phone else None,
                phone_as_of=OVERSEAS_CHECKED_ON if phone else None,
                night_bird_care_note=r["bird_emergency"],
                evidence_level="official_page" if official else "listed",
                evidence=r["bird_evidence"],
                source="own_research",
                source_url=r["source_url"],
                source_checked_on=OVERSEAS_CHECKED_ON,
                note=" · ".join(filter(None, (f"전화 순서: {r['call_priority']}", r["note"]))),
            )
    return draft


@cache
def _overseas_with_evidence() -> frozenset[str]:
    """새를 진료한다는 공식 페이지나 보도가 있고(전화 순서 '먼저'), 전화번호나 주소로 찾아갈 수 있는 병원."""
    with (DATA / "hospitals-cn-draft.csv").open(encoding="utf-8-sig") as f:
        first = {r["id"] for r in csv.DictReader(f) if r["call_priority"].strip() == "먼저"}
    return frozenset(i for i, d in _read_overseas_draft().items() if i in first and (d["phone"] or d["address"]))


def _dump_week(week: dict | WeekHours | None) -> dict | None:
    if week is None:
        return None
    dumped = WeekHours.model_validate(week).model_dump(exclude_none=True, exclude_defaults=True)
    return dumped or None


def _importable(hospital: Hospital, values: dict) -> dict:
    """초안에서 가져와도 되는 값. 운영자가 고친 항목은 빼고, 확인을 마친 병원은 빈칸만 채운다."""
    skip = set(hospital.operator_fields)
    confirmed = hospital.verification_status == "confirmed"
    if confirmed and values["address"] != hospital.address:  # 다른 주소의 좌표로 채우지 않는다
        skip |= LOCATION
    if "phone" in skip or (confirmed and hospital.phone):
        skip |= PHONE
    elif values["phone_source"] not in CONFIRMED_PHONE_SOURCES and (
        # 확인된 번호를 공공 자료로 바꾸거나 지우지 않고, 옮긴 병원에 옛 주소의 번호를 넣지 않는다
        hospital.phone_source in CONFIRMED_PHONE_SOURCES or values["address"] != hospital.address and "address" in skip
    ):
        skip |= PHONE
    return {k: v for k, v in values.items() if k not in skip and (not confirmed or getattr(hospital, k) is None)}


async def import_draft(db: AsyncSession) -> ImportResult:
    """초안을 등록한다. 몇 번을 실행해도 결과가 같고, 운영자가 고치거나 확인한 값은 그대로 둔다."""
    await db.execute(text("SELECT pg_advisory_xact_lock(hashtext('hospital_import'))"))
    draft = _read_draft() | _read_overseas_draft()
    existing = {
        h.source_id: h
        for h in await db.scalars(select(Hospital).where(Hospital.source_id.in_(draft)).with_for_update())
    }
    created = updated = missing = 0
    for source_id, values in draft.items():
        hospital = existing.get(source_id)
        if hospital is None:
            hospital = Hospital(source_id=source_id, **values)
            db.add(hospital)
            await db.flush()
            db.add(HospitalChange(hospital_id=hospital.id, action="created", actor="import", changes={}))
            created += 1
        elif changes := _apply(hospital, _importable(hospital, values)):
            db.add(HospitalChange(hospital_id=hospital.id, action="updated", actor="import", changes=changes))
            updated += 1
        missing += hospital.latitude is None and country_of(hospital.region) == "KR"
    return ImportResult(total=len(draft), created=created, updated=updated,
                        unchanged=len(draft) - created - updated, missing_coordinates=missing)


# ── 운영자 수정 ────────────────────────────────────────────────────────

def _normalize(hospital: Hospital, sent: dict) -> dict:
    """보낸 값에 함께 바뀌어야 하는 값을 더하고, 앞뒤가 맞는지 확인한다."""
    values = dict(sent)
    for field in ("name", "night_bird_care", "visit_policy", "phone_consult", "verification_status", "is_active"):
        if field in values and values[field] is None:
            raise _invalid(f"{field}은(는) 비울 수 없습니다.")
    for field in ("hours", "bird_hours"):
        if field in values:
            values[field] = _dump_week(values[field])

    if ("latitude" in values) != ("longitude" in values):
        raise _invalid("위도와 경도를 함께 보내 주세요.")
    if "latitude" in values:
        if (values["latitude"] is None) != (values["longitude"] is None):
            raise _invalid("위도와 경도를 함께 보내 주세요.")
        values["coordinate_source"] = None if values["latitude"] is None else "operator"
    elif "address" in values and values["address"] != hospital.address:
        # 좌표 없이 주소만 바뀌면 옛 좌표는 틀린 값이 된다.
        values |= {"latitude": None, "longitude": None, "coordinate_source": None}

    region = values.get("region", hospital.region)
    if region is None and country_of(hospital.region) != "KR":
        raise _invalid("해외 병원은 도시를 비울 수 없습니다.")
    if code := DIAL_CODES.get(country_of(region)):
        phone = values.get("phone", hospital.phone)
        if phone and not phone.startswith(f"{code}-"):
            raise _invalid(f"해외 병원의 전화는 국가번호부터 적어 주세요. 예: {code}-")
        if values.get("latitude", hospital.latitude) is not None:
            raise _invalid("해외 병원은 좌표를 적지 않습니다. 앱이 이름과 도시로 지도 앱을 엽니다.")

    phone_confirmed = values.pop("phone_confirmed", False)
    if phone_confirmed and not values.get("phone", hospital.phone):
        raise _invalid("확인할 전화번호가 없습니다.")
    if "phone" in values or phone_confirmed:
        values["phone"] = values.get("phone", hospital.phone)
        has_phone = values["phone"] is not None
        values |= {"phone_source": "operator" if has_phone else None, "phone_as_of": now().date() if has_phone else None}

    if values.get("verification_status") == "pending":
        values.setdefault("verified_on", None)
    if values.get("night_bird_care") == "unknown":
        values.setdefault("night_bird_care_verified_on", None)

    after = {f: values.get(f, getattr(hospital, f)) for f in
             ("verification_status", "verified_on", "night_bird_care", "night_bird_care_verified_on",
              "visit_policy", "phone_consult")}
    today = now().date()
    if any(after[f] and after[f] > today for f in ("verified_on", "night_bird_care_verified_on")):
        raise _invalid("확인일은 오늘보다 뒤일 수 없습니다.")
    if after["verification_status"] == "confirmed" and not after["verified_on"]:
        raise _invalid("확인을 마친 병원은 확인일이 필요합니다.")
    if after["night_bird_care"] == "yes":
        if not after["night_bird_care_verified_on"]:
            raise _invalid("야간 조류 진료는 전화로 확인한 날짜가 있어야 '가능'으로 바꿀 수 있습니다.")
        if after["verification_status"] != "confirmed":
            raise _invalid("야간 조류 진료가 '가능'인 병원은 확인 상태가 '확인 완료'여야 합니다.")
    if after["verification_status"] != "confirmed" and (after["visit_policy"], after["phone_consult"]) != ("unknown", "unknown"):
        raise _invalid("당일 방문과 전화 상담은 병원에 전화해 확인한 뒤 확인 상태를 '확인 완료'로 하고 적어 주세요.")
    return values


async def create_hospital(db: AsyncSession, data: HospitalCreate) -> AdminHospitalResponse:
    hospital = Hospital(source="operator", night_bird_care="unknown", visit_policy="unknown", phone_consult="unknown",
                        verification_status="pending")
    values = _normalize(hospital, data.model_dump(exclude_unset=True))
    for field, value in values.items():
        setattr(hospital, field, value)
    db.add(hospital)
    await db.flush()
    db.add(HospitalChange(hospital_id=hospital.id, action="created", actor="operator",
                          changes={k: {"before": None, "after": _json(v)} for k, v in values.items() if v is not None}))
    return (await _admin_responses(db, [hospital]))[0]


async def update_hospital(db: AsyncSession, hospital_id: UUID, data: HospitalUpdate) -> AdminHospitalResponse:
    hospital = await db.scalar(select(Hospital).where(Hospital.id == hospital_id).with_for_update())
    if hospital is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Hospital not found")
    values = _normalize(hospital, data.model_dump(exclude_unset=True))
    if changes := _apply(hospital, values):
        db.add(HospitalChange(hospital_id=hospital.id, action="updated", actor="operator", changes=changes))
    touched = set(values)
    if touched & LOCATION:
        touched |= LOCATION
    if touched & PHONE:
        touched |= PHONE
    hospital.operator_fields = sorted({*hospital.operator_fields, *touched})
    await db.flush()
    return (await _admin_responses(db, [hospital]))[0]


async def list_changes(db: AsyncSession, hospital_id: UUID) -> list[HospitalChange]:
    if await db.get(Hospital, hospital_id) is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Hospital not found")
    return list(await db.scalars(
        select(HospitalChange).where(HospitalChange.hospital_id == hospital_id).order_by(HospitalChange.changed_at.desc())
    ))


async def list_admin_hospitals(db: AsyncSession) -> list[AdminHospitalResponse]:
    return await _admin_responses(db, await db.scalars(select(Hospital).order_by(Hospital.region, Hospital.name)))


async def _admin_responses(db: AsyncSession, hospitals) -> list[AdminHospitalResponse]:
    calendars, at = await _calendars(db), now()
    out = []
    for h in hospitals:
        fields = _response_fields(h, calendars, at)
        missing = [name for name, absent in (
            ("address", not fields["address_complete"]), ("coordinates", h.latitude is None and country_of(h.region) == "KR"),
            ("phone", h.phone is None), ("hours", h.hours is None and h.bird_hours is None),
        ) if absent]
        extra = {f: getattr(h, f) for f in AdminHospitalResponse.model_fields if f not in fields and f != "missing"}
        out.append(AdminHospitalResponse(**fields, **extra, missing=missing))
    return out


# ── 앱 ───────────────────────────────────────────────────────────────

def _address_complete(address: str | None) -> bool:
    """번지나 건물 번호까지 있는지. '인천광역시'처럼 시만 있으면 길찾기에 쓸 수 없다."""
    return bool(address and re.search(r"(동|가|리|로|길)\s*\d|\d[号號]", address))


def _response_fields(h: Hospital, calendars: dict[str, HolidayCalendar], at: datetime) -> dict:
    hours = WeekHours.model_validate(h.hours) if h.hours else None
    bird_hours = WeekHours.model_validate(h.bird_hours) if h.bird_hours else None
    computed = dict(address_complete=_address_complete(h.address),
                    phone_confirmed=h.phone_source in CONFIRMED_PHONE_SOURCES if h.phone else None, hours=hours, bird_hours=bird_hours,
                    verified_until=verified_until(h), night_bird_care_valid_until=night_care_valid_until(h),
                    status=open_status(hours, bird_hours, at, calendars[country_of(h.region)]))
    return computed | {f: getattr(h, f) for f in HospitalResponse.model_fields if f not in computed}


async def _calendars(db: AsyncSession) -> dict[str, HolidayCalendar]:
    overrides = {o.day: (o.name, o.is_holiday) for o in await db.scalars(select(HolidayOverride))}
    return {"KR": HolidayCalendar("KR", overrides), **{c: HolidayCalendar(c) for c in DIAL_CODES}}


def _shown(h: Hospital | None) -> bool:
    """앱에 보일 병원. 해외 병원은 새를 진료한다는 근거가 있거나 운영자가 병원에 확인한 곳만 보인다."""
    return h is not None and h.is_active and (
        country_of(h.region) == "KR" or h.verification_status == "confirmed" or h.source_id in _overseas_with_evidence())


def verified_until(h: Hospital) -> date | None:
    return h.verified_on + VERIFIED_FOR if h.verification_status == "confirmed" and h.verified_on else None


def night_care_valid_until(h: Hospital) -> date | None:
    """전화로 확인한 야간 조류 진료만 본다. 병원의 24시간 운영과 원본 목록의 야간 표시는 보지 않는다.

    병원 확인이 오래됐으면 야간 진료도 확인된 것으로 보지 않는다.
    """
    hospital_until = verified_until(h)
    if h.night_bird_care != "yes" or h.night_bird_care_verified_on is None or hospital_until is None:
        return None
    return min(hospital_until, h.night_bird_care_verified_on + NIGHT_CARE_VALID_FOR)


def is_emergency(h: Hospital, today: date) -> bool:
    until = night_care_valid_until(h)
    return until is not None and today <= until


async def list_hospitals(
    db: AsyncSession, region: Region | None, emergency: bool, overseas: bool
) -> HospitalListResponse:
    hospitals = [
        h for h in await db.scalars(select(Hospital).where(Hospital.is_active).order_by(Hospital.name, Hospital.id))
        if _shown(h) and (overseas or country_of(h.region) == "KR")
    ]
    calendars, at = await _calendars(db), now()
    emergency_ids = {h.id for h in hospitals if is_emergency(h, at.date())}
    sources = {"list": {h.source for h in hospitals}, "coordinates": {h.coordinate_source for h in hospitals},
               "phone": {h.phone_source for h in hospitals}}
    return HospitalListResponse(
        hospitals=[
            HospitalResponse(**_response_fields(h, calendars, at)) for h in hospitals
            if (region is None or h.region == region) and (not emergency or h.id in emergency_ids)
        ],
        total=len(hospitals),
        emergency_total=len(emergency_ids),
        regions=[
            RegionCount(region=r, total=len(rows), emergency_total=sum(h.id in emergency_ids for h in rows))
            for r in Region if (rows := [h for h in hospitals if h.region == r])
        ],
        attributions=[
            {"source": key, **value, "used_for": used_for} for key, value in ATTRIBUTIONS.items()
            if (used_for := [use for use, names in sources.items() if key in names])
        ],
    )


async def get_hospital(db: AsyncSession, hospital_id: UUID) -> HospitalResponse:
    hospital = await db.get(Hospital, hospital_id)
    if not _shown(hospital):
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Hospital not found")
    return HospitalResponse(**_response_fields(hospital, await _calendars(db), now()))


# ── 틀린 정보 신고 ──────────────────────────────────────────────────────

async def report(db: AsyncSession, hospital_id: UUID, user_id: UUID, data: ReportCreate) -> None:
    if not _shown(await db.get(Hospital, hospital_id)):
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Hospital not found")
    at = now()
    values = dict(detail=data.detail, reported_at=at)
    if await db.scalar(
        select(HospitalReport).where(
            HospitalReport.user_id == user_id, HospitalReport.hospital_id == hospital_id,
            HospitalReport.kind == data.kind, HospitalReport.resolved_at.is_(None),
        )
    ) is None:
        recent = await db.scalar(select(func.count()).select_from(HospitalReport).where(
            HospitalReport.user_id == user_id, HospitalReport.reported_at > at - timedelta(days=1)
        ))
        if recent >= REPORTS_PER_DAY:
            raise HTTPException(status_code=status.HTTP_429_TOO_MANY_REQUESTS, detail="Too many reports today")
    await db.execute(
        insert(HospitalReport)
        .values(hospital_id=hospital_id, user_id=user_id, kind=data.kind, **values)
        .on_conflict_do_update(
            index_elements=["user_id", "hospital_id", "kind"], index_where=HospitalReport.resolved_at.is_(None), set_=values
        )
    )


async def list_reports(db: AsyncSession) -> list[AdminReportResponse]:
    rows = await db.execute(
        select(HospitalReport, Hospital.name).join(Hospital, Hospital.id == HospitalReport.hospital_id)
        .where(HospitalReport.resolved_at.is_(None)).order_by(HospitalReport.reported_at)
    )
    return [
        AdminReportResponse(id=r.id, hospital_id=r.hospital_id, hospital_name=name, kind=r.kind,
                            detail=r.detail, reported_at=r.reported_at)
        for r, name in rows
    ]


async def resolve_report(db: AsyncSession, report_id: UUID) -> None:
    report = await db.get(HospitalReport, report_id)
    if report is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Report not found")
    report.resolved_at = report.resolved_at or now()


# ── 공휴일 ────────────────────────────────────────────────────────────

async def list_holidays(db: AsyncSession, year: int) -> list[HolidayResponse]:
    calendar = (await _calendars(db))["KR"]
    days = {
        day: HolidayResponse(day=day, name=name, is_holiday=True, overridden=False)
        for day, name in calendar.calculated(year).items()
    }
    for day, (name, is_holiday) in calendar.overrides.items():
        if day.year == year:
            days[day] = HolidayResponse(day=day, name=name, is_holiday=is_holiday, overridden=True)
    return [days[day] for day in sorted(days)]


async def set_holiday(db: AsyncSession, day: date, name: str, is_holiday: bool) -> HolidayResponse:
    await db.merge(HolidayOverride(day=day, name=name, is_holiday=is_holiday))
    return HolidayResponse(day=day, name=name, is_holiday=is_holiday, overridden=True)


async def clear_holiday(db: AsyncSession, day: date) -> None:
    override = await db.get(HolidayOverride, day)
    if override is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Holiday override not found")
    await db.delete(override)
