"""체중 측정과 하루 대표값. 화면이 아니라 앱이 받는 응답으로 확인한다."""
import asyncio
import json
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from datetime import date, datetime, timedelta, timezone
from uuid import UUID, uuid4

import pytest

from app.database import async_session_factory
from app.services import weight_service
from app.tests.conftest import BACKEND
from scripts import align_weights

DAY = "2026-12-09"


def measurement(weight, time=None, **fields):
    return {"id": str(uuid4()), "recorded_date": DAY, "measured_time": time, "weight": weight,
            "entered_at": f"{DAY}T21:00:00+09:00", "utc_offset_minutes": 540, **fields}


def ago(**time):
    return (datetime.now(timezone.utc) - timedelta(**time)).isoformat()


class Weights:
    """한 새의 체중을 새 앱(add, all)과 출시된 앱(old_*)이 보는 대로 다룬다."""

    def __init__(self, api, pet):
        self.api, self.base = api, f"/pets/{pet['id']}"

    def add(self, weight, time=None, **fields):
        r = self.api.post(f"{self.base}/weight-measurements/", json=measurement(weight, time, **fields))
        assert r.status_code == 201, r.text
        return r.json()

    def edit(self, id, weight, time=None, status=200, **fields):
        r = self.api.patch(f"{self.base}/weight-measurements/{id}", json={
            "weight": weight, "measured_time": time, "edited_at": ago(), **fields})
        assert r.status_code == status, r.text
        return r.json()

    def remove(self, id, status=204, deleted_at=None):
        r = self.api.delete(f"{self.base}/weight-measurements/{id}", params={"deleted_at": deleted_at or ago()})
        assert r.status_code == status, r.text

    def all(self, **params):
        r = self.api.get(f"{self.base}/weight-measurements/", params=params)
        assert r.status_code == 200, r.text
        return [(m["recorded_date"], m["measured_time"], m["weight"]) for m in r.json()]

    def old_save(self, weight, hour=None, minute=None, day=DAY, **fields):
        r = self.api.post(f"{self.base}/weights/", json={
            "recorded_date": day, "weight": weight, "recorded_hour": hour, "recorded_minute": minute, **fields})
        assert r.status_code == 201, r.text
        return r.json()

    def daily(self, day=DAY):
        record = self.api.get(f"{self.base}/weights/by-date/{day}").json()
        return record and record["weight"]


@pytest.fixture
def weights(user, pet):
    return Weights(user, pet)


def add_shelter(sql, pet, weight, time, excluded=False):
    """쉼터 측정을 받는 API는 #42가 만든다."""
    sql("""INSERT INTO weight_measurements (id, pet_id, recorded_date, measured_time, weight, source, excluded_at, created_at)
           VALUES (gen_random_uuid(), CAST(:pet AS uuid), CAST(:day AS text)::date, CAST(:time AS text)::time, :weight, 'shelter',
                   CASE WHEN :excluded THEN now() END, now())""",
        pet=pet["id"], day=DAY, time=time, weight=weight, excluded=excluded)


# ── 새 앱의 저장 ─────────────────────────────────────────────────────

def test_every_measurement_of_a_day_is_kept(weights):
    saved = weights.add(38.9, "20:12:00", memo="저녁")
    weights.add(38.6, "07:42:00")
    weights.add(39.0)

    assert saved["measured_time"] == "20:12:00" and saved["memo"] == "저녁" and saved["source"] == "manual"
    assert weights.all() == [(DAY, None, 39.0), (DAY, "07:42:00", 38.6), (DAY, "20:12:00", 38.9)]


def test_list_can_be_limited_to_a_period(weights):
    for day in ("2026-12-07", "2026-12-08", "2026-12-09"):
        weights.add(38, "08:00:00", recorded_date=day)
    assert [m[0] for m in weights.all(start="2026-12-08")] == ["2026-12-08", "2026-12-09"]
    assert [m[0] for m in weights.all(start="2026-12-08", end="2026-12-08")] == ["2026-12-08"]


