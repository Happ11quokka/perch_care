"""Lopi 쉼터: 기기 등록, 측정 받기, 끊기. 테스트가 기기 노릇을 한다."""
import hashlib
import hmac
from datetime import datetime, timedelta, timezone
from uuid import uuid4

import pytest

from app.services import shelter_service

SEOUL = timezone(timedelta(hours=9))
BEFORE = "쉼터를 쓰기 전에 잰 값"


class Device:
    """펌웨어가 할 일만 한다: 문제를 풀고, 토큰을 받아 두고, 측정을 보낸다."""

    def __init__(self, client, serial: str, key: str):
        self.client, self.serial, self.key = client, serial, bytes.fromhex(key)
        self.token = self.claim_id = None

    def prove(self, challenge: str) -> str:
        return hmac.new(self.key, f"perch-shelter-claim-v1:{self.serial}:{challenge}".encode(), hashlib.sha256).hexdigest()

    def reading(self, weight: float, *, age=0, id=None, stable=True) -> dict:
        return {"id": id or uuid4().hex, "claim_id": self.claim_id, "weight_g": weight,
                "stable": stable, "age_seconds": age}

    def send(self, *readings, **status):
        return self.client.post("/shelter-device/readings", json={"readings": readings, **status},
                                headers={"Authorization": f"Bearer {self.token}"})


def claim(user, device, **changes):
    challenge = user.post("/shelters/claim-challenge").json()["challenge"]
    r = user.post("/shelters/claim", json={"serial": device.serial, "challenge": challenge,
                                           "proof": device.prove(challenge), "timezone": "Asia/Seoul", **changes})
    if r.status_code == 200:
        device.token, device.claim_id = r.json()["device_token"], r.json()["claim_id"]
    return r


def weigh(user, pet, weight, *, days_ago=10):
    """손으로 잰 체중. 쉼터가 어느 새인지 추정할 때 견줄 값이 된다."""
    day = (datetime.now(SEOUL) - timedelta(days=days_ago)).date().isoformat()
    r = user.post(f"/pets/{pet['id']}/weights/", json={"recorded_date": day, "weight": weight, "memo": BEFORE})
    assert r.status_code == 201, r.text


@pytest.fixture
def switch(operator):
    def set_state(state: str):
        assert operator.put("/admin/feature-switches/shelter", json={"state": state}).status_code == 204

    set_state("on")
    return set_state


@pytest.fixture
def new_device(client, switch, operator):
    """등록하지 않은 기기. 가상 기기를 만들 수 있는 시험 계정에서 받는다."""
    def make(owner) -> Device:
        email = owner.get("/users/me/profile").json()["email"]
        assert operator.post("/admin/feature-testers", json={"email": email}).status_code == 204
        r = owner.post("/shelters/virtual-device")
        assert r.status_code == 200, r.text
        return Device(client, r.json()["serial"], r.json()["key"])

    return make


@pytest.fixture
def device(user, pet, new_device):
    """user가 등록했고 pet이 혼자 쓰는 쉼터. pet은 열흘 전에 38.6g이었다."""
    weigh(user, pet, 38.6)
    device = new_device(user)
    r = claim(user, device)
    assert r.status_code == 200, r.text
    device.id = r.json()["shelter"]["id"]
    assert user.put(f"/shelters/{device.id}/birds", json={"pet_ids": [pet["id"]]}).status_code == 200
    return device


@pytest.fixture
def owned_for(sql, device):
    """등록한 지 days일이 된 것으로 한다."""
    return lambda days: sql("UPDATE shelters SET claimed_at = now() - make_interval(days => :d)", d=days)


def measurements(user, pet):
    return [m for m in user.get(f"/pets/{pet['id']}/weight-measurements/").json() if m["memo"] != BEFORE]


def daily(user, pet):
    return {r["recorded_date"]: r["weight"] for r in user.get(f"/pets/{pet['id']}/weights/").json()
            if r["memo"] != BEFORE}


# ── 스위치 ────────────────────────────────────────────────────────────

def test_everything_is_hidden_while_the_switch_is_off(user, pet, device, switch):
    switch("off")
    shelter = f"/shelters/{device.id}"
    assert [r.status_code for r in (
        user.get("/shelters/"), user.post("/shelters/claim-challenge"), user.post("/shelters/claim", json={}),
        user.post("/shelters/virtual-device"), user.put(f"{shelter}/birds", json={}), user.delete(shelter),
        user.get("/shelters/questions"), user.put("/shelters/readings/bird", json={}),
        user.get("/shelters/readings"), user.put("/shelters/readings/restore", json={}),
        user.put(f"{shelter}/alerts", json={}), device.send(device.reading(38.6)),
    )] == [404] * 12
    assert measurements(user, pet) == []

    switch("on")  # 꺼져 있는 동안 못 보낸 측정은 켜지면 들어온다
    assert device.send(device.reading(38.6)).json() == {"results": ["saved"]}


