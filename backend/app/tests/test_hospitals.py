"""병원 목록: 초안 등록, 운영자 수정, 진료 중 계산, 응급 필터."""
import shutil
from datetime import date, datetime, timedelta
from pathlib import Path

import pytest

from app.services import hospital_service
from app.services.opening_hours import KST

WEEKDAY = {"open": "09:00", "close": "18:00", "breaks": [{"start": "13:00", "end": "14:00"}]}
CLOSED = {"closed": True}
WEEK = {**dict.fromkeys(("mon", "tue", "wed", "thu", "fri"), WEEKDAY),
        "sat": {"open": "09:00", "close": "13:00"}, "sun": CLOSED, "holiday": CLOSED}
ALL_DAY = dict.fromkeys(("mon", "tue", "wed", "thu", "fri", "sat", "sun", "holiday", "major_holiday"),
                        {"open": "00:00", "close": "24:00"})
CONFIRMED = {"verification_status": "confirmed", "verified_on": "2026-12-20"}
NIGHT = {"night_bird_care": "yes", "night_bird_care_verified_on": "2026-12-20"}


@pytest.fixture
def at(monkeypatch):
    """한국 시각을 정한다: at("2027-01-04 10:00")"""
    def set_time(value: str):
        moment = datetime.fromisoformat(value).replace(tzinfo=KST)
        monkeypatch.setattr(hospital_service, "now", lambda: moment)
    set_time("2027-01-04 10:00")  # 월요일
    return set_time


@pytest.fixture
def imported(operator, at):
    r = operator.post("/admin/hospitals/import")
    assert r.status_code == 200, r.text
    return r.json()


@pytest.fixture
def draft(tmp_path, monkeypatch):
    """바꿔 볼 수 있는 초안 사본: draft("hospitals-draft.csv", "옛 글자", "새 글자")"""
    folder = shutil.copytree(hospital_service.DATA, tmp_path / "hospitals")
    monkeypatch.setattr(hospital_service, "DATA", folder)

    def edit(name: str, old: str, new: str):
        text = (folder / name).read_text(encoding="utf-8")
        assert old in text
        (folder / name).write_text(text.replace(old, new), encoding="utf-8")
    return edit


def by_source(operator, source_id: str) -> dict:
    return next(h for h in operator.get("/admin/hospitals").json() if h["source_id"] == source_id)


def edit(operator, source_id: str, **fields) -> dict:
    return edit_id(operator, by_source(operator, source_id), **fields)


def edit_id(operator, hospital: dict, **fields) -> dict:
    r = operator.patch(f"/admin/hospitals/{hospital['id']}", json=fields)
    assert r.status_code == 200, r.text
    return r.json()


def add(operator, **fields) -> dict:
    r = operator.post("/admin/hospitals", json={"name": "새 병원", "region": "seoul", **fields})
    assert r.status_code == 201, r.text
    return r.json()


def status(user, hospital: dict) -> dict:
    return user.get(f"/hospitals/{hospital['id']}").json()["status"]


# ── 등록 ─────────────────────────────────────────────────────────────

@pytest.mark.parametrize("folder,name", [
    ("avian-hospitals", "hospitals-draft.csv"), ("avian-hospitals-cn", "hospitals-cn-draft.csv"),
])
def test_draft_in_the_server_is_the_researched_draft(folder, name):
    research = Path(__file__).resolve().parents[3] / "docs/research" / folder / "hospitals-draft.csv"
    if not research.exists():
        pytest.skip("저장소 전체가 있을 때만 비교한다")
    assert (hospital_service.DATA / name).read_bytes() == research.read_bytes()


def korean(operator) -> list[dict]:
    return [h for h in operator.get("/admin/hospitals").json() if h["source"] == "aengga"]


def test_importing_twice_keeps_110_unverified_hospitals(operator, user, imported):
    assert (imported["total"], imported["created"]) == (139, 139)  # 한국 110, 중국어권 29
    again = operator.post("/admin/hospitals/import").json()
    assert (again["created"], again["updated"], again["unchanged"]) == (0, 0, 139)
    assert len(korean(operator)) == 110

    listed = user.get("/hospitals/").json()
    assert listed["total"] == len(listed["hospitals"]) == 110
    assert {h["verification_status"] for h in listed["hospitals"]} == {"pending"}
    assert {h["verified_on"] for h in listed["hospitals"]} == {None}


