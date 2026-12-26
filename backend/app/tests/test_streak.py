"""연속 기록: 언제 늘고 언제 끊기는지. 앱이 받는 응답으로 확인한다."""
from datetime import datetime, timedelta, timezone
from uuid import uuid4

import pytest

from app.services import streak_service

SEOUL, LA, HONOLULU = 540, -480, -600


class Bird:
    """새 한 마리의 체중 기록. 시각은 모두 그때 기기에 보이는 시각이다."""

    def __init__(self, api, pet):
        self.api, self.base = api, f"/pets/{pet['id']}"

    def weigh(self, entered, offset=SEOUL, day=None):
        """`entered`(기기 시각)에 입력한다. `day`를 주면 그 날짜의 기록으로 넣는다."""
        body = {"id": str(uuid4()), "recorded_date": day or entered[:10], "weight": 38.9,
                "entered_at": instant(entered, offset).isoformat(), "utc_offset_minutes": offset}
        r = self.api.post(f"{self.base}/weight-measurements/", json=body)
        assert r.status_code == 201, r.text

    def weigh_daily(self, first, last):
        for day in range(first, last + 1):
            self.weigh(f"2026-12-{day:02} 20:00")

    def delete_day(self, day):
        assert self.api.delete(f"{self.base}/weights/by-date/{day}").status_code == 204

    def delete(self):
        assert self.api.delete(self.base).status_code == 204


def instant(local, offset):
    return datetime.fromisoformat(local).replace(tzinfo=timezone(timedelta(minutes=offset)))


@pytest.fixture
def bird(user, pet):
    return Bird(user, pet)


@pytest.fixture
def streak(user, monkeypatch):
    """`now`(기기 시각)에 앱을 열었을 때의 연속 기록."""
    def read(now, offset=SEOUL, zone="Asia/Seoul", api=user):
        monkeypatch.setattr(streak_service, "_now", lambda: instant(now, offset).astimezone(timezone.utc))
        if zone:
            assert api.put("/users/me/notification-settings", json={"timezone": zone}).status_code == 200
        r = api.get("/users/me/streak")
        assert r.status_code == 200, r.text
        return r.json()

    return read


# ── 하루 한 번 ───────────────────────────────────────────────────────

def test_nothing_recorded(streak, pet):
    assert streak("2026-12-09 12:00") == {
        "current": 0, "best": 0, "last_run": None, "recent_days": [], "last_weighed": {},
        "has_uncounted_history": False}


def test_first_weight_of_the_day_counts_once_whichever_bird(streak, bird, user, new_pet):
    other = Bird(user, new_pet(user))
    bird.weigh("2026-12-08 20:00")
    bird.weigh("2026-12-09 08:00")
    assert streak("2026-12-09 08:01")["current"] == 2
    bird.weigh("2026-12-09 20:00")
    other.weigh("2026-12-09 20:05")
    assert streak("2026-12-09 20:06")["current"] == 2
    # 다음 날은 다른 새만 재도 이어진다.
    other.weigh("2026-12-10 20:00")
    after = streak("2026-12-10 20:01")
    assert (after["current"], after["best"]) == (3, 3)
    assert after["last_weighed"] == {
        bird.base[6:]: "2026-12-09", other.base[6:]: "2026-12-10"}


def test_stays_until_the_next_day_ends_and_best_remains(streak, bird):
    bird.weigh_daily(1, 5)
    assert streak("2026-12-06 23:59")["current"] == 5
    ended = streak("2026-12-07 00:00")
    assert (ended["current"], ended["best"], ended["last_run"]["length"]) == (0, 5, 5)
    bird.weigh("2026-12-07 09:00")
    again = streak("2026-12-07 09:01")
    assert (again["current"], again["best"]) == (1, 5)
    assert again["recent_days"][-2:] == ["2026-12-05", "2026-12-07"]


def test_other_people_do_not_share_a_streak(streak, bird, new_user, client):
    bird.weigh("2026-12-09 20:00")
    assert streak("2026-12-09 20:01", api=new_user())["current"] == 0
    assert client.get("/users/me/streak").status_code in (401, 403)


# ── 자정, 오프라인, 지난 날짜 ──────────────────────────────────────────

def test_minutes_around_midnight_are_two_days(streak, bird):
    # UTC로는 같은 날이다.
    bird.weigh("2026-12-08 23:59")
    bird.weigh("2026-12-09 00:01")
    assert streak("2026-12-09 00:02")["current"] == 2


def test_record_made_on_time_counts_even_when_sent_late(streak, bird):
    bird.weigh("2026-12-07 20:00")
    bird.weigh("2026-12-10 20:00")
    assert streak("2026-12-10 20:01")["current"] == 1
    # 8일과 9일에 오프라인으로 적은 기록이 이제 도착한다.
    bird.weigh("2026-12-09 20:00")
    bird.weigh("2026-12-08 20:00")
    assert streak("2026-12-10 20:02")["current"] == 4