def test_testers_only_switch_follows_the_owner(user, device, operator, switch):
    switch("testers")
    assert device.send(device.reading(38.6)).status_code == 200
    user_id = user.get("/users/me/profile").json()["id"]
    assert operator.delete(f"/admin/feature-testers/{user_id}").status_code == 204
    assert device.send(device.reading(38.6)).status_code == 404


def test_only_testers_can_make_virtual_devices(user, switch):
    assert user.post("/shelters/virtual-device").status_code == 404


# ── 등록 ──────────────────────────────────────────────────────────────

def test_claiming_needs_the_device_itself(user, new_device):
    device = new_device(user)
    challenge = user.post("/shelters/claim-challenge").json()["challenge"]
    wrong = "0" * 64
    known = user.post("/shelters/claim", json={"serial": device.serial, "challenge": challenge, "proof": wrong,
                                               "timezone": "Asia/Seoul"})
    unknown = user.post("/shelters/claim", json={"serial": "LV0000000000", "challenge": challenge, "proof": wrong,
                                                 "timezone": "Asia/Seoul"})
    assert (known.status_code, known.json()) == (unknown.status_code, unknown.json())
    assert known.status_code == 403
    assert user.get("/shelters/").json() == []


def test_proof_format_matches_the_app():
    # 앱의 가상 기기 테스트(shelter_setup_view_model_test.dart)와 같은 값이다. 펌웨어도 이 값으로 확인한다.
    assert shelter_service._proof(bytes(range(32)), "LV23456789AB", "challenge") == (
        "0f0a7bbfdbaa7fa420ea41e80e9d628253431070467eee6844ceac1e2b408d28")


def test_a_proof_works_only_for_the_user_who_asked(user, new_user, new_device):
    device, other = new_device(user), new_user()
    challenge = user.post("/shelters/claim-challenge").json()["challenge"]
    assert claim(other, device, challenge=challenge, proof=device.prove(challenge)).status_code == 403
    login = other.headers["Authorization"].removeprefix("Bearer ")
    assert claim(other, device, challenge=login, proof=device.prove(login)).status_code == 403


def test_someone_elses_shelter_cannot_be_claimed_or_managed(user, new_user, new_pet, device):
    other = new_user()
    bird = new_pet(other)
    r = other.post("/shelters/claim-challenge")
    before = device.token
    assert r.status_code == 200
    assert claim(other, device).status_code == 409
    assert other.get("/shelters/").json() == []
    assert other.put(f"/shelters/{device.id}/birds", json={"pet_ids": [bird["id"]]}).status_code == 404
    assert other.delete(f"/shelters/{device.id}").status_code == 404
    assert device.token == before and device.send().status_code == 200


def test_birds_must_belong_to_the_owner(user, new_user, new_pet, pet, device):
    stranger = new_pet(new_user())
    r = user.put(f"/shelters/{device.id}/birds", json={"pet_ids": [pet["id"], stranger["id"]]})
    assert r.status_code == 404
    assert user.get("/shelters/").json()[0]["pet_ids"] == [pet["id"]]


def test_list_shows_status_but_no_secrets(user, device):
    device.send(battery_percent=72, firmware="1.0.0")
    [shelter] = user.get("/shelters/").json()
    assert (shelter["battery_percent"], shelter["firmware"], shelter["is_virtual"]) == (72, "1.0.0", True)
    assert shelter["last_seen_at"]
    text = user.get("/shelters/").text
    assert device.token not in text and device.key.hex() not in text


def test_the_token_itself_is_not_stored(device, sql):
    [row] = sql("SELECT * FROM shelters")
    assert device.token not in str(row)


# ── 측정 ──────────────────────────────────────────────────────────────

def test_only_registered_devices_can_send(client, user, pet, device):
    assert client.post("/shelter-device/readings", json={}).status_code == 403
    stranger = Device(client, device.serial, device.key.hex())
    stranger.token, stranger.claim_id = "made-up", device.claim_id
    assert stranger.send(stranger.reading(38.6)).status_code == 401
    stranger.token = user.headers["Authorization"].removeprefix("Bearer ")
    assert stranger.send(stranger.reading(38.6)).status_code == 401
    assert measurements(user, pet) == []
    # 기기 토큰으로 사용자 API를 쓸 수도 없다.
    assert client.get("/pets/", headers={"Authorization": f"Bearer {device.token}"}).status_code == 401