def test_hospitals_without_official_coordinates_are_flagged(operator, imported):
    hospitals = korean(operator)
    without = [h for h in hospitals if h["latitude"] is None]
    assert len(without) == imported["missing_coordinates"] > 0
    assert all("coordinates" in h["missing"] and h["longitude"] is None for h in without)
    located = [h for h in hospitals if h["latitude"] is not None]
    assert {h["coordinate_source"] for h in located} == {"seoul_open_data", "national_permits"}
    assert all(33 < h["latitude"] < 39 and 124 < h["longitude"] < 132 for h in located)


def test_incomplete_addresses_and_unknown_region(operator, imported):
    nowhere, city_only = by_source(operator, "unknown-01"), by_source(operator, "incheon-01")
    assert (nowhere["address"], nowhere["region"], nowhere["address_complete"]) == (None, None, False)
    assert (city_only["address"], city_only["region"], city_only["address_complete"]) == ("인천광역시", "incheon", False)
    assert "address" in nowhere["missing"] and "address" in city_only["missing"]
    complete = [h for h in korean(operator) if h["address_complete"]]
    assert len(complete) == 108


def test_after_hours_mark_and_24h_hospitals_are_not_night_bird_care(operator, user, imported):
    marked = [h for h in operator.get("/admin/hospitals").json() if h["listed_after_hours"] or h["open_24h"]]
    assert len(marked) >= 9
    assert {h["night_bird_care"] for h in marked} == {"unknown"}
    emergency = user.get("/hospitals/", params={"emergency": True}).json()
    # 거른 결과는 없지만 전체 병원 수로 '주변에 없음'과 구분한다
    assert (emergency["hospitals"], emergency["emergency_total"], emergency["total"]) == ([], 0, 110)


def test_source_is_kept_and_attributed(user, imported):
    listed = user.get("/hospitals/").json()
    aengga = next(a for a in listed["attributions"] if a["source"] == "aengga")
    assert (aengga["license"], aengga["modified"]) == ("CC BY 4.0", True)
    assert aengga["license_url"] == "https://creativecommons.org/licenses/by/4.0/"
    assert all(h["source"] == "aengga" and h["source_url"] for h in listed["hospitals"])


# ── 전화번호 ───────────────────────────────────────────────────────────

def phone(hospital: dict) -> tuple:
    return tuple(hospital[k] for k in ("phone", "phone_confirmed", "phone_source", "phone_as_of"))


OFFICIAL = ("02-443-2222", True, "official_channel", "2026-12-23")   # seoul-12
REGISTER = ("02-6383-0303", False, "seoul_open_data", "2021-07-20")  # seoul-02


def test_app_can_tell_confirmed_numbers_from_register_numbers(operator, user, imported):
    assert phone(by_source(operator, "seoul-12")) == OFFICIAL
    assert phone(by_source(operator, "seoul-02")) == REGISTER
    assert phone(by_source(operator, "seoul-08")) == (None, None, None, None)

    listed = user.get("/hospitals/").json()
    states = [h["phone_confirmed"] for h in listed["hospitals"]]
    assert {s: states.count(s) for s in (True, False, None)} == {True: 6, False: 70, None: 34}
    used_for = {a["source"]: a["used_for"] for a in listed["attributions"]}
    assert used_for == {"aengga": ["list"], "seoul_open_data": ["coordinates", "phone"],
                        "national_permits": ["coordinates", "phone"], "national_agents": ["phone"]}


def test_operator_confirms_a_register_number(operator, imported):
    confirmed = ("02-6383-0303", True, "operator", "2027-01-04")
    assert phone(edit(operator, "seoul-02", phone_confirmed=True)) == confirmed
    operator.post("/admin/hospitals/import")
    assert phone(by_source(operator, "seoul-02")) == confirmed


def test_new_number_from_the_operator_is_confirmed(operator, imported):
    assert phone(edit(operator, "seoul-02", phone="02-111-2222")) == ("02-111-2222", True, "operator", "2027-01-04")
    assert phone(edit(operator, "seoul-02", phone=None)) == (None, None, None, None)
    operator.post("/admin/hospitals/import")
    assert phone(by_source(operator, "seoul-02")) == (None, None, None, None)


