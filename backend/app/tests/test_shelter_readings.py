"""쉼터 측정의 새 추정, 물어보기, 옮기기와 빼기, 쉼터 알림."""
import asyncio
from datetime import datetime, timedelta, timezone
from uuid import uuid4

import pytest

from app.services.shelter_alert_service import queue_due_alerts
from app.tests.test_shelters import (  # noqa: F401  fixture도 함께 쓴다
    SEOUL, claim, daily, device, measurements, new_device, owned_for, switch, weigh,
)

DAY = 86_400


@pytest.fixture
def second(user, new_pet, pet, device):
    """쉼터를 함께 쓰는 두 번째 새. 열흘 전에 68.0g이었다."""
    bird = new_pet(user, name="보리")
    weigh(user, bird, 68.0)
    use(user, device, pet, bird)
    return bird


def use(user, device, *pets):
    r = user.put(f"/shelters/{device.id}/birds", json={"pet_ids": [p["id"] for p in pets]})
    assert r.status_code == 200, r.text


def send(device, *weights, **reading):
    r = device.send(*(device.reading(w, **reading) for w in weights))
    assert r.status_code == 200, r.text
    return r.json()["results"]


def questions(user):
    r = user.get("/shelters/questions")
    assert r.status_code == 200, r.text
    return r.json()


def asked(user):
    """질문마다 묶인 무게."""
    return [[r["weight"] for r in q["readings"]] for q in questions(user)]


def reading_ids(user, question=0):
    return [r["id"] for r in questions(user)[question]["readings"]]


def set_bird(user, ids, before, after):
    return user.put("/shelters/readings/bird", json={
        "reading_ids": ids, "from_pet_id": before and before["id"], "to_pet_id": after and after["id"]})


def restore(user, ids):
    return user.put("/shelters/readings/restore", json={"reading_ids": ids})


def listed(user):
    """쉼터의 측정 목록: (무게, 새, 뺐는지)."""
    return [(r["weight"], r["pet_id"], r["excluded"]) for r in user.get("/shelters/readings").json()]


def by_hand(user, pet, weight):
    now = datetime.now(SEOUL)
    r = user.post(f"/pets/{pet['id']}/weight-measurements/", json={
        "id": str(uuid4()), "recorded_date": now.date().isoformat(), "measured_time": "00:00:00", "weight": weight,
        "entered_at": now.isoformat(), "utc_offset_minutes": 540})
    assert r.status_code == 201, r.text


# ── 추정 ──────────────────────────────────────────────────────────────

@pytest.mark.parametrize("weight, bird", [
    (38.6, "pet"), (41.0, "pet"), (36.0, "pet"), (68.0, "second"), (63.0, "second"),
    (52.4, None),   # 두 새의 사이
    (43.0, None),   # 콩이가 이렇게 늘었으면 보호자가 알아야 한다
    (106.6, None),  # 두 마리가 함께
    (8.0, None),    # 장난감
    (900.0, None),  # 손
])
def test_the_bird_is_guessed_from_recent_weight(user, pet, second, device, weight, bird):
    assert send(device, weight) == ["saved" if bird else "waiting"]
    saved = {"pet": [m["weight"] for m in measurements(user, pet)],
             "second": [m["weight"] for m in measurements(user, second)]}
    assert saved == {"pet": [], "second": [], **({bird: [weight]} if bird else {})}
    assert asked(user) == ([] if bird else [[weight]])


def test_similar_birds_are_always_asked_about(user, pet, second, device):
    weigh(user, second, 42.0, days_ago=5)
    assert send(device, 38.6, 42.0, 40.0) == ["waiting"] * 3


def test_a_bird_that_shrank_is_not_taken_for_its_lighter_friend(user, pet, second, device):
    weigh(user, second, 46.0, days_ago=5)
    # 46g이던 새가 18% 줄면 37.7g이다. 콩이(38.6g)와 비슷하지만 콩이라고 하지 않는다.
    assert send(device, 37.7) == ["waiting"]


def test_two_birds_together_are_not_taken_for_a_third(user, new_pet, pet, second, device):
    big = new_pet(user)
    weigh(user, big, 104.0)
    use(user, device, pet, second, big)
    assert send(device, 105.0) == ["waiting"]