def test_same_id_is_saved_once(weights):
    first = weights.add(38.9, "20:00:00")
    # 응답을 못 받은 앱이 다시 보낸다. 처음 저장한 값이 남는다.
    assert weights.add(38.9, "20:00:00", id=first["id"]) == first
    assert weights.add(12.0, "21:00:00", id=first["id"]) == first
    assert weights.all() == [(DAY, "20:00:00", 38.9)]
    assert weights.daily() == 38.9


def test_same_id_sent_twice_at_once_is_saved_once(weights):
    body = measurement(38.9, "20:00:00")
    with ThreadPoolExecutor(8) as pool:
        replies = list(pool.map(
            lambda _: weights.api.post(f"{weights.base}/weight-measurements/", json=body).status_code, range(8)))
    assert replies == [201] * 8
    assert len(weights.all()) == 1


def test_measurements_saved_at_once_agree_on_the_daily_value(weights):
    with ThreadPoolExecutor(8) as pool:
        list(pool.map(lambda hour: weights.add(30.0 + hour, f"{hour:02}:00:00"), range(8, 16)))
    assert len(weights.all()) == 8
    assert weights.daily() == 45.0


def test_other_users_measurements_are_out_of_reach(weights, new_user, new_pet):
    mine = weights.add(38.9, "20:00:00")
    stranger = new_user()
    assert stranger.get(f"{weights.base}/weight-measurements/").status_code == 404
    assert stranger.post(f"{weights.base}/weight-measurements/", json=measurement(1)).status_code == 404

    # 남의 측정 ID로 저장해도 남의 값을 보거나 바꿀 수 없다.
    r = stranger.post(f"/pets/{new_pet(stranger)['id']}/weight-measurements/", json=measurement(1, id=mine["id"]))
    assert r.status_code == 409 and "38.9" not in r.text
    assert weights.all() == [(DAY, "20:00:00", 38.9)]


@pytest.mark.parametrize("wrong", [
    {"weight": 0}, {"weight": -1}, {"id": "local_1"}, {"measured_time": "25:00"},
    {"entered_at": "2026-12-09T21:00:00"},  # 시간대 없음
])
def test_wrong_measurement_is_refused(weights, wrong):
    r = weights.api.post(f"{weights.base}/weight-measurements/", json={**measurement(38.9, "20:00:00"), **wrong})
    assert r.status_code == 422
    assert weights.all() == []


# ── 하루 대표값 ───────────────────────────────────────────────────────

def test_daily_value_is_the_latest_manual_measurement(weights):
    weights.add(38.9, "20:00:00")
    weights.add(38.6, "07:42:00")  # 나중에 저장했지만 더 이른 측정
    assert weights.daily() == 38.9
    weights.add(39.1, "21:30:00")
    assert weights.daily() == 39.1


def test_daily_value_is_first_shelter_measurement_when_none_is_manual(weights, pet, sql):
    add_shelter(sql, pet, 40.0, "06:00", excluded=True)
    add_shelter(sql, pet, 38.7, "09:30")
    add_shelter(sql, pet, 38.6, "07:42")
    # 같은 새의 다른 날 기록과 섞이지 않는다.
    weights.add(50.0, "05:00:00", recorded_date="2026-12-08")

    async def refresh():  # 쉼터 측정을 받는 API(#42)가 저장한 뒤 부를 함수
        async with async_session_factory() as db:
            await weight_service.refresh_daily(db, UUID(pet["id"]), date.fromisoformat(DAY))
            await db.commit()

    asyncio.run(refresh())
    assert weights.daily() == 38.6
    weights.add(38.9, "05:00:00")  # 직접 잰 값이 생기면 그 값이 대표다
    assert weights.daily() == 38.9


# ── 출시된 앱과 함께 쓰기 ───────────────────────────────────────────────

def test_released_app_save_is_kept_as_a_measurement(weights):
    weights.old_save(92.5, 9, 30, memo="아침")
    weights.old_save(93.0, 20, 5)
    assert weights.all() == [(DAY, "09:30:00", 92.5), (DAY, "20:05:00", 93.0)]
    assert weights.daily() == 93.0