def test_register_number_never_replaces_the_hospitals_own_number(operator, imported, draft):
    draft("phones.csv", "02-443-2222,seoul_open_data,2026-12-01", "02-999-9999,seoul_open_data,2026-12-30")
    assert operator.post("/admin/hospitals/import").json()["updated"] == 0
    draft("hospitals-draft.csv", "02-443-2222", "")  # 초안에서 번호가 빠져도 공공 자료로 바뀌지 않는다
    operator.post("/admin/hospitals/import")
    assert phone(by_source(operator, "seoul-12")) == OFFICIAL


def test_register_number_is_refreshed_until_confirmed(operator, imported, draft):
    draft("phones.csv", "02-6383-0303,seoul_open_data,2021-07-20", "02-6383-0404,seoul_open_data,2027-01-02")
    assert operator.post("/admin/hospitals/import").json()["updated"] == 1
    assert phone(by_source(operator, "seoul-02")) == ("02-6383-0404", False, "seoul_open_data", "2027-01-02")


def test_register_number_is_not_added_to_a_moved_hospital(operator, imported, draft):
    draft("phones.csv", "id,address,phone,source,as_of,matched_name\n",
          "id,address,phone,source,as_of,matched_name\n"
          "seoul-08,서울특별시 종로구 홍지동 127-7,02-111-1111,seoul_open_data,2026-12-01,북악동물병원\n")
    edit(operator, "seoul-08", address="서울특별시 종로구 부암동 1")
    operator.post("/admin/hospitals/import")
    assert by_source(operator, "seoul-08")["phone"] is None


# ── 운영자 수정과 재등록 ─────────────────────────────────────────────────

def test_only_the_operator_can_manage(operator, user, client, imported):
    hospital = user.get("/hospitals/").json()["hospitals"][0]
    for api in (user, client):
        assert api.get("/admin/hospitals").status_code == 403
        assert api.post("/admin/hospitals", json={"name": "x", "region": "seoul"}).status_code == 403
        assert api.patch(f"/admin/hospitals/{hospital['id']}", json={"phone": "02-000-0000"}).status_code == 403
        assert api.get(f"/admin/hospitals/{hospital['id']}/changes").status_code == 403
        assert api.post("/admin/hospitals/import").status_code == 403
        assert api.put("/admin/holidays/2027-05-06", json={"name": "x"}).status_code == 403
    assert user.get(f"/hospitals/{hospital['id']}").json()["phone"] == hospital["phone"]
    assert client.get("/hospitals/").status_code in (401, 403)


def test_reimport_keeps_operator_values_and_updates_the_rest(operator, imported, draft):
    edit(operator, "seoul-12", phone="02-111-2222")
    draft("hospitals-draft.csv", "02-443-2222", "02-999-9999")
    draft("hospitals-draft.csv", "에코특수동물병원", "에코특수동물병원 본점")
    result = operator.post("/admin/hospitals/import").json()
    assert (result["created"], result["updated"]) == (0, 1)
    hospital = by_source(operator, "seoul-12")
    assert (hospital["phone"], hospital["name"]) == ("02-111-2222", "에코특수동물병원 본점")


def test_reimport_does_not_clear_or_restore_what_the_operator_removed(operator, user, imported):
    edit(operator, "seoul-12", phone=None, is_active=False)
    operator.post("/admin/hospitals/import")
    hospital = by_source(operator, "seoul-12")
    assert (hospital["phone"], hospital["is_active"]) == (None, False)
    assert user.get("/hospitals/").json()["total"] == 109
    assert user.get(f"/hospitals/{hospital['id']}").status_code == 404


def test_reimport_only_fills_blanks_of_confirmed_hospitals(operator, imported, draft):
    edit(operator, "gyeonggi-01", **CONFIRMED)
    draft("hospitals-draft.csv", "수동물병원", "다른 이름")
    draft("coordinates.csv", "id,address,latitude,longitude,source,matched_name\n",
          "id,address,latitude,longitude,source,matched_name\n"
          "gyeonggi-01,경기도 고양시 일산동구 장항동 751 삼성라끄빌 101호,37.66,126.77,national_permits,수동물병원\n")
    operator.post("/admin/hospitals/import")
    hospital = by_source(operator, "gyeonggi-01")
    assert (hospital["name"], hospital["latitude"], hospital["verification_status"]) == ("수동물병원", 37.66, "confirmed")