@pytest.mark.parametrize("entered", ["2026-12-09 00:01", "2026-12-09 20:00"])
def test_filling_in_a_past_day_does_not_count(streak, bird, entered):
    bird.weigh("2026-12-07 20:00")
    bird.weigh(entered, day="2026-12-08")
    bird.weigh("2026-12-09 20:30")
    after = streak("2026-12-09 20:31")
    assert (after["current"], after["best"]) == (1, 1)
    assert after["recent_days"] == ["2026-12-07", "2026-12-09"]


def test_date_from_a_clock_far_ahead_is_not_counted(streak, bird):
    bird.weigh("2026-12-08 20:00")
    ahead = (datetime.now() + timedelta(days=400)).strftime("%Y-%m-%d 20:00")
    bird.weigh(ahead)
    bird.weigh("2026-12-09 20:00")
    assert streak("2026-12-09 20:01")["current"] == 2


# ── 시간대 이동 ───────────────────────────────────────────────────────

def test_day_is_the_device_day_not_the_server_day(streak, bird):
    # 서울 아침 7시는 UTC로 전날이고, LA 저녁 8시는 UTC로 다음 날이다.
    bird.weigh("2026-12-08 07:00")
    bird.weigh("2026-12-09 07:00")
    assert streak("2026-12-09 07:01")["recent_days"] == ["2026-12-08", "2026-12-09"]


def test_flying_west_repeats_a_day_and_counts_it_once(streak, bird):
    bird.weigh("2026-12-09 08:00")
    bird.weigh("2026-12-10 08:00")
    # 서울에서 10일 낮에 떠나 LA에 9일 저녁, 10일 아침을 다시 맞는다.
    bird.weigh("2026-12-09 20:00", LA)
    bird.weigh("2026-12-10 20:00", LA)
    assert streak("2026-12-10 21:00", LA, "America/Los_Angeles")["current"] == 2
    bird.weigh("2026-12-11 20:00", LA)
    assert streak("2026-12-11 21:00", LA, "America/Los_Angeles")["current"] == 3


def test_flying_east_over_a_calendar_day_keeps_the_streak(streak, bird):
    bird.weigh("2026-12-08 20:00", LA)
    bird.weigh("2026-12-09 20:00", LA)
    # 9일 밤 비행기로 떠나 서울에 11일 새벽에 내린다. 달력의 10일은 비행기 안에서 지났다.
    landed = streak("2026-12-11 05:30")
    assert landed["current"] == 2
    bird.weigh("2026-12-11 08:00")
    assert streak("2026-12-11 08:01")["current"] == 3


def test_missing_a_whole_day_while_travelling_ends_the_streak(streak, bird):
    bird.weigh("2026-12-08 08:00", LA)
    bird.weigh("2026-12-11 20:00")
    assert streak("2026-12-11 20:01")["current"] == 1


def test_skipping_a_day_without_travelling_ends_the_streak(streak, bird):
    bird.weigh("2026-12-08 23:59")
    bird.weigh("2026-12-10 00:01")
    assert streak("2026-12-10 00:02")["current"] == 1


def test_today_follows_the_last_record_when_the_timezone_is_unknown(streak, bird):
    bird.weigh("2026-12-08 20:00", HONOLULU)
    # 호놀룰루는 아직 9일이지만 UTC로는 10일이다.
    assert streak("2026-12-09 21:00", HONOLULU, zone=None)["current"] == 1
    assert streak("2026-12-10 00:00", HONOLULU, zone=None)["current"] == 0


# ── 지우기 ──────────────────────────────────────────────────────────

def test_deleting_every_record_of_a_day_recounts(streak, bird, user, new_pet):
    other = Bird(user, new_pet(user))
    bird.weigh_daily(5, 9)
    other.weigh("2026-12-07 21:00")
    bird.delete_day("2026-12-07")
    assert streak("2026-12-09 21:00")["current"] == 5  # 다른 새의 기록이 남아 있다
    other.delete_day("2026-12-07")
    after = streak("2026-12-09 21:00")
    assert (after["current"], after["best"]) == (2, 2)
    # 지운 지난 날을 다시 채워도 살아나지 않는다.
    bird.weigh("2026-12-09 21:05", day="2026-12-07")
    assert streak("2026-12-09 21:06")["current"] == 2


def test_deleting_today_takes_today_back(streak, bird):
    bird.weigh_daily(8, 9)
    bird.delete_day("2026-12-09")
    assert streak("2026-12-09 21:00")["current"] == 1
    bird.weigh("2026-12-09 21:01")
    assert streak("2026-12-09 21:02")["current"] == 2