def test_released_app_offline_queue_can_be_sent_again(weights):
    for _ in range(2):
        weights.old_save(92.5, 9, 30)
        weights.old_save(93.0, 20, 5)
    assert len(weights.all()) == 2
    # 같은 시각의 값을 고쳐 다시 저장하면 바뀐다.
    weights.old_save(92.0, 20, 5)
    assert weights.all() == [(DAY, "09:30:00", 92.5), (DAY, "20:05:00", 92.0)]
    assert weights.daily() == 92.0


def test_resending_the_same_value_does_not_make_later_changes_old(weights):
    """응답을 못 받은 저장이 다시 와도, 그사이 새 앱에서 고치거나 지운 것이 이긴다."""
    weights.old_save(38.6, 7, 42)
    weights.old_save(38.6, 7, 50)
    first, second = weights.api.get(f"{weights.base}/weight-measurements/").json()
    changed_at = ago()
    weights.old_save(38.6, 7, 42)
    weights.old_save(38.6, 7, 50)
    weights.edit(first["id"], 41.0, "07:42:00", edited_at=changed_at)
    weights.remove(second["id"], deleted_at=changed_at)
    assert weights.all() == [(DAY, "07:42:00", 41.0)]
    assert weights.daily() == 41.0


def test_released_app_save_does_not_touch_new_app_measurements(weights):
    weights.add(38.9, "20:00:00")
    weights.old_save(39.5, 20, 0)
    assert weights.all() == [(DAY, "20:00:00", 38.9), (DAY, "20:00:00", 39.5)]


def test_new_save_changes_what_the_released_app_sees(weights):
    before = weights.old_save(40.0, 8, 0, memo="아침")
    weights.add(38.9, "20:00:00")
    after = weights.api.get(f"{weights.base}/weights/by-date/{DAY}").json()
    assert (after["id"], after["weight"], after["memo"]) == (before["id"], 38.9, None)
    assert len(weights.api.get(f"{weights.base}/weights/").json()) == 1


@pytest.mark.parametrize("hour, minute", [(24, 0), ("9", "30"), (9, None), (9.5, 0)])
def test_strange_time_from_released_app_is_still_accepted(weights, hour, minute):
    weights.old_save(92.5, hour, minute)
    assert weights.all() == [(DAY, None, 92.5)]


def test_released_app_delete_empties_the_day(weights, pet, sql):
    weights.old_save(92.5, 9, 30)
    weights.add(93.0, "20:00:00")
    add_shelter(sql, pet, 91.0, "07:00")
    weights.add(90.0, "20:00:00", recorded_date="2026-12-08")

    assert weights.api.delete(f"{weights.base}/weights/by-date/{DAY}").status_code == 204
    assert weights.daily() is None
    assert weights.all() == [("2026-12-08", "20:00:00", 90.0)]
    assert weights.api.delete(f"{weights.base}/weights/by-date/{DAY}").status_code == 404


def test_deleting_a_bird_removes_its_measurements(weights, sql):
    weights.add(38.9, "20:00:00")
    assert weights.api.delete(weights.base).status_code == 204
    assert sql("SELECT count(*) AS n FROM weight_measurements") == [{"n": 0}]


# ── 기존 기록 옮기기 ──────────────────────────────────────────────────

def test_row_written_by_old_server_during_deploy_becomes_unknown_time(weights, pet, sql):
    def old_server_saves(day, weight):
        sql("""INSERT INTO weight_records (id, pet_id, recorded_date, weight, memo, created_at, updated_at)
               VALUES (gen_random_uuid(), CAST(:pet AS uuid), CAST(:day AS text)::date, :weight, '메모', now(), now())""",
            pet=pet["id"], day=day, weight=weight)

    old_server_saves("2026-12-08", 40.0)
    assert weights.all() == [("2026-12-08", None, 40.0)]
    old_server_saves(DAY, 39.0)
    weights.add(38.9, "20:00:00")
    assert weights.all(start=DAY) == [(DAY, None, 39.0), (DAY, "20:00:00", 38.9)]