def test_changing_the_address_drops_stale_coordinates(operator, imported):
    moved = edit(operator, "seoul-12", address="서울특별시 송파구 동남로 200")
    assert (moved["latitude"], moved["longitude"], moved["coordinate_source"]) == (None, None, None)
    assert "coordinates" in moved["missing"]
    operator.post("/admin/hospitals/import")
    assert by_source(operator, "seoul-12")["latitude"] is None

    placed = edit(operator, "seoul-12", latitude=37.49, longitude=127.12)
    assert (placed["latitude"], placed["coordinate_source"]) == (37.49, "operator")
    operator.post("/admin/hospitals/import")
    assert by_source(operator, "seoul-12")["latitude"] == 37.49


def test_changes_are_recorded(operator, imported):
    hospital = edit(operator, "seoul-12", phone="02-111-2222", **CONFIRMED)
    edit(operator, "seoul-12", phone="02-111-2222")  # 같은 값은 내역을 남기지 않는다
    latest, first = operator.get(f"/admin/hospitals/{hospital['id']}/changes").json()
    assert (first["action"], first["actor"]) == ("created", "import")
    assert (latest["action"], latest["actor"]) == ("updated", "operator")
    assert latest["changes"] == {
        "phone": {"before": "02-443-2222", "after": "02-111-2222"},
        "phone_source": {"before": "official_channel", "after": "operator"},
        "phone_as_of": {"before": "2026-12-23", "after": "2027-01-04"},
        "verification_status": {"before": "pending", "after": "confirmed"},
        "verified_on": {"before": None, "after": "2026-12-20"},
    }


@pytest.mark.parametrize("fields", [
    {"verification_status": "confirmed"},                    # 확인일이 없다
    {"verification_status": "confirmed", "verified_on": "2027-01-05"},  # 내일
    {"night_bird_care": "yes", **CONFIRMED},                 # 전화로 확인한 날짜가 없다
    NIGHT,                                                   # 병원이 아직 확인 예정이다
    {"latitude": 37.5},
    {"latitude": 127.0, "longitude": 37.5},                  # 위도와 경도가 바뀌었다
    {"name": None},
    {"phone": "모름"},
    {"phone": None, "phone_confirmed": True},                # 확인할 번호가 없다
    {"unknown_field": 1},
    {"hours": {"mon": {"open": "09:00"}}},
    {"hours": {"mon": {"open": "09:00", "close": "18:00", "breaks": [{"start": "18:00", "end": "19:00"}]}}},
])
def test_bad_edits_are_rejected(operator, imported, fields):
    before = by_source(operator, "seoul-12")
    assert operator.patch(f"/admin/hospitals/{before['id']}", json=fields).status_code == 422
    assert by_source(operator, "seoul-12") == before


# ── 응급 ─────────────────────────────────────────────────────────────

def test_emergency_filter_shows_only_phone_verified_night_bird_care(operator, user, at):
    add(operator, name="24시간", open_24h=True, hours=ALL_DAY, **CONFIRMED)
    add(operator, name="야간 안 함", night_bird_care="no", night_bird_care_verified_on="2026-12-20", **CONFIRMED)
    night = add(operator, name="야간 확인", region="busan", **CONFIRMED, **NIGHT)

    found = user.get("/hospitals/", params={"emergency": True}).json()
    assert [h["name"] for h in found["hospitals"]] == ["야간 확인"]
    seoul = user.get("/hospitals/", params={"emergency": True, "region": "seoul"}).json()
    # 서울에는 없지만 전국에는 한 곳 있다
    assert (seoul["hospitals"], seoul["emergency_total"]) == ([], 1)
    assert {r["region"]: (r["total"], r["emergency_total"]) for r in seoul["regions"]} == {"seoul": (2, 0), "busan": (1, 1)}

    r = operator.patch(f"/admin/hospitals/{night['id']}", json={"night_bird_care": "unknown"})
    assert r.json()["night_bird_care_verified_on"] is None
    assert user.get("/hospitals/", params={"emergency": True}).json()["hospitals"] == []


