from datetime import date, datetime
from enum import StrEnum
from typing import Annotated, Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, StringConstraints, model_validator


class Region(StrEnum):
    SEOUL = "seoul"
    GYEONGGI = "gyeonggi"
    INCHEON = "incheon"
    GANGWON = "gangwon"
    CHUNGBUK = "chungbuk"
    CHUNGNAM = "chungnam"
    DAEJEON = "daejeon"
    SEJONG = "sejong"
    JEONBUK = "jeonbuk"
    JEONNAM = "jeonnam"
    GWANGJU = "gwangju"
    GYEONGBUK = "gyeongbuk"
    GYEONGNAM = "gyeongnam"
    DAEGU = "daegu"
    ULSAN = "ulsan"
    BUSAN = "busan"
    JEJU = "jeju"
    # 중국어권은 도시로 나눈다.
    BEIJING = "beijing"
    TIANJIN = "tianjin"
    SHENYANG = "shenyang"
    ZHENGZHOU = "zhengzhou"
    NANJING = "nanjing"
    SUZHOU = "suzhou"
    SHANGHAI = "shanghai"
    HANGZHOU = "hangzhou"
    WUHAN = "wuhan"
    CHENGDU = "chengdu"
    GUANGZHOU = "guangzhou"
    DONGGUAN = "dongguan"
    HONGKONG = "hongkong"
    TAIPEI = "taipei"


Country = Literal["KR", "CN", "HK", "TW"]
_OVERSEAS: dict[str, Country] = {
    **dict.fromkeys(("beijing", "tianjin", "shenyang", "zhengzhou", "nanjing", "suzhou", "shanghai", "hangzhou",
                     "wuhan", "chengdu", "guangzhou", "dongguan"), "CN"),
    "hongkong": "HK",
    "taipei": "TW",
}


def country_of(region: str | None) -> Country:
    """전화번호, 시간대, 공휴일의 기준. 지역을 모르는 병원은 한국 초안에만 있다."""
    return _OVERSEAS.get(region, "KR")


# ── 진료 시간 ─────────────────────────────────────────────────────────

Clock = Annotated[str, StringConstraints(pattern=r"^([01]\d|2[0-3]):[0-5]\d$")]
CloseClock = Annotated[str, StringConstraints(pattern=r"^(([01]\d|2[0-3]):[0-5]\d|24:00)$")]


def minutes(clock: str) -> int:
    return int(clock[:2]) * 60 + int(clock[3:])


class Break(BaseModel):
    model_config = ConfigDict(extra="forbid")
    start: Clock
    end: CloseClock


class DayHours(BaseModel):
    """하루의 진료 시간. 닫는 시각이 여는 시각보다 이르면 다음 날 새벽까지다."""
    model_config = ConfigDict(extra="forbid")
    closed: bool = False
    open: Clock | None = None
    close: CloseClock | None = None
    breaks: list[Break] = []

    @model_validator(mode="after")
    def check(self):
        if self.closed:
            if self.open or self.close or self.breaks:
                raise ValueError("휴진일에는 시간을 넣을 수 없습니다")
            return self
        if not self.open or not self.close or self.open == self.close:
            raise ValueError("여는 시각과 닫는 시각이 필요합니다. 24시간은 00:00-24:00입니다")
        start, end = self.span()
        for b in self.breaks:
            b_start, b_end = self.break_span(b)
            if not start <= b_start or not b_end <= end:
                raise ValueError("휴게 시간은 진료 시간 안에 있어야 합니다")
        return self

    def span(self) -> tuple[int, int]:
        """그날 0시부터 센 분. 자정을 넘기면 1440보다 크다."""
        start, end = minutes(self.open), minutes(self.close)
        return start, end if end > start else end + 1440

    def break_span(self, b: Break) -> tuple[int, int]:
        start, end = minutes(b.start), minutes(b.end)
        if start < minutes(self.open):  # 자정을 넘긴 뒤의 휴게 시간
            start += 1440
        while end <= start:
            end += 1440
        return start, end


class WeekHours(BaseModel):
    """요일별 시간. null은 '모름'이고 휴진은 {"closed": true}다."""
    model_config = ConfigDict(extra="forbid")
    mon: DayHours | None = None
    tue: DayHours | None = None
    wed: DayHours | None = None
    thu: DayHours | None = None
    fri: DayHours | None = None
    sat: DayHours | None = None
    sun: DayHours | None = None
    holiday: DayHours | None = None        # 공휴일
    major_holiday: DayHours | None = None  # 설날·추석 연휴


class OpenState(StrEnum):
    OPEN = "open"
    BREAK = "break"
    CLOSED = "closed"
    UNKNOWN = "unknown"


class OpenStatus(BaseModel):
    state: OpenState
    basis: Literal["bird", "hospital"] | None  # 조류 진료 시간인지 병원 전체 시간인지. 시간이 없으면 null
    today: DayHours | None                     # null은 모름
    today_holiday: str | None
    next_change_at: datetime | None            # 이 시각이 지나면 다시 불러온다
    next_open_at: datetime | None              # 휴게·종료일 때만. 그 전에 모르는 날이 있으면 null


VisitPolicy = Literal["unknown", "walk_in", "same_day_call", "reservation"]
PhoneConsult = Literal["unknown", "yes", "no"]