def test_a_bird_without_a_recent_weight_makes_everything_uncertain(user, new_pet, pet, second, device):
    never_weighed = new_pet(user)
    use(user, device, pet, second, never_weighed)
    assert send(device, 38.6) == ["waiting"]
    weigh(user, never_weighed, 20.0, days_ago=40)
    assert send(device, 38.7) == ["waiting"]
    weigh(user, never_weighed, 20.0, days_ago=20)
    assert send(device, 38.8) == ["saved"]


def test_even_a_single_bird_is_asked_once_when_nothing_is_known(user, new_pet, pet, device):
    use(user, device, new := new_pet(user))
    assert send(device, 90.0) == ["waiting"]
    assert questions(user)[0]["birds"] == [{"pet_id": new["id"], "recent_weight": None}]
    assert set_bird(user, reading_ids(user), None, new).status_code == 200
    assert send(device, 91.0) == ["saved"]
    assert send(device, 300.0) == ["waiting"]


def test_late_readings_are_compared_with_the_weight_of_that_time(user, new_pet, device, owned_for):
    chick = new_pet(user)
    use(user, device, chick)
    owned_for(20)
    weigh(user, chick, 30.0, days_ago=12)
    weigh(user, chick, 45.0, days_ago=1)
    # 순서가 뒤섞여 와도 잰 순서로 정한다. 하루하루는 10% 안이다.
    results = device.send(device.reading(35.0, age=9 * DAY), device.reading(32.5, age=10 * DAY),
                          device.reading(32.0, age=60)).json()["results"]
    assert results == ["saved", "saved", "waiting"]


# ── 물어보기 ────────────────────────────────────────────────────────────

def test_an_undecided_reading_counts_for_nothing(user, pet, second, device):
    before = [user.get(f"/pets/{p['id']}/health-state/").json() for p in (pet, second)]
    assert send(device, 52.4) == ["waiting"]
    for p in (pet, second):
        assert measurements(user, p) == [] and daily(user, p) == {}
        assert "52.4" not in user.get(f"/reports/vet-summary/{p['id']}").text
    assert [user.get(f"/pets/{p['id']}/health-state/").json() for p in (pet, second)] == before
    streak = user.get("/users/me/streak").json()
    assert (streak["current"], streak["last_run"]) == (0, None)


def test_answering_puts_the_reading_in_that_birds_records(user, pet, second, device):
    send(device, 52.4)
    [q] = questions(user)
    assert q["shelter_id"] == device.id
    assert q["birds"] == [{"pet_id": pet["id"], "recent_weight": 38.6},
                          {"pet_id": second["id"], "recent_weight": 68.0}]
    ids = reading_ids(user)
    for _ in range(2):  # 답을 못 받아 다시 보내도 같다
        assert set_bird(user, ids, None, second).json() == {"applied": ids, "skipped": []}
    assert questions(user) == []
    assert list(daily(user, second).values()) == [52.4] and daily(user, pet) == {}
    assert user.get(f"/pets/{second['id']}/health-state/").json()["last_weight"] == 52.4
    assert user.get("/users/me/streak").json()["current"] == 1

    # 다른 휴대폰에 남아 있던 질문의 늦은 답은 앞선 답을 바꾸지 않는다.
    assert set_bird(user, ids, None, pet).json() == {"applied": [], "skipped": ids}
    assert set_bird(user, ids, None, None).json() == {"applied": [], "skipped": ids}
    assert daily(user, pet) == {}


def test_none_of_them_is_never_asked_again(user, pet, second, device):
    toy = device.reading(52.4)
    device.send(toy)
    ids = reading_ids(user)
    for _ in range(2):
        assert set_bird(user, ids, None, None).json() == {"applied": ids, "skipped": []}
    assert device.send(toy).json() == {"results": ["duplicate"]}
    assert questions(user) == []
    assert set_bird(user, ids, None, pet).json() == {"applied": [], "skipped": ids}
    assert daily(user, pet) == daily(user, second) == {}