def test_old_night_care_confirmation_leaves_the_emergency_filter(operator, user, at):
    night = add(operator, name="야간 확인", **CONFIRMED, **NIGHT)
    until = user.get(f"/hospitals/{night['id']}").json()["night_bird_care_valid_until"]

    def emergency():
        found = user.get("/hospitals/", params={"emergency": True}).json()
        return len(found["hospitals"]), found["emergency_total"], found["regions"][0]["emergency_total"]
    at(f"{until} 23:59")
    assert emergency() == (1, 1, 1)
    day_after = date.fromisoformat(until) + timedelta(days=1)
    at(f"{day_after} 00:00")
    assert emergency() == (0, 0, 0)
    assert user.get("/hospitals/").json()["total"] == 1  # 전체 목록에는 남는다

    renewed = operator.patch(f"/admin/hospitals/{night['id']}", json={
        "verified_on": str(day_after), "night_bird_care_verified_on": str(day_after)})
    assert renewed.status_code == 200
    assert emergency() == (1, 1, 1)


def test_visit_policy_and_phone_consult_need_a_confirmed_call(operator, user, imported):
    known = {"visit_policy": "same_day_call", "phone_consult": "yes"}
    h = by_source(operator, "seoul-12")
    assert (h["visit_policy"], h["phone_consult"]) == ("unknown", "unknown")
    for fields in ({"visit_policy": "walk_in"}, {"phone_consult": "no"}):
        assert operator.patch(f"/admin/hospitals/{h['id']}", json=fields).status_code == 422

    edit(operator, "seoul-12", **CONFIRMED, **known)
    shown = user.get(f"/hospitals/{h['id']}").json()
    assert {k: shown[k] for k in known} == known
    # 확인을 되돌리려면 확인해서 적은 값도 함께 비워야 한다
    back = {"verification_status": "pending"}
    assert operator.patch(f"/admin/hospitals/{h['id']}", json=back).status_code == 422
    edit(operator, "seoul-12", **back, visit_policy="unknown", phone_consult="unknown")

    edit(operator, "seoul-12", **CONFIRMED, **known)
    operator.post("/admin/hospitals/import")
    assert by_source(operator, "seoul-12")["visit_policy"] == "same_day_call"


def test_unconfirmed_hospitals_have_no_valid_until(user, imported):
    listed = user.get("/hospitals/").json()["hospitals"]
    assert {(h["verified_until"], h["night_bird_care_valid_until"]) for h in listed} == {(None, None)}


def test_old_hospital_confirmation_also_ends_its_night_care(operator, user, at):
    hospital = add(operator, **CONFIRMED, night_bird_care="yes", night_bird_care_verified_on="2027-01-04")
    until = hospital["verified_until"]
    assert until > hospital["verified_on"]
    assert hospital["night_bird_care_valid_until"] == until  # 야간 확인이 더 새것이어도 병원 확인을 넘지 않는다
    at(f"{date.fromisoformat(until) + timedelta(days=1)} 00:00")
    listed = user.get("/hospitals/").json()
    # 언제 확인했는지는 남아 '확인 예정'과 구분된다
    assert (listed["hospitals"][0]["verification_status"], listed["hospitals"][0]["verified_on"]) == ("confirmed", "2026-12-20")
    assert listed["emergency_total"] == 0
    renewed = edit_id(operator, hospital, verified_on=until)
    assert renewed["verified_until"] > until


# ── 틀린 정보 신고 ──────────────────────────────────────────────────────

def test_reports_reach_the_operator_without_changing_the_hospital(operator, user, at):
    hospital = add(operator, phone="02-111-2222")
    url = f"/hospitals/{hospital['id']}/reports"
    before = user.get(f"/hospitals/{hospital['id']}").json()
    assert user.post(url, json={"kind": "phone", "detail": "  없는 번호예요 "}).status_code == 204
    at("2027-01-04 10:01")
    assert user.post(url, json={"kind": "no_birds"}).status_code == 204
    assert user.get(f"/hospitals/{hospital['id']}").json() == before

    phone_report, birds = operator.get("/admin/hospital-reports").json()
    assert (phone_report["hospital_id"], phone_report["hospital_name"], phone_report["kind"], phone_report["detail"]) == (
        hospital["id"], "새 병원", "phone", "없는 번호예요")
    assert birds["detail"] is None
    assert set(phone_report) == {"id", "hospital_id", "hospital_name", "kind", "detail", "reported_at"}  # 보낸 사람은 없다

    assert operator.post(f"/admin/hospital-reports/{phone_report['id']}/resolve").status_code == 204
    assert [r["kind"] for r in operator.get("/admin/hospital-reports").json()] == ["no_birds"]