def test_first_settled_value_represents_the_day_whatever_order_they_arrive(user, pet, device, owned_for):
    owned_for(3)
    # 이틀 전 현지 07:42, 12:00, 18:30에 잰 값이 뒤섞여 늦게 온다.
    noon = (datetime.now(SEOUL) - timedelta(days=2)).replace(hour=12, minute=0, second=0, microsecond=0)
    ages = {t: (datetime.now(SEOUL) - t).total_seconds() for t in (
        noon.replace(hour=7, minute=42), noon, noon.replace(hour=18, minute=30))}
    early, middle, late = ages.values()
    day = noon.date().isoformat()

    assert device.send(device.reading(39.4, age=late)).status_code == 200
    assert daily(user, pet) == {day: 39.4}
    r = device.send(device.reading(39.0, age=middle), device.reading(12.0, age=early - 60, stable=False),
                    device.reading(38.6, age=early))
    assert r.json() == {"results": ["saved", "ignored", "saved"]}
    assert daily(user, pet) == {day: 38.6}
    saved = measurements(user, pet)
    assert [(m["weight"], m["source"]) for m in saved] == [(38.6, "shelter"), (39.0, "shelter"), (39.4, "shelter")]
    assert saved[0]["measured_time"][:4] == "07:4"  # 07:42, 경계의 1초 오차는 봐준다


def test_a_weight_entered_by_hand_wins_over_the_shelter(user, pet, device):
    device.send(device.reading(38.6))
    [shelter] = measurements(user, pet)
    now = datetime.now(timezone.utc)
    r = user.post(f"/pets/{pet['id']}/weight-measurements/", json={
        "id": str(uuid4()), "recorded_date": shelter["recorded_date"], "measured_time": "00:00:00", "weight": 40.1,
        "entered_at": now.isoformat(), "utc_offset_minutes": 540})
    assert r.status_code == 201
    device.send(device.reading(38.8))
    assert daily(user, pet) == {shelter["recorded_date"]: 40.1}
    assert len(measurements(user, pet)) == 3


def test_the_same_reading_is_saved_once(user, pet, device):
    reading = device.reading(38.6)
    assert device.send(reading, reading).json() == {"results": ["saved", "duplicate"]}
    # 응답을 못 받아 나중에 새 측정과 함께 다시 보낸다.
    r = device.send({**reading, "age_seconds": 40}, device.reading(38.9))
    assert r.json() == {"results": ["duplicate", "saved"]}
    assert sorted(m["weight"] for m in measurements(user, pet)) == [38.6, 38.9]


def test_a_deleted_reading_does_not_come_back_when_resent(user, pet, device):
    reading = device.reading(38.6)
    device.send(reading)
    [day] = daily(user, pet)
    assert user.delete(f"/pets/{pet['id']}/weights/by-date/{day}").status_code == 204
    assert device.send(reading).json() == {"results": ["duplicate"]}
    assert measurements(user, pet) == [] and daily(user, pet) == {}


def test_bad_readings_do_not_block_the_rest(user, pet, device):
    good = device.reading(38.6)
    r = device.send(
        "not a reading", {**good, "id": ""}, {**good, "weight_g": 0}, {**good, "weight_g": -3},
        {**good, "age_seconds": -60},              # 시계가 거꾸로 갔다
        {**good, "age_seconds": 40 * 86_400},      # 너무 오래됐다
        {**good, "age_seconds": 10 * 86_400},      # 등록하기 전이라 말이 안 된다
        {**good, "age_seconds": None},             # 언제 쟀는지 모른다
        good, battery_percent=255, firmware=3,
    )
    assert r.json() == {"results": ["ignored"] * 8 + ["saved"]}
    assert [m["weight"] for m in measurements(user, pet)] == [38.6]
    assert user.get("/shelters/").json()[0]["battery_percent"] is None


def test_devices_cannot_collide_on_reading_ids(user, new_user, new_pet, pet, device, new_device):
    other = new_user()
    bird, second = new_pet(other), new_device(other)
    weigh(other, bird, 68.0)
    shelter = claim(other, second).json()["shelter"]
    other.put(f"/shelters/{shelter['id']}/birds", json={"pet_ids": [bird["id"]]})
    assert device.send(device.reading(38.6, id="1")).json() == {"results": ["saved"]}
    assert second.send(second.reading(68.0, id="1")).json() == {"results": ["saved"]}
    assert [m["weight"] for m in measurements(other, bird)] == [68.0]