def test_deleting_a_bird_takes_its_readings_and_keeps_the_question(user, pet, second, device, sql):
    kept, excluded = device.reading(38.6), device.reading(38.7)
    assert device.send(kept, excluded).json() == {"results": ["saved", "saved"]}
    out = next(r["id"] for r in user.get("/shelters/readings").json() if r["weight"] == 38.7)
    assert set_bird(user, [out], pet, None).json()["applied"] == [out]
    assert send(device, 52.4) == ["waiting"]
    ids = reading_ids(user)

    # 뺀 것까지 지워지고, 아직 정하지 않은 것은 남은 새에게 묻는다.
    assert user.delete(f"/pets/{pet['id']}").status_code == 204
    assert sql("SELECT weight FROM shelter_readings") == [{"weight": 52.4}]
    assert [b["pet_id"] for b in questions(user)[0]["birds"]] == [second["id"]]
    assert set_bird(user, ids, None, pet).status_code == 404

    # 고를 새가 없으면 묻지 않는다.
    assert user.delete(f"/pets/{second['id']}").status_code == 204
    assert questions(user) == []


def test_a_bird_going_in_and_out_is_one_question(user, pet, second, device, owned_for):
    owned_for(5)
    for i, weight in enumerate([52.4, 52.0, 53.1, 52.6]):
        send(device, weight, age=4 - i)
    send(device, 900.0)          # 무게가 다르면 다른 질문
    send(device, 52.4, age=DAY)  # 날이 다르면 다른 질문
    assert asked(user) == [[900.0], [52.4, 52.0, 53.1, 52.6], [52.4]]

    # 비슷한 두 새가 섞였으면 나누어 답할 수 있다.
    ids = reading_ids(user, 1)
    set_bird(user, ids[:2], None, pet)
    assert asked(user) == [[900.0], [53.1, 52.6], [52.4]]


def test_questions_wait_until_birds_are_chosen(user, pet, device, sql):
    sql("DELETE FROM shelter_birds")
    assert send(device, 38.6) == ["waiting"]
    assert questions(user) == []
    use(user, device, pet)
    assert asked(user) == [[38.6]]


# ── 옮기기와 빼기 ────────────────────────────────────────────────────────

def test_excluding_picks_the_next_value_and_a_resend_does_not_bring_it_back(user, pet, second, device):
    first, later = device.reading(38.0, age=2), device.reading(39.0, age=1)
    device.send(first, later)
    assert list(daily(user, pet).values()) == [38.0]
    ids = [m["id"] for m in measurements(user, pet)]
    for _ in range(2):
        assert set_bird(user, ids[:1], pet, None).json() == {"applied": ids[:1], "skipped": []}
    assert list(daily(user, pet).values()) == [39.0]
    assert user.get(f"/pets/{pet['id']}/health-state/").json()["last_weight"] == 39.0

    assert set_bird(user, ids[1:], pet, None).status_code == 200
    assert device.send(first, later).json() == {"results": ["duplicate"] * 2}
    assert measurements(user, pet) == [] and daily(user, pet) == {} and questions(user) == []
    assert user.get("/users/me/streak").json()["current"] == 0
    # 뺀 측정은 다른 새로 옮길 수 없다.
    assert set_bird(user, ids, pet, second).json() == {"applied": [], "skipped": sorted(ids)}


def test_an_excluded_reading_stays_listed_and_can_be_restored(user, pet, second, device):
    device.send(device.reading(38.0, age=2), device.reading(39.0, age=1))
    first, later = (m["id"] for m in measurements(user, pet))
    set_bird(user, [first], pet, None)
    assert listed(user) == [(39.0, pet["id"], False), (38.0, pet["id"], True)]
    assert list(daily(user, pet).values()) == [39.0]
    for _ in range(2):
        assert restore(user, [first]).status_code == 204
        assert listed(user) == [(39.0, pet["id"], False), (38.0, pet["id"], False)]
        assert list(daily(user, pet).values()) == [38.0]
    # 하루가 비었다가 돌아와도 건강 상태와 연속 기록이 함께 돌아온다.
    set_bird(user, [first, later], pet, None)
    assert user.get("/users/me/streak").json()["current"] == 0
    restore(user, [first, later])
    assert user.get("/users/me/streak").json()["current"] == 1
    assert user.get(f"/pets/{pet['id']}/health-state/").json()["last_weight"] == 38.0