def test_existing_records_move_without_invented_times(weights, pet, sql):
    """023 이전 DB에 있던 기록이 시각 모름 측정이 되고 대표값은 그대로다."""
    weights.old_save(92.5, 9, 30, memo="아침")
    weights.old_save(90.0, day="2026-12-01")
    migrate = "from alembic.config import main; main()"
    for step in (["downgrade", "022"], ["upgrade", "head"]):
        done = subprocess.run([sys.executable, "-I", "-c", migrate, *step], cwd=BACKEND, capture_output=True, text=True)
        assert done.returncode == 0, done.stderr

    assert weights.all() == [("2026-12-01", None, 90.0), (DAY, None, 92.5)]
    moved = weights.api.get(f"{weights.base}/weight-measurements/", params={"start": DAY}).json()[0]
    assert moved["memo"] == "아침"
    assert weights.daily() == 92.5
    # 옮긴 날에 새로 재면 새 측정이 대표가 되고 옛 값도 남는다.
    weights.add(91.0, "07:00:00")
    assert weights.daily() == 91.0
    assert len(weights.all(start=DAY)) == 2


@pytest.fixture
def old_server(pet, sql):
    """이전 서버의 저장. 대표값만 바꾸고 시:분은 버린다."""
    def save(day, weight, memo=None):
        sql("""INSERT INTO weight_records (id, pet_id, recorded_date, weight, memo, created_at, updated_at)
               VALUES (gen_random_uuid(), CAST(:pet AS uuid), CAST(:day AS text)::date, :weight, :memo, now(), now())
               ON CONFLICT ON CONSTRAINT uq_weight_pet_date DO UPDATE SET weight = :weight, memo = :memo""",
            pet=pet["id"], day=day, weight=weight, memo=memo)
    return save


def test_changes_by_the_old_server_reach_the_measurements(weights, pet, sql, old_server, tmp_path):
    """이전 서버는 weight_records만 바꾼다. 다시 새 서버로 넘어온 뒤 스크립트로 맞춘다."""
    for day in ("2026-12-01", "2026-12-02", "2026-12-04"):
        weights.old_save(90.0, day=day)
    weights.old_save(80.0, 7, 0, day="2026-12-03")
    weights.old_save(90.0, 20, 0, day="2026-12-03")
    add_shelter(sql, pet, 91.0, "06:00:00")
    asyncio.run(_refresh(pet, DAY))
    assert asyncio.run(align_weights.run()) == 0

    old_server("2026-12-01", 95.0)
    sql("DELETE FROM weight_records WHERE recorded_date = '2026-12-02'")
    old_server("2026-12-03", 85.0)
    old_server("2026-12-04", 0)     # 잰 체중이 아니다
    old_server(DAY, 88.0)

    before = weights.all()
    assert asyncio.run(align_weights.run()) == 5
    assert weights.all() == before  # 보여 주기만 한다

    assert asyncio.run(align_weights.run(tmp_path / "before")) == 5
    assert weights.all() == [
        ("2026-12-01", None, 90.0), ("2026-12-01", None, 95.0),
        ("2026-12-03", None, 85.0), ("2026-12-03", "07:00:00", 80.0), ("2026-12-03", "20:00:00", 90.0),
        ("2026-12-04", None, 90.0),
        (DAY, None, 88.0), (DAY, "06:00:00", 91.0),
    ]
    assert [weights.daily(d) for d in ("2026-12-01", "2026-12-02", "2026-12-03", "2026-12-04", DAY)] == [
        95.0, None, 85.0, 90.0, 88.0]
    assert asyncio.run(align_weights.run(tmp_path / "again")) == 0


