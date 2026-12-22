"""성분표 읽기 API: 값 확인, 하루 횟수, 동시 요청, 사진을 남기지 않기."""
import asyncio
import base64
import json
import logging
import threading
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
from io import BytesIO
from pathlib import Path

import pytest
from openai.resources.chat.completions import AsyncCompletions
from PIL import Image

from app.config import get_settings
from app.services import food_label_service

NAMES = ("protein", "fat", "fiber", "ash", "calcium", "phosphorus", "moisture", "energy")


def photo(color="white", **save) -> bytes:
    out = BytesIO()
    Image.new("RGB", (64, 48), color).save(out, "JPEG", **save)
    return out.getvalue()


def photos(count) -> list[bytes]:
    return [photo((i * 20, 0, 0)) for i in range(count)]


def printed(unit="%", **numbers) -> dict:
    return {"at_least": None, "at_most": None, "exact": None, "unit": unit, **numbers}


def label(**amounts) -> str:
    """AI의 답. 적지 않은 성분은 읽지 못한 것이다."""
    return json.dumps({name: amounts.get(name) for name in NAMES})


PELLET = label(
    protein=printed(at_least=18), fat=printed(at_least=6), fiber=printed(at_most=4), ash=printed(at_most=7),
    calcium=printed(at_least=0.8), phosphorus=printed(at_least=0.6), moisture=printed(at_most=10),
    energy=printed("kcal/kg", exact=3500),
)


@pytest.fixture
def send(user, fakes):
    fakes.ai_reply = PELLET

    def run(data=None, *, api=user):
        return api.post("/food-label-readings/",
                        files={"image": ("label.jpg", photo() if data is None else data, "image/jpeg")})
    return run


@pytest.fixture
def read(send, fakes):
    """AI가 이렇게 답했을 때 앱이 받는 성분."""
    def run(**amounts):
        fakes.ai_reply = label(**amounts)
        return ok(send()).get("nutrients")
    return run


def ok(response):
    assert response.status_code == 200, response.text
    return response.json()


def usage(api):
    return ok(api.get("/food-label-readings/"))


def left(count) -> dict:
    return {"daily_limit": 3, "remaining": count} | ({"blocked": "daily_limit"} if count == 0 else {})


# ── 읽은 값 ───────────────────────────────────────────────────────────

def test_all_eight_values_can_be_registered_as_they_come(send, user):
    body = ok(send())
    assert body == {
        "outcome": "read",
        "nutrients": {
            "protein": {"value": 18, "bound": "min"}, "fat": {"value": 6, "bound": "min"},
            "fiber": {"value": 4, "bound": "max"}, "ash": {"value": 7, "bound": "max"},
            "calcium": {"value": 0.8, "bound": "min"}, "phosphorus": {"value": 0.6, "bound": "min"},
            "moisture": {"value": 10, "bound": "max"}, "energy": {"value": 3.5},
        },
        "usage": left(2),
    }
    food = user.post("/registered-foods/", json={
        "id": "7f0c1a52-6f0f-4a57-9a53-0d5f0f3f1a11", "name": "소형 펠릿", "kind": "pellet",
        "nutrients": body["nutrients"]})
    assert food.status_code == 201
    assert food.json()["nutrients"] == body["nutrients"]


def test_values_that_were_not_read_stay_empty(read):
    assert read(protein=printed(at_least=18)) == {"protein": {"value": 18, "bound": "min"}}


@pytest.mark.parametrize("name, amount, expected", [
    ("calcium", printed("mg/kg", at_least=8000), {"value": 0.8, "bound": "min"}),
    ("calcium", printed("ppm", exact=8000), {"value": 0.8}),
    ("phosphorus", printed("mg/100g", exact=600), {"value": 0.6}),
    ("protein", printed("g/kg", exact=180), {"value": 18}),
    ("fat", printed("g/100g", exact=6.25), {"value": 6.25}),
    ("energy", printed("kcal/100g", exact=350), {"value": 3.5}),
    ("energy", printed("kcal/g", exact=3.5), {"value": 3.5}),
    ("energy", printed("kJ/100g", exact=1464.4), {"value": 3.5}),
    # 최소와 최대가 함께 있으면 그 성분에 보통 적는 쪽을 쓴다.
    ("calcium", printed(at_least=0.5, at_most=0.9), {"value": 0.5, "bound": "min"}),
    ("moisture", printed(at_least=5, at_most=10), {"value": 10, "bound": "max"}),
    # 보통과 다른 방향으로 적혀 있어도 적힌 대로 둔다.
    ("fat", printed(at_most=6), {"value": 6, "bound": "max"}),
])
def test_units_and_wording_are_converted_by_the_server(read, name, amount, expected):
    assert read(**{name: amount}) == {name: expected}