def test_day_detail_excludes_the_same_way(user, pet, second, device):
    send(device, 38.0)
    [m] = measurements(user, pet)
    path, before_restore = f"/pets/{pet['id']}/weight-measurements/{m['id']}", datetime.now(timezone.utc)
    assert user.delete(path, params={"deleted_at": before_restore.isoformat()}).status_code == 204
    assert listed(user) == [(38.0, pet["id"], True)] and daily(user, pet) == {}
    restore(user, [m["id"]])
    # 다시 넣기 전에 적은 빼기가 늦게 도착해도 되돌아가지 않는다. 다시 넣은 뒤의 빼기는 된다.
    user.delete(path, params={"deleted_at": before_restore.isoformat()})
    assert listed(user) == [(38.0, pet["id"], False)]
    user.delete(path, params={"deleted_at": datetime.now(timezone.utc).isoformat()})
    assert listed(user) == [(38.0, pet["id"], True)]


def test_none_of_them_can_be_taken_back(user, pet, second, device):
    send(device, 52.4)
    ids = reading_ids(user)
    set_bird(user, ids, None, None)
    assert listed(user) == [(52.4, None, True)]
    assert restore(user, ids).status_code == 204
    assert listed(user) == [(52.4, None, False)] and asked(user) == [[52.4]]


def test_excluded_readings_are_listed_however_old(user, pet, device, sql):
    send(device, 38.0, 38.1)
    set_bird(user, [measurements(user, pet)[0]["id"]], pet, None)
    sql("UPDATE shelter_readings SET measured_at = now() - interval '31 days'")
    assert len(listed(user)) == 1 and listed(user)[0][2] is True


def test_an_excluded_value_is_not_used_to_guess(user, pet, device):
    send(device, 41.0)
    set_bird(user, [measurements(user, pet)[0]["id"]], pet, None)
    # 41.0에서는 10% 안이지만 38.6에서는 아니다.
    assert send(device, 43.5) == ["waiting"]


def test_moving_recalculates_the_day_for_both_birds(user, pet, second, device):
    moved, stays = device.reading(38.0, age=2), device.reading(39.0, age=1)
    device.send(moved, stays, device.reading(68.5))
    ids = [m["id"] for m in measurements(user, pet)]
    for _ in range(2):
        assert set_bird(user, ids[:1], pet, second).json() == {"applied": ids[:1], "skipped": []}
    assert list(daily(user, pet).values()) == [39.0]
    assert list(daily(user, second).values()) == [38.0]  # 쉼터 값끼리는 가장 이른 값
    assert device.send(moved).json() == {"results": ["duplicate"]}
    assert [m["weight"] for m in measurements(user, second)] == [38.0, 68.5]

    set_bird(user, ids[1:], pet, second)
    assert daily(user, pet) == {}
    # 옮기기 전 화면에서 늦게 누른 빼기는 옮긴 뒤의 기록을 건드리지 않는다.
    assert set_bird(user, ids, pet, None).json() == {"applied": [], "skipped": sorted(ids)}


def test_a_weight_entered_by_hand_still_wins(user, pet, second, device):
    by_hand(user, second, 70.0)
    send(device, 52.4, 38.6)
    set_bird(user, reading_ids(user), None, second)
    set_bird(user, [measurements(user, pet)[0]["id"]], pet, second)
    assert list(daily(user, second).values()) == [70.0]
    assert len(measurements(user, second)) == 3


def test_only_shelter_readings_can_be_moved(user, pet, second, device):
    by_hand(user, pet, 38.6)
    assert set_bird(user, [measurements(user, pet)[0]["id"]], pet, second).status_code == 404
    assert len(measurements(user, pet)) == 1


# ── 누가 볼 수 있나 ──────────────────────────────────────────────────────

def test_other_users_cannot_see_or_change_readings(user, new_user, new_pet, pet, second, device):
    other = new_user()
    bird = new_pet(other)
    send(device, 52.4, 38.6)
    waiting, saved = reading_ids(user), [measurements(user, pet)[0]["id"]]
    assert questions(other) == []
    assert set_bird(other, waiting, None, bird).status_code == 404
    assert set_bird(other, saved, pet, bird).status_code == 404
    assert set_bird(other, waiting, None, None).status_code == 404
    assert set_bird(user, waiting, None, bird).status_code == 404  # 남의 새에게 넣을 수도 없다
    assert listed(other) == [] and restore(other, saved).status_code == 404
    assert other.put(f"/shelters/{device.id}/alerts", json={"enabled": False}).status_code == 404
    assert asked(user) == [[52.4]] and len(measurements(user, pet)) == 1