def test_same_report_twice_is_updated_until_resolved(operator, user, new_user, at):
    url = f"/hospitals/{add(operator)['id']}/reports"
    user.post(url, json={"kind": "hours", "detail": "월요일 휴진"})
    user.post(url, json={"kind": "hours", "detail": "월요일과 화요일 휴진"})
    [report] = operator.get("/admin/hospital-reports").json()
    assert report["detail"] == "월요일과 화요일 휴진"
    at("2027-01-04 10:01")
    new_user().post(url, json={"kind": "hours"})
    assert len(operator.get("/admin/hospital-reports").json()) == 2

    operator.post(f"/admin/hospital-reports/{report['id']}/resolve")
    at("2027-01-04 10:02")
    assert user.post(url, json={"kind": "hours", "detail": "아직 달라요"}).status_code == 204
    assert [r["detail"] for r in operator.get("/admin/hospital-reports").json()] == [None, "아직 달라요"]


def test_reports_are_limited_per_user_and_day(operator, user, new_user, at):
    hospitals = [add(operator, name=f"병원 {i}") for i in range(hospital_service.REPORTS_PER_DAY + 1)]
    sent = [user.post(f"/hospitals/{h['id']}/reports", json={"kind": "phone"}).status_code for h in hospitals]
    assert sent == [204] * hospital_service.REPORTS_PER_DAY + [429]
    last = f"/hospitals/{hospitals[-1]['id']}/reports"
    # 이미 보낸 신고는 한도에 걸려도 고칠 수 있고, 다른 사람은 보낼 수 있다
    assert user.post(f"/hospitals/{hospitals[0]['id']}/reports", json={"kind": "phone", "detail": "결번"}).status_code == 204
    assert new_user().post(last, json={"kind": "phone"}).status_code == 204
    at("2027-01-05 10:01")
    assert user.post(last, json={"kind": "phone"}).status_code == 204


def test_bad_reports_are_rejected(operator, user, client, at):
    hospital = add(operator)
    url = f"/hospitals/{hospital['id']}/reports"
    for body in ({"kind": "unknown"}, {"kind": "other"}, {"kind": "other", "detail": "  "}, {"kind": "phone", "detail": "가" * 501}):
        assert user.post(url, json=body).status_code == 422
    assert client.post(url, json={"kind": "phone"}).status_code in (401, 403)
    assert user.get("/admin/hospital-reports").status_code == 403
    operator.patch(f"/admin/hospitals/{hospital['id']}", json={"is_active": False})
    assert user.post(url, json={"kind": "phone"}).status_code == 404
    assert operator.get("/admin/hospital-reports").json() == []


def test_deleting_the_account_removes_its_reports(operator, user, at):
    user.post(f"/hospitals/{add(operator)['id']}/reports", json={"kind": "other", "detail": "간판이 달라요"})
    assert user.delete("/users/me").status_code in (200, 204)
    assert operator.get("/admin/hospital-reports").json() == []


# ── 진료 중 ───────────────────────────────────────────────────────────

@pytest.mark.parametrize("time,state,next_change,next_open", [
    ("2027-01-04 08:59", "closed", "2027-01-04T09:00", "2027-01-04T09:00"),
    ("2027-01-04 09:00", "open", "2027-01-04T13:00", None),
    ("2027-01-04 13:30", "break", "2027-01-04T14:00", "2027-01-04T14:00"),
    ("2027-01-04 18:00", "closed", "2027-01-05T09:00", "2027-01-05T09:00"),
    ("2027-01-09 13:00", "closed", "2027-01-11T09:00", "2027-01-11T09:00"),  # 토요일 오후 → 월요일
    ("2027-05-05 10:00", "closed", "2027-05-06T09:00", "2027-05-06T09:00"),  # 수요일 어린이날
    ("2027-08-16 10:00", "closed", "2027-08-17T09:00", "2027-08-17T09:00"),  # 월요일 광복절 대체공휴일
    ("2027-02-09 10:00", "closed", "2027-02-10T09:00", "2027-02-10T09:00"),  # 화요일 설날 대체공휴일
])
def test_open_now(operator, user, at, time, state, next_change, next_open):
    hospital = add(operator, hours=WEEK)
    at(time)
    now = status(user, hospital)
    assert now["state"] == state
    assert now["basis"] == "hospital"
    assert (now["next_change_at"] or "")[:16] == next_change
    assert (now["next_open_at"] and now["next_open_at"][:16]) == next_open