@pytest.mark.parametrize("name, amount", [
    ("protein", printed("other", exact=5)),            # 1회분
    ("protein", printed("kcal/kg", exact=18)),
    ("energy", printed("%", exact=3.5)),
    ("protein", printed("teaspoons", exact=18)),
    ("protein", printed(exact=180)),
    ("protein", printed(exact=-18)),
    ("fiber", printed(at_most=0)),                     # 없는 값을 0으로 적은 답
    ("calcium", printed("mg/kg", exact=0.8)),          # %를 mg/kg으로 읽었다
    ("calcium", printed(exact=8000)),                  # mg/kg을 %로 읽었다
    ("energy", printed("kcal/g", exact=3500)),
    ("energy", printed("kcal/kg", exact=3.5)),
    ("calcium", printed(at_least=0.9, at_most=0.5)),
    ("moisture", printed()),
])
def test_doubtful_values_are_left_empty_not_corrected(read, name, amount):
    other = "fat" if name != "fat" else "protein"
    assert set(read(**{name: amount, other: printed(at_least=6)})) == {other}


def test_nothing_readable_is_a_failure(send, fakes, user):
    for reply in (label(), label(protein=printed(exact=900))):
        fakes.ai_reply = reply
        assert ok(send()) == {"outcome": "unreadable", "usage": left(3)}
    assert usage(user) == left(3)


@pytest.mark.parametrize("reply", [
    RuntimeError("down"), "", "I can't help with that", "[]", "{}", "null",
    json.dumps({**json.loads(PELLET), "protein": "18%"}),
    json.dumps({**json.loads(PELLET), "protein": printed(at_least="18")}),
    json.dumps({**json.loads(PELLET), "protein": printed(at_least=True)}),
    json.dumps({**json.loads(PELLET), "protein": printed(at_least=float("nan"))}),
    json.dumps({**json.loads(PELLET), "note": "extra"}),
], ids=["error", "empty", "refusal", "list", "missing", "null", "text-amount", "text-number", "bool", "nan", "extra"])
def test_broken_answers_are_failures_and_are_not_counted(send, fakes, user, reply):
    fakes.ai_reply = reply
    assert send().status_code == 502
    assert usage(user) == left(3)


def test_slow_answer_gives_the_attempt_back(send, user, monkeypatch):
    async def never(self, **request):
        await asyncio.sleep(60)

    monkeypatch.setattr(AsyncCompletions, "create", never)
    monkeypatch.setattr(food_label_service, "_AI_TIMEOUT_SECONDS", 0.05)
    assert send().status_code == 502
    assert usage(user) == left(3)


# ── 하루 횟수 ──────────────────────────────────────────────────────────

def test_three_readings_a_day_and_photo_checks_are_not_used(send, fakes, user):
    first, second, third, fourth = photos(4)
    fakes.ai_reply = label()
    assert ok(send(first))["outcome"] == "unreadable"
    fakes.ai_reply = PELLET
    assert [ok(send(p))["usage"] for p in (first, second, third)] == [left(2), left(1), left(0)]
    fakes.ai_requests.clear()
    assert ok(send(fourth)) == {"outcome": "limit_reached", "usage": left(0)}
    assert fakes.ai_requests == []
    assert user.get("/ai/quota").json()["vision"]["monthly_used"] == 0


def test_each_user_has_their_own_count(send, new_user):
    ok(send())
    assert usage(new_user()) == left(3)


def test_resending_the_same_photo_returns_the_values_without_counting(send, fakes, user):
    """응답을 못 받은 앱이 다시 보낸 요청."""
    values = ok(send())["nutrients"]
    fakes.ai_requests.clear()
    for _ in range(3):
        assert ok(send()) == {"outcome": "read", "nutrients": values, "usage": left(2)}
    assert fakes.ai_requests == []


def test_simultaneous_requests_do_not_pass_the_limit(send, fakes, user):
    # 자리를 잡은 세 요청이 모두 AI를 기다리는 동안 나머지가 한도를 확인한다.
    waiting = threading.Barrier(3, timeout=20)

    def reply(_):
        waiting.wait()
        return PELLET

    fakes.ai_reply = reply
    with ThreadPoolExecutor(6) as pool:
        bodies = list(pool.map(lambda p: ok(send(p)), photos(6)))
    assert sorted(b["outcome"] for b in bodies) == ["limit_reached"] * 3 + ["read"] * 3
    assert len(fakes.ai_requests) == 3
    assert usage(user) == left(0)