# ── 앱 ───────────────────────────────────────────────────────────────

class HospitalResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    id: UUID
    name: str
    region: Region | None
    address: str | None
    address_complete: bool
    latitude: float | None
    longitude: float | None
    phone: str | None
    phone_confirmed: bool | None  # false면 공공 자료에서 옮긴 번호. 번호가 없으면 null
    phone_source: str | None
    phone_as_of: date | None
    status: OpenStatus
    hours: WeekHours | None
    bird_hours: WeekHours | None
    hours_text: str | None
    open_24h: bool | None
    night_bird_care: Literal["unknown", "yes", "no"]
    night_bird_care_verified_on: date | None
    night_bird_care_valid_until: date | None  # 확인한 야간 조류 진료를 믿는 마지막 날. 확인하지 않았으면 null
    visit_policy: VisitPolicy    # 믿는 기간은 verified_until과 같다
    phone_consult: PhoneConsult  # 믿는 기간은 verified_until과 같다
    verification_status: Literal["pending", "confirmed"]
    verified_on: date | None
    verified_until: date | None  # 확인을 믿는 마지막 날. 확인하지 않았으면 null
    evidence_level: Literal["official_page", "source_visit", "listed"] | None
    source: str
    source_url: str | None


class RegionCount(BaseModel):
    region: Region
    total: int
    emergency_total: int


class Attribution(BaseModel):
    source: str
    name: str
    url: str
    license: str
    license_url: str | None
    modified: bool
    used_for: list[Literal["list", "coordinates", "phone"]]


class HospitalListResponse(BaseModel):
    hospitals: list[HospitalResponse]
    total: int            # 거르기 전 전국
    emergency_total: int  # 거르기 전 전국. 0이면 '확인된 야간 조류 진료 병원이 없음'
    regions: list[RegionCount]
    attributions: list[Attribution]


def _text(length: int):
    return Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=length)]


class ReportKind(StrEnum):
    PHONE = "phone"
    HOURS = "hours"
    ADDRESS = "address"
    NO_BIRDS = "no_birds"  # 새를 진료하지 않는다
    CLOSED = "closed"      # 문을 닫았거나 옮겼다
    OTHER = "other"


class ReportCreate(BaseModel):
    kind: ReportKind
    detail: _text(500) | None = None

    @model_validator(mode="after")
    def check(self):
        if self.kind == ReportKind.OTHER and not self.detail:
            raise ValueError("무엇이 다른지 적어 주세요")
        return self


# ── 운영자 ────────────────────────────────────────────────────────────


class HospitalUpdate(BaseModel):
    """보낸 항목만 바꾼다. null을 보내면 비운다."""
    model_config = ConfigDict(extra="forbid")
    name: _text(200) = None
    region: Region | None = None
    address: _text(300) | None = None
    latitude: float | None = Field(None, ge=33, le=39)
    longitude: float | None = Field(None, ge=124, le=132)
    phone: Annotated[str, StringConstraints(strip_whitespace=True, pattern=r"^[0-9+][0-9-]{2,28}[0-9]$")] | None = None
    phone_confirmed: Literal[True] = None  # 지금 번호로 통화했다는 표시. 새 번호를 적으면 보내지 않아도 된다
    hours: WeekHours | None = None
    bird_hours: WeekHours | None = None
    hours_text: _text(500) | None = None
    open_24h: bool | None = None
    night_bird_care: Literal["unknown", "yes", "no"] = None
    night_bird_care_verified_on: date | None = None
    night_bird_care_note: _text(1000) | None = None
    visit_policy: VisitPolicy = None
    phone_consult: PhoneConsult = None
    verification_status: Literal["pending", "confirmed"] = None
    verified_on: date | None = None
    evidence: _text(1000) | None = None
    source_url: Annotated[str, StringConstraints(strip_whitespace=True, max_length=500, pattern=r"^https?://\S+$")] | None = None
    note: _text(2000) | None = None
    is_active: bool = None


class HospitalCreate(HospitalUpdate):
    name: _text(200)
    region: Region


class AdminHospitalResponse(HospitalResponse):
    source_id: str | None
    coordinate_source: str | None
    listed_after_hours: bool
    night_bird_care_note: str | None
    evidence: str | None
    source_checked_on: date | None
    note: str | None
    is_active: bool
    operator_fields: list[str]
    missing: list[Literal["address", "coordinates", "phone", "hours"]]
    updated_at: datetime


class HospitalChangeResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    action: Literal["created", "updated"]
    actor: Literal["import", "operator"]
    changes: dict
    changed_at: datetime


class AdminReportResponse(BaseModel):
    """누가 보냈는지는 운영자에게도 보이지 않는다."""
    id: UUID
    hospital_id: UUID
    hospital_name: str
    kind: ReportKind
    detail: str | None
    reported_at: datetime


class ImportResult(BaseModel):
    total: int
    created: int
    updated: int
    unchanged: int
    missing_coordinates: int


class HolidayOverrideRequest(BaseModel):
    name: _text(100)
    is_holiday: bool = True


class HolidayResponse(BaseModel):
    day: date
    name: str
    is_holiday: bool
    overridden: bool