def test_readings_stay_with_the_bird_and_not_with_the_next_owner(user, new_user, new_pet, pet, second, device):
    send(device, 52.4, 38.6)
    waiting, saved = reading_ids(user), [measurements(user, pet)[0]["id"]]
    assert user.delete(f"/shelters/{device.id}").status_code == 204
    assert [m["weight"] for m in measurements(user, pet)] == [38.6] and len(daily(user, pet)) == 1
    # 연결을 끊은 뒤에는 이전 주인도 그 쉼터의 측정을 정하거나 옮길 수 없다.
    assert questions(user) == []
    assert set_bird(user, waiting, None, pet).status_code == 404
    assert set_bird(user, saved, pet, second).status_code == 404
    assert listed(user) == [] and restore(user, saved).status_code == 404

    buyer = new_user()
    bird = new_pet(buyer)
    assert claim(buyer, device).status_code == 200
    use(buyer, device, bird)
    assert questions(buyer) == listed(buyer) == measurements(buyer, bird) == []
    [shelter] = buyer.get("/shelters/").json()
    assert shelter["today_count"] == 0
    assert set_bird(buyer, waiting, None, bird).status_code == 404
    assert set_bird(buyer, saved, None, None).status_code == 404
    assert restore(buyer, saved + waiting).status_code == 404


# ── 기기 상태 ────────────────────────────────────────────────────────────

def test_status_shows_connection_battery_and_todays_count(user, pet, device, owned_for, sql):
    owned_for(3)
    device.send(device.reading(38.6), device.reading(900.0), device.reading(38.5, age=DAY),
                battery_percent=72, firmware="1.0.0")
    [s] = user.get("/shelters/").json()
    assert (s["connected"], s["low_battery"], s["battery_percent"], s["firmware"], s["today_count"]) == (
        True, False, 72, "1.0.0", 2)
    device.send(battery_percent=15)
    sql("UPDATE shelters SET last_seen_at = now() - interval '25 hours'")
    [s] = user.get("/shelters/").json()
    assert (s["connected"], s["low_battery"]) == (False, True)
    device.send()  # 측정이 없어도 신호가 오면 다시 연결된 것이다
    assert user.get("/shelters/").json()[0]["connected"] is True


# ── 알림 ──────────────────────────────────────────────────────────────

def seoul(hour, minute=0, days=0):
    # 기기가 방금 보낸 값과 견주므로 오늘 날짜를 쓴다.
    day = datetime.now(SEOUL) + timedelta(days=days)
    return day.replace(hour=hour, minute=minute, second=0, microsecond=0).astimezone(timezone.utc)


@pytest.fixture
def alerts(user, fakes, send_pushes, sql):
    """그 시각의 알림 작업을 돌리고, 이번에 보낸 푸시의 제목을 돌려준다."""
    r = user.put("/users/me/notification-settings", json={"timezone": "Asia/Seoul", "language": "ko"})
    assert r.status_code == 200
    user.post("/users/me/device-token", json={"token": "phone", "platform": "ios", "language": "en"})

    def run(now):
        fakes.pushes.clear()
        sql("UPDATE shelters SET last_seen_at = :now WHERE last_seen_at IS NOT NULL", now=now)
        asyncio.run(queue_due_alerts(now))
        send_pushes()
        return [p["title"] for p in fakes.pushes]

    return run


def test_low_battery_is_told_once_per_discharge(user, device, alerts, fakes):
    device.send(battery_percent=21)
    assert alerts(seoul(12)) == []
    device.send(battery_percent=20)
    assert alerts(seoul(12)) == ["Lopi 쉼터 배터리 20%"]
    assert fakes.pushes[0]["data"]["type"] == "shelter_battery"
    assert fakes.pushes[0]["data"]["shelter_id"] == device.id
    for percent in (21, 19, 22, 5):  # 경계에서 오르내려도 같은 방전이다
        device.send(battery_percent=percent)
        assert alerts(seoul(13)) == []
    device.send(battery_percent=90)
    assert alerts(seoul(14)) == []
    device.send(battery_percent=18)
    assert alerts(seoul(15)) == ["Lopi 쉼터 배터리 18%"]
    assert [n["type"] for n in user.get("/notifications/").json()] == ["shelter_battery"] * 2


