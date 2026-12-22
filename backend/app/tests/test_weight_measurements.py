"""체중 측정과 하루 대표값. 화면이 아니라 앱이 받는 응답으로 확인한다."""
import asyncio
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from datetime import date
from uuid import UUID, uuid4

import pytest

from app.database import async_session_factory
from app.services import weight_service
from app.tests.conftest import BACKEND

DAY = "2026-12-09"


def measurement(weight, time=None, **fields):
    return {"id": str(uuid4()), "recorded_date": DAY, "measured_time": time, "weight": weight,
            "entered_at": f"{DAY}T21:00:00+09:00", "utc_offset_minutes": 540, **fields}


class Weights:
    """한 새의 체중을 새 앱(add, all)과 출시된 앱(old_*)이 보는 대로 다룬다."""

    def __init__(self, api, pet):
        self.api, self.base = api, f"/pets/{pet['id']}"

    def add(self, weight, time=None, **fields):
        r = self.api.post(f"{self.base}/weight-measurements/", json=measurement(weight, time, **fields))
        assert r.status_code == 201, r.text
        return r.json()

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