def test_following_the_old_server_keeps_what_was_measured(weights, old_server, tmp_path):
    """옛 서버에서는 저녁에 다시 잰 값이 아침 값의 줄을 바꾼다."""
    morning = weights.add(38.9, "07:00:00", memo="아침")
    old_server(DAY, 38.2, memo="저녁")
    phone_edit = ago()

    backup = tmp_path / "before"
    assert asyncio.run(align_weights.run(backup)) == 1
    assert weights.all() == [(DAY, None, 38.2), (DAY, "07:00:00", 38.9)]
    assert weights.daily() == 38.2
    kept = [json.loads(line) for line in backup.read_text().splitlines()]
    assert [(row["table"], row["weight"], row["memo"]) for row in kept] == [
        ("weight_records", 38.2, "저녁"), ("weight_measurements", 38.9, "아침")]
    assert kept[1]["id"] == morning["id"] and kept[1]["measured_time"] == "07:00:00"

    # 맞추기 전에 휴대폰에서 고친 것이 늦게 도착해도 받는다.
    assert weights.edit(morning["id"], 39.0, "07:10:00", edited_at=phone_edit)["weight"] == 39.0


def test_a_save_while_following_the_old_server_wins(weights, old_server, tmp_path, monkeypatch):
    m = weights.add(38.9, "07:00:00")
    old_server(DAY, 38.2)
    lock = weight_service.lock_weights

    async def edited_just_before(db, pet_id):
        monkeypatch.setattr(weight_service, "lock_weights", lock)
        weights.edit(m["id"], 41.0, "07:00:00")
        await lock(db, pet_id)

    monkeypatch.setattr(weight_service, "lock_weights", edited_just_before)
    asyncio.run(align_weights.run(tmp_path / "before"))
    assert weights.all() == [(DAY, "07:00:00", 41.0)] and weights.daily() == 41.0


async def _refresh(pet, day):
    async with async_session_factory() as db:
        await weight_service.refresh_daily(db, UUID(pet["id"]), date.fromisoformat(day))
        await db.commit()


# ── 수정과 삭제 ───────────────────────────────────────────────────────

def test_editing_moves_the_daily_value_but_not_when_it_was_entered(weights, sql):
    first = weights.add(38.6, "07:42:00")
    last = weights.add(38.9, "20:12:00", memo="저녁")
    entered = "SELECT entered_at, utc_offset_minutes FROM weight_measurements WHERE id = CAST(:id AS uuid)"
    before = sql(entered, id=last["id"])

    edited = weights.edit(last["id"], 39.4, "20:30:00")
    assert (edited["weight"], edited["measured_time"], edited["memo"]) == (39.4, "20:30:00", "저녁")
    assert weights.daily() == 39.4
    assert sql(entered, id=last["id"]) == before
    # 시각을 고쳐 다른 측정이 그날의 마지막이 된다.
    weights.edit(last["id"], 39.4, "06:00:00")
    assert weights.daily() == 38.6
    assert [m[1] for m in weights.all()] == ["06:00:00", "07:42:00"] and first["weight"] == 38.6


def test_deleting_the_daily_value_picks_the_next(weights, sql, pet):
    add_shelter(sql, pet, 40.2, "05:00:00")
    kept, last = weights.add(38.6, "07:42:00"), weights.add(38.9, "20:12:00")
    weights.remove(last["id"])
    assert weights.daily() == 38.6
    weights.remove(kept["id"])
    assert weights.daily() == 40.2
    weights.remove(kept["id"])  # 응답을 못 받아 다시 보낸다.
    shelter = weights.api.get(f"{weights.base}/weight-measurements/").json()[0]
    assert shelter["source"] == "shelter"
    weights.edit(shelter["id"], 30, status=409)
    weights.remove(shelter["id"])
    assert weights.daily() is None and weights.all() == []
    # 쉼터 측정은 지우지 않고 뺀다.
    assert sql("SELECT count(*) FROM weight_measurements WHERE pet_id = CAST(:pet AS uuid)", pet=pet["id"])[0]["count"] == 1