def test_deleting_a_bird_keeps_the_streak(streak, bird, user, new_pet, sql):
    other = Bird(user, new_pet(user))
    bird.weigh_daily(1, 4)
    bird.weigh_daily(6, 8)
    bird.weigh("2026-12-08 21:00")
    other.weigh("2026-12-08 20:00")
    other.weigh("2026-12-09 20:00")
    before = streak("2026-12-09 21:00")
    assert (before["current"], before["best"]) == (4, 4)

    bird.delete()
    after = streak("2026-12-09 21:00")
    assert after["last_weighed"].keys() == {other.base[6:]}
    assert {k: v for k, v in after.items() if k != "last_weighed"} == {
        k: v for k, v in before.items() if k != "last_weighed"}
    # 마지막 새를 지워도 같고, 다음에 등록한 새로 이어 간다.
    other.delete()
    assert streak("2026-12-09 21:00")["current"] == 4
    Bird(user, new_pet(user)).weigh("2026-12-10 20:00")
    grown = streak("2026-12-10 20:01")
    assert (grown["current"], grown["best"]) == (5, 5)
    # 체중이나 새는 남기지 않는다.
    assert sql("SELECT * FROM kept_streak_days LIMIT 1")[0].keys() == {
        "user_id", "recorded_date", "entered_at", "utc_offset_minutes"}


def test_a_day_deleted_by_hand_does_not_come_back_with_the_bird(streak, bird, user, new_pet):
    """새를 지울 때 남는 것은 그때까지 센 날뿐이다."""
    other = Bird(user, new_pet(user))
    bird.weigh_daily(5, 9)
    bird.weigh("2026-12-09 20:30", day="2026-12-04")  # 나중에 채운 날
    bird.delete_day("2026-12-07")
    bird.delete()
    after = streak("2026-12-09 21:00")
    assert (after["current"], after["best"], after["recent_days"]) == (
        2, 2, ["2026-12-05", "2026-12-06", "2026-12-08", "2026-12-09"])
    # 남은 새의 날을 손으로 지우면 전처럼 빠진다.
    other.weigh("2026-12-10 20:00")
    assert streak("2026-12-10 20:01")["current"] == 3
    other.delete_day("2026-12-10")
    assert streak("2026-12-10 20:01")["current"] == 2


def test_deleting_a_bird_after_travelling_keeps_the_streak(streak, bird):
    bird.weigh("2026-12-08 08:00", LA)
    bird.weigh("2026-12-09 20:00", LA)
    bird.weigh("2026-12-11 08:00")
    bird.weigh("2026-12-11 20:00")
    before = streak("2026-12-11 21:00")
    assert before["current"] == 3
    bird.delete()
    assert streak("2026-12-11 21:00")["last_run"] == before["last_run"]


# ── 입력한 순간을 모르는 기록, 쉼터 ──────────────────────────────────────

def test_records_from_released_apps_are_not_counted(streak, bird, user):
    for day in ("2026-12-07", "2026-12-08", "2026-12-09"):
        r = user.post(f"{bird.base}/weights/", json={
            "recorded_date": day, "weight": 38.9, "recorded_hour": 20, "recorded_minute": 0})
        assert r.status_code == 201
    before = streak("2026-12-09 20:30")
    assert (before["current"], before["best"], before["has_uncounted_history"]) == (0, 0, True)
    assert before["last_weighed"] == {bird.base[6:]: "2026-12-09"}
    # 새 앱에서 처음 기록한 날이 1일째다.
    bird.weigh("2026-12-09 21:00")
    assert streak("2026-12-09 21:01")["current"] == 1


@pytest.mark.parametrize("entered, excluded, counted", [
    ("2026-12-09 07:42", False, 1),   # 새가 앉은 순간이 입력한 순간이다
    ("2026-12-09 07:42", True, 0),    # 보호자가 뺀 측정
    (None, False, 0),
])
def test_shelter_reading_alone_counts_when_its_moment_is_known(streak, pet, sql, entered, excluded, counted):
    sql("""INSERT INTO weight_measurements (id, pet_id, recorded_date, measured_time, weight, source, excluded_at,
                                            entered_at, utc_offset_minutes, created_at)
           VALUES (gen_random_uuid(), CAST(:pet AS uuid), '2026-12-09', '07:42', 38.6, 'shelter',
                   CASE WHEN :excluded THEN now() END, :entered, CASE WHEN :known THEN 540 END, now())""",
        pet=pet["id"], excluded=excluded, known=entered is not None,
        entered=entered and instant(entered, SEOUL))
    assert streak("2026-12-09 12:00")["current"] == counted