def test_nothing_is_sent_at_night_in_the_owners_timezone_and_language(user, device, alerts):
    device.send(battery_percent=15)
    assert alerts(seoul(22)) == alerts(seoul(23, 59)) == alerts(seoul(7, 59, days=1)) == []
    user.put("/users/me/notification-settings", json={"timezone": "America/New_York", "language": "en"})
    assert alerts(seoul(12)) == []  # 뉴욕은 밤이다
    user.put("/users/me/notification-settings", json={"timezone": "Asia/Seoul", "language": "zh"})
    assert alerts(seoul(8, days=1)) == ["Lopi 休息屋电量 15%"]


def test_the_evening_before_ten_is_not_night(device, alerts):
    device.send(battery_percent=15)
    assert alerts(seoul(21, 59)) == ["Lopi 쉼터 배터리 15%"]


def test_charging_before_morning_cancels_the_battery_alert(device, alerts):
    device.send(battery_percent=15)
    assert alerts(seoul(23)) == []
    device.send(battery_percent=80)
    assert alerts(seoul(9, days=1)) == []


def test_questions_are_told_at_most_once_a_day(user, pet, second, device, alerts, sql):
    send(device, 52.4)
    [at] = sql("SELECT to_char(measured_time, 'FMHH12:MI') AS t FROM shelter_readings")
    [title] = alerts(seoul(12))
    assert user.get("/notifications/").json()[0]["data"]["shelter_id"] == device.id
    assert title.endswith(f"{at['t']} 측정 · 누구였나요?")
    send(device, 52.4, 900.0, 53.0)
    assert alerts(seoul(18)) == []
    # 다음 날에도 새 측정이 남아 있으면 모아서 한 번. 이미 알린 것만 남았으면 더 알리지 않는다.
    sql("UPDATE shelter_readings SET received_at = received_at + interval '1 day' WHERE weight = 53.0")
    sql("UPDATE shelters SET question_notified_at = question_notified_at - interval '1 day'")
    assert alerts(seoul(9)) == ["쉼터 측정 4개 · 누구였나요?"]
    sql("UPDATE shelter_readings SET received_at = received_at - interval '3 days'")
    assert alerts(seoul(9, days=1)) == []


def test_answered_questions_are_not_told(user, pet, second, device, alerts):
    send(device, 52.4)
    assert alerts(seoul(22)) == []
    set_bird(user, reading_ids(user), None, pet)
    assert alerts(seoul(9, days=1)) == []


def test_alerts_can_be_turned_off_per_shelter(user, pet, second, device, alerts):
    r = user.put(f"/shelters/{device.id}/alerts", json={"enabled": False})
    assert r.status_code == 200 and r.json()["alerts_enabled"] is False
    send(device, 52.4)
    device.send(battery_percent=5)
    assert alerts(seoul(12)) == []
    assert user.get("/notifications/").json() == []


def test_the_next_owner_starts_fresh(user, new_user, new_pet, pet, second, device, alerts):
    user.put(f"/shelters/{device.id}/alerts", json={"enabled": False})
    send(device, 52.4)
    user.delete(f"/shelters/{device.id}")
    buyer = new_user()
    assert claim(buyer, device).status_code == 200
    use(buyer, device, new_pet(buyer))
    assert buyer.get("/shelters/").json()[0]["alerts_enabled"] is True
    assert alerts(seoul(12)) == []
    assert buyer.get("/notifications/").json() == []


def test_the_switch_hides_alerts_and_the_inbox(user, pet, second, device, alerts, switch):
    send(device, 52.4)
    assert len(alerts(seoul(12))) == 1
    unread = user.get("/notifications/unread-count").json()
    assert len(user.get("/notifications/").json()) == 1
    device.send(battery_percent=5)
    switch("off")
    assert alerts(seoul(13)) == []
    assert user.get("/notifications/").json() == []
    assert user.get("/notifications/unread-count").json() != unread
    switch("on")
    assert len(user.get("/notifications/").json()) == 1
    assert alerts(seoul(14)) == ["Lopi 쉼터 배터리 5%"]