def test_late_save_or_edit_does_not_bring_back_a_deleted_measurement(weights):
    sent = weights.add(38.9, "20:00:00")
    weights.remove(sent["id"])
    never_arrived = str(uuid4())
    weights.remove(never_arrived)
    for id in (sent["id"], never_arrived):
        r = weights.api.post(f"{weights.base}/weight-measurements/", json=measurement(38.9, "20:00:00", id=id))
        assert r.status_code == 410
        weights.edit(id, 40, status=410)
    assert weights.all() == [] and weights.daily() is None
    weights.edit(str(uuid4()), 40, status=404)


def test_the_latest_edit_wins_whatever_the_arrival_order(weights):
    m = weights.add(38.9, "20:00:00")
    weights.edit(m["id"], 39.5, "20:00:00", edited_at=ago(minutes=1))
    assert weights.edit(m["id"], 37.0, "20:00:00", edited_at=ago(minutes=9))["weight"] == 39.5
    weights.remove(m["id"], deleted_at=ago(minutes=5))
    assert weights.daily() == 39.5
    # 앞서가는 시계가 다음 수정을 막지 않는다.
    weights.edit(m["id"], 39.7, "20:00:00", edited_at=(datetime.now(timezone.utc) + timedelta(days=2)).isoformat())
    assert weights.edit(m["id"], 39.9, "20:00:00")["weight"] == 39.9


def test_offline_edit_of_an_unsent_measurement_arrives_as_one_save(weights):
    offline = {"entered_at": ago(hours=3)}
    m = weights.add(38.9, "20:00:00", **offline)
    # 저장은 도착했지만 응답을 못 받은 앱이, 그사이 고친 값으로 다시 보낸다.
    assert weights.add(39.4, "20:10:00", id=m["id"], edited_at=ago(hours=2), **offline)["weight"] == 39.4
    assert weights.all() == [(DAY, "20:10:00", 39.4)] and weights.daily() == 39.4
    weights.add(38.9, "20:00:00", id=m["id"], **offline)
    assert weights.daily() == 39.4
    fresh = weights.add(41, edited_at=ago(hours=1), **offline)
    assert datetime.fromisoformat(fresh["updated_at"]) < datetime.now(timezone.utc) - timedelta(minutes=59)


def test_released_app_reads_edits_and_its_saves_still_win_for_their_time(weights):
    weights.old_save(38.0, 9, 0)
    old_one = weights.api.get(f"{weights.base}/weight-measurements/").json()[0]
    weights.edit(old_one["id"], 38.5, "09:00:00")
    assert weights.daily() == 38.5
    weights.old_save(38.2, 9, 0)
    assert weights.all() == [(DAY, "09:00:00", 38.2)]
    # 출시된 앱이 그날을 지우면 늦은 수정이 되살리지 않는다.
    assert weights.api.delete(f"{weights.base}/weights/by-date/{DAY}").status_code == 204
    weights.edit(old_one["id"], 40, status=410)


def test_other_users_measurements_cannot_be_changed(weights, new_user, new_pet):
    m = weights.add(38.9, "20:00:00")
    stranger = new_user()
    theirs = Weights(stranger, new_pet(stranger))
    theirs.edit(m["id"], 1, status=404)
    theirs.remove(m["id"])
    Weights(stranger, {"id": weights.base.split("/")[-1]}).remove(m["id"], status=404)
    assert weights.daily() == 38.9
    weights.edit(m["id"], 39.0, "20:00:00")  # 남이 적은 삭제 표시에 막히지 않는다.
    assert weights.daily() == 39.0


def test_edit_and_delete_from_two_devices_at_once_agree(weights):
    ids = [weights.add(38 + i / 10, f"{8 + i:02}:00:00")["id"] for i in range(6)]
    with ThreadPoolExecutor(6) as pool:
        list(pool.map(lambda i: weights.remove(ids[i]) if i % 2 else weights.edit(ids[i], 50 + i, f"{8 + i:02}:00:00"),
                      range(6)))
    assert [m[2] for m in weights.all()] == [50.0, 52.0, 54.0] and weights.daily() == 54.0