def test_unknown_hours_are_not_closed(operator, user, at):
    unknown = status(user, add(operator))
    assert (unknown["state"], unknown["basis"], unknown["today"]) == ("unknown", None, None)

    weekdays = add(operator, hours={"mon": WEEKDAY})  # 월요일만 안다
    at("2027-01-04 20:00")
    closed = status(user, weekdays)
    assert (closed["state"], closed["next_open_at"]) == ("closed", None)
    at("2027-01-05 10:00")
    assert status(user, weekdays)["state"] == "unknown"


def test_holidays_are_unknown_until_holiday_hours_are_known(operator, user, at):
    hospital = add(operator, hours={**WEEK, "holiday": None})
    at("2027-05-05 10:00")
    now = status(user, hospital)
    assert (now["state"], now["today_holiday"]) == ("unknown", "어린이날")

    open_on_holidays = add(operator, hours={**WEEK, "holiday": {"open": "10:00", "close": "15:00"}})
    assert status(user, open_on_holidays)["state"] == "open"
    at("2027-02-08 11:00")  # 설 연휴에도 여는지는 따로 확인해야 한다
    assert status(user, open_on_holidays)["state"] == "unknown"


def test_overnight_and_24h(operator, user, at):
    night = add(operator, hours=dict.fromkeys(WEEK, {"open": "18:00", "close": "02:00"}))
    at("2027-01-05 01:59")
    assert status(user, night)["state"] == "open"
    at("2027-01-05 02:00")
    assert status(user, night)["state"] == "closed"
    always = status(user, add(operator, hours=ALL_DAY))
    assert (always["state"], always["next_change_at"]) == ("open", None)


def test_bird_hours_win_over_hospital_hours(operator, user, imported, at):
    at("2027-01-04 23:00")
    hospital = by_source(operator, "gyeonggi-26")  # 병원 24시간, 특수동물 09-22시
    now = status(user, hospital)
    assert (hospital["open_24h"], now["state"], now["basis"]) == (True, "closed", "bird")


def test_operator_adds_and_removes_holidays(operator, user, at):
    hospital = add(operator, hours=WEEK)
    at("2027-05-06 10:00")
    assert status(user, hospital)["state"] == "open"
    assert operator.put("/admin/holidays/2027-05-06", json={"name": "임시공휴일"}).status_code == 200
    now = status(user, hospital)
    assert (now["state"], now["today_holiday"]) == ("closed", "임시공휴일")
    listed = {h["day"]: h for h in operator.get("/admin/holidays", params={"year": 2027}).json()}
    assert listed["2027-05-06"]["overridden"] and listed["2027-09-15"]["name"] == "추석"
    assert operator.delete("/admin/holidays/2027-05-06").status_code == 204
    assert status(user, hospital)["state"] == "open"

    operator.put("/admin/holidays/2027-05-05", json={"name": "공휴일 아님", "is_holiday": False})
    at("2027-05-05 10:00")
    assert status(user, hospital)["state"] == "open"


def test_holidays_are_calculated_for_years_ahead(operator):
    names = {h["day"]: h["name"] for h in operator.get("/admin/holidays", params={"year": 2035}).json()}
    assert (names["2035-02-08"], names["2035-09-16"], names["2035-10-03"]) == ("설날", "추석", "개천절")


# ── 중국어권 ───────────────────────────────────────────────────────────

ABROAD = {"overseas": True}


def test_overseas_draft_shows_only_clinics_with_evidence(operator, user, imported):
    panda, weak = by_source(operator, "cn-chengdu-01"), by_source(operator, "cn-shanghai-02")
    assert (panda["region"], panda["verification_status"], panda["address_complete"]) == ("chengdu", "pending", True)
    assert "coordinates" not in panda["missing"]
    listed = user.get("/hospitals/", params=ABROAD).json()
    assert listed["total"] == 110 + 16
    assert [h["name"] for h in listed["hospitals"] if h["region"] == "chengdu"] == [panda["name"]]
    assert all(h["phone"] or h["address"] for h in listed["hospitals"] if h["source"] == "own_research")
    assert user.get(f"/hospitals/{panda['id']}").status_code == 200

    # 새를 진료한다는 근거가 약한 곳은 병원에 확인할 때까지 운영자에게만 보인다
    assert "shanghai" not in {h["region"] for h in listed["hospitals"]}
    assert user.get(f"/hospitals/{weak['id']}").status_code == 404
    assert user.post(f"/hospitals/{weak['id']}/reports", json={"kind": "phone"}).status_code == 404
    edit(operator, "cn-shanghai-02", **CONFIRMED)
    assert user.get(f"/hospitals/{weak['id']}").status_code == 200
    # overseas를 모르는 앱은 한국 병원으로 보여 주므로 보내지 않는다
    assert user.get("/hospitals/").json()["total"] == 110

    edit(operator, "cn-chengdu-01", is_active=False)  # 병원이 싣지 말아 달라고 했다
    assert user.get(f"/hospitals/{panda['id']}").status_code == 404