def test_failures_are_bounded_too(send, fakes, user, monkeypatch):
    monkeypatch.setattr(get_settings(), "food_label_daily_failure_limit", 3)
    ok(send(photo("green")))
    fakes.ai_reply = label()
    assert ok(send())["usage"] == left(2)
    fakes.ai_reply = RuntimeError("down")
    assert send().status_code == 502
    fakes.ai_reply = label()
    blocked = {"daily_limit": 3, "remaining": 2, "blocked": "failures"}
    assert ok(send()) == {"outcome": "unreadable", "usage": blocked}

    fakes.ai_reply = PELLET
    fakes.ai_requests.clear()
    assert ok(send()) == {"outcome": "limit_reached", "usage": blocked}
    assert usage(user) == blocked
    assert fakes.ai_requests == []


def test_simultaneous_failures_do_not_pass_their_bound(send, fakes, monkeypatch):
    monkeypatch.setattr(get_settings(), "food_label_daily_failure_limit", 2)
    waiting = threading.Barrier(2, timeout=20)

    def reply(_):
        waiting.wait()
        return label()

    fakes.ai_reply = reply
    with ThreadPoolExecutor(5) as pool:
        bodies = list(pool.map(lambda p: ok(send(p)), photos(5)))
    assert sorted(b["outcome"] for b in bodies) == ["limit_reached"] * 3 + ["unreadable"] * 2


def test_the_day_follows_the_users_timezone(send, user, monkeypatch, sql):
    def at(hour, day=9):
        monkeypatch.setattr(food_label_service, "_now", lambda: datetime(2026, 12, day, hour, 30, tzinfo=timezone.utc))

    user.put("/users/me/notification-settings", json={"timezone": "Asia/Seoul"})
    assert sql("SELECT timezone FROM users")[0]["timezone"] == "Asia/Seoul"
    at(14)      # 서울 9일 23:30
    for p in photos(3):
        ok(send(p))
    assert usage(user) == left(0)
    at(15)      # 서울 10일 00:30
    assert usage(user) == left(3)
    assert ok(send(photos(1)[0]))["usage"] == left(2)
    # 지난 날의 것은 남기지 않는다.
    assert len(sql("SELECT day FROM food_label_readings")) == 1

    # 서쪽으로 시간대를 바꿔 9일로 돌아가도 새로 받지 않는다.
    user.put("/users/me/notification-settings", json={"timezone": "America/Los_Angeles"})
    assert usage(user) == left(2)


def test_reading_left_by_a_stopped_server_is_given_back(send, user, sql):
    ok(send())
    sql("UPDATE food_label_readings SET state = 'reading', nutrients = NULL")
    assert usage(user) == left(2)
    sql("UPDATE food_label_readings SET created_at = now() - interval '6 minutes'")
    assert usage(user) == left(3)


# ── 사진 ──────────────────────────────────────────────────────────────

def test_photo_is_not_kept_anywhere(send, fakes, sql, caplog):
    caplog.set_level(logging.DEBUG)
    before = set(Path(get_settings().upload_dir).rglob("*"))
    ok(send())
    fakes.ai_reply = lambda request: RuntimeError(str(request))   # 오류 글에 사진이 든 경우
    assert send(photo("red")).status_code == 502
    assert set(Path(get_settings().upload_dir).rglob("*")) == before
    assert "base64" not in caplog.text
    assert all(request["store"] is False for request in fakes.ai_requests)
    [columns] = sql("SELECT array_agg(column_name::text) AS names FROM information_schema.columns "
                    "WHERE table_name = 'food_label_readings'")
    assert set(columns["names"]) == {"id", "user_id", "day", "state", "photo_sha256", "nutrients", "created_at"}


def test_location_is_not_sent_to_the_ai(send, fakes):
    exif = Image.Exif()
    exif.get_ifd(0x8825)[1] = "N"
    exif[0x010E] = "home"
    ok(send(photo(exif=exif)))
    url = fakes.ai_requests[0]["messages"][1]["content"][0]["image_url"]["url"]
    sent = Image.open(BytesIO(base64.b64decode(url.split(",")[1])))
    assert not dict(sent.getexif())


def test_files_that_are_not_photos_are_refused_before_the_ai(send, fakes, user, monkeypatch):
    for data in (b"", b"<html>hi</html>", photo()[:300]):
        assert send(data).status_code == 400
    monkeypatch.setattr(get_settings(), "max_upload_size", 50_000)
    assert send(b"\xff\xd8\xff" + b"0" * 200_000).status_code == 413
    assert fakes.ai_requests == []
    assert usage(user) == left(3)


def test_login_is_required(client):
    assert client.get("/food-label-readings/").status_code in (401, 403)
    assert client.post("/food-label-readings/", files={"image": ("a.jpg", photo())}).status_code in (401, 403)


def test_leaving_removes_the_readings(send, user, sql):
    ok(send())
    assert user.delete("/users/me").is_success
    assert sql("SELECT id FROM food_label_readings") == []