def test_readings_wait_apart_when_the_bird_is_unknown(user, new_pet, pet, device, sql):
    second = new_pet(user)
    weigh(user, second, 68.0)
    user.put(f"/shelters/{device.id}/birds", json={"pet_ids": [pet["id"], second["id"]]})
    reading = device.reading(52.4)
    assert device.send(reading).json() == {"results": ["waiting"]}
    assert device.send(reading).json() == {"results": ["duplicate"]}
    assert measurements(user, pet) == measurements(user, second) == []
    assert daily(user, pet) == daily(user, second) == {}
    assert sql("SELECT weight, pet_id FROM shelter_readings") == [{"weight": 52.4, "pet_id": None}]


def test_wifi_password_sent_by_mistake_is_not_kept(device, sql, caplog):
    r = device.send(device.reading(38.6), wifi_password="hunter2-home")
    assert r.status_code == 200 and "hunter2-home" not in r.text + caplog.text
    assert "hunter2-home" not in str(sql("SELECT * FROM shelters") + sql("SELECT * FROM shelter_readings"))


# ── 끊기 ──────────────────────────────────────────────────────────────

def test_released_device_is_cut_off_and_can_move_to_a_new_owner(user, new_user, new_pet, pet, device):
    device.send(device.reading(38.6))
    unsent, old_token = device.reading(38.8), device.token
    assert user.delete(f"/shelters/{device.id}").status_code == 204
    assert user.get("/shelters/").json() == []
    assert device.send(unsent).status_code == 401
    assert [m["weight"] for m in measurements(user, pet)] == [38.6]  # 지난 측정은 남는다

    buyer = new_user()
    bird = new_pet(buyer)
    weigh(buyer, bird, 68.0)
    assert claim(buyer, device).status_code == 200
    assert buyer.get("/shelters/").json()[0]["pet_ids"] == []
    buyer.put(f"/shelters/{device.id}/birds", json={"pet_ids": [bird["id"]]})
    # 기기에 남아 있던 이전 주인의 측정은 누구에게도 들어가지 않는다.
    assert device.send(unsent, device.reading(68.0)).json() == {"results": ["ignored", "saved"]}
    assert [m["weight"] for m in measurements(buyer, bird)] == [68.0]
    assert [m["weight"] for m in measurements(user, pet)] == [38.6]
    device.token = old_token
    assert device.send().status_code == 401


def test_a_new_owner_does_not_see_the_battery_of_before(user, new_user, new_pet, pet, device):
    device.send(battery_percent=5, firmware="1.0.0")
    assert user.delete(f"/shelters/{device.id}").status_code == 204
    buyer = new_user()
    weigh(buyer, new_pet(buyer), 68.0)
    assert claim(buyer, device).status_code == 200
    [shelter] = buyer.get("/shelters/").json()
    assert (shelter["battery_percent"], shelter["firmware"]) == (None, None)


def test_owner_reconnecting_replaces_a_leaked_token(user, pet, device):
    leaked, unsent = device.token, device.reading(38.6)
    assert claim(user, device).status_code == 200
    assert device.send(unsent).json() == {"results": ["saved"]}  # 새도 못 보낸 측정도 그대로다
    device.token = leaked
    assert device.send(device.reading(38.6)).status_code == 401


def test_operator_can_block_a_device(user, device, operator, client):
    path = f"/admin/shelters/{device.serial}"
    assert client.put(f"{path}/blocked", json={"blocked": True}).status_code == 403
    assert operator.put(f"{path}/blocked", json={"blocked": True}).status_code == 204
    assert device.send().status_code == 401
    assert claim(user, device).status_code == 403
    operator.put(f"{path}/blocked", json={"blocked": False})
    assert device.send().status_code == 401  # 풀어도 새던 토큰은 살아나지 않는다
    assert claim(user, device).status_code == 200
    assert device.send().status_code == 200


def test_operator_can_release_a_device_sold_without_unlinking(new_user, device, operator):
    buyer = new_user()
    assert claim(buyer, device).status_code == 409
    assert operator.delete(f"/admin/shelters/{device.serial}/owner").status_code == 204
    assert claim(buyer, device).status_code == 200


def test_deleting_the_account_cuts_the_device_off(user, new_user, pet, device, sql):
    device.send(device.reading(38.6))
    assert user.delete("/users/me").status_code in (200, 204)
    assert device.send().status_code == 401
    assert sql("SELECT * FROM shelter_readings") == []
    assert claim(new_user(), device).status_code == 200


# ── 연속 기록 ─────────────────────────────────────────────────────────

def test_a_day_with_only_shelter_readings_counts_once_for_the_streak(user, device, owned_for):
    owned_for(10)
    day = 24 * 60 * 60
    # 와이파이가 끊겨 어제 것이 오늘 함께 와도 잰 날로 센다.
    assert device.send(device.reading(38.4, age=day), device.reading(38.6), device.reading(38.7)).status_code == 200
    streak = user.get("/users/me/streak").json()
    assert (streak["current"], streak["best"]) == (2, 2)