def test_overseas_numbers_start_with_the_country_code(operator, imported):
    abroad = [h for h in operator.get("/admin/hospitals").json() if h["source"] == "own_research"]
    assert len(abroad) == 29
    # 베이징의 010을 그대로 두면 한국에서 한국 휴대폰으로 걸린다
    assert by_source(operator, "cn-beijing-01")["phone"] == "+86-10-62731234"
    assert by_source(operator, "cn-chengdu-01")["phone"] == "+86-18584818326"
    assert by_source(operator, "hk-01")["phone"] == "+852-2687-1030"
    assert by_source(operator, "tw-02")["phone"] == "+886-2-2653-3636"
    codes = {"hongkong": "+852-", "taipei": "+886-"}
    assert all(h["phone"].startswith(codes.get(h["region"], "+86-")) for h in abroad if h["phone"])
    assert (by_source(operator, "cn-shanghai-02")["phone_confirmed"], by_source(operator, "cn-beijing-01")["phone_confirmed"]) == (False, True)


@pytest.mark.parametrize("fields", [
    {"phone": "010-62731234"}, {"phone": "+852-2687-1030"}, {"latitude": 37.5, "longitude": 127.0}, {"region": None},
])
def test_bad_overseas_edits_are_rejected(operator, imported, fields):
    before = by_source(operator, "cn-beijing-01")
    assert operator.patch(f"/admin/hospitals/{before['id']}", json=fields).status_code == 422
    assert by_source(operator, "cn-beijing-01") == before


@pytest.mark.parametrize("region,time,state,next_change", [
    ("chengdu", "2027-01-04 09:59", "closed", "2027-01-04T09:00:00+08:00"),    # 한국 9시 59분은 중국 8시 59분
    ("chengdu", "2027-01-04 10:00", "open", "2027-01-04T13:00:00+08:00"),
    ("hongkong", "2027-01-05 00:30", "closed", "2027-01-05T09:00:00+08:00"),   # 그곳은 아직 월요일 밤
    ("chengdu", "2027-05-05 11:00", "closed", None),     # 노동절 대체 휴일. 한국의 어린이날과 관계없다
    ("hongkong", "2027-05-05 11:00", "open", None),
    ("hongkong", "2027-07-01 11:00", "closed", None),
    ("taipei", "2027-07-01 11:00", "open", None),
    ("taipei", "2027-02-08 11:00", "closed", None),
])
def test_overseas_hours_use_local_time_and_holidays(operator, user, at, region, time, state, next_change):
    hospital = add(operator, region=region, hours=WEEK, **CONFIRMED)
    at(time)
    now = status(user, hospital)
    assert now["state"] == state
    assert next_change in (None, now["next_change_at"])


def test_mainland_spring_festival_is_unknown_until_known(operator, user, at):
    hospital = add(operator, region="chengdu", hours={**WEEK, "holiday": WEEKDAY}, **CONFIRMED)
    for day, state in {"2027-02-04": "open", "2027-02-05": "unknown", "2027-02-11": "unknown", "2027-02-12": "unknown",
                       "2027-02-15": "open", "2027-10-06": "open"}.items():
        at(f"{day} 11:00")
        assert (day, status(user, hospital)["state"]) == (day, state)


def test_korean_holiday_override_does_not_change_overseas_hours(operator, user, at):
    hospital = add(operator, region="chengdu", hours=WEEK, **CONFIRMED)
    operator.put("/admin/holidays/2027-01-04", json={"name": "임시공휴일"})
    assert status(user, hospital)["state"] == "open"
