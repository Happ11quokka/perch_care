"""AI 월 한도: 사용자 시간대의 매달 1일에 다시 시작하고, 시간대를 바꿔도 한 달치는 한 번만 받는다."""
import json
import threading
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
from io import BytesIO

import pytest
from PIL import Image

from app.config import get_settings
from app.services import quota_service

SEOUL, KIRITIMATI, HONOLULU = "Asia/Seoul", "Pacific/Kiritimati", "Pacific/Honolulu"  # +9, +14, -10


@pytest.fixture
def at(monkeypatch):
    """지금 시각(UTC)을 바꾼다: at(12, 31, 14, 59)"""
    def move(month, day, hour=0, minute=0, year=2026):
        now = datetime(year, month, day, hour, minute, tzinfo=timezone.utc)
        monkeypatch.setattr(quota_service, "_now", lambda: now)
    return move


@pytest.fixture(autouse=True)
def small_limits(monkeypatch):
    monkeypatch.setattr(get_settings(), "free_encyclopedia_monthly_limit", 2)
    monkeypatch.setattr(get_settings(), "free_vision_monthly_limit", 2)


@pytest.fixture
def ai(fakes):
    def reply(request):
        kind = request.get("response_format", {}).get("json_schema", {}).get("name")
        return {
            "photo_judgement": json.dumps({"sharp": True, "target": "droppings"}),
            "photo_signs": json.dumps({"visible": True, "signs": [], "needs_vet_now": False}),
        }.get(kind, '{"findings": [], "overall_status": "normal"}')

    fakes.ai_reply = reply
    return fakes


_colors = iter(range(10_000))


def photo():
    out, n = BytesIO(), next(_colors)
    Image.new("RGB", (64, 48), (n % 256, n // 256, 90)).save(out, "PNG")
    return {"image": ("a.png", out.getvalue(), "image/png")}


def live_in(user, zone):
    assert user.put("/users/me/notification-settings", json={"timezone": zone}).status_code == 200


def ask(user):
    return user.post("/ai/encyclopedia", json={"query": "질문"}).status_code


def ask_stream(user):
    return user.post("/ai/encyclopedia/stream", json={"query": "질문"}).status_code


def check_photo(user, pet):
    r = user.post(f"/pets/{pet['id']}/photo-checks", data={"language": "ko"}, files=photo())
    assert r.status_code == 200, r.text
    return r.json()


def quota(user):
    return user.get("/ai/quota").json()


def utc(month, day, hour=0, year=2027):
    return datetime(year, month, day, hour, tzinfo=timezone.utc)


def resets_at(body):
    return datetime.fromisoformat(body["resets_at"])


def remaining(user):
    return quota(user)["ai_encyclopedia"]["remaining"]


def test_questions_and_photos_start_again_at_local_midnight(user, pet, ai, at):
    live_in(user, SEOUL)
    at(12, 31, 14, 59)  # 서울 12월 31일 23:59
    assert [ask(user), ask_stream(user), ask(user), ask_stream(user)] == [200, 200, 429, 429]
    old = user.post(f"/pets/{pet['id']}/health-checks/analyze", data={"mode": "droppings"}, files=photo())
    assert old.status_code == 201
    assert check_photo(user, pet)["outcome"] == "checked"
    refused = check_photo(user, pet)
    assert (refused["outcome"], resets_at(refused)) == ("limit_reached", utc(12, 31, 15, year=2026))
    assert user.post("/ai/vision/analyze", data={"mode": "food"}, files=photo()).status_code == 403
    before, empty = quota(user), {"monthly_limit": 2, "monthly_used": 2, "remaining": 0}
    assert (before["ai_encyclopedia"], before["vision"]) == (empty, empty)
    assert resets_at(before) == utc(12, 31, 15, year=2026)

    at(12, 31, 15, 0)  # 서울 1월 1일 0시
    after = quota(user)
    assert (after["ai_encyclopedia"]["remaining"], after["vision"]["remaining"]) == (2, 2)
    assert resets_at(after) == utc(1, 31, 15)
    assert ask(user) == 200
    assert check_photo(user, pet)["outcome"] == "checked"


def test_unknown_timezone_keeps_starting_again_at_utc_midnight(user, ai, at):
    at(1, 31, 23, 59)  # 출시된 앱만 쓰는 사용자. 서울은 이미 2월이다.
    assert [ask(user), ask(user), ask(user)] == [200, 200, 429]
    assert resets_at(quota(user)) == utc(2, 1, year=2026)
    assert user.get("/premium/tier").json()["quota"]["ai_encyclopedia"] == {
        "monthly_limit": 2, "monthly_used": 2, "remaining": 0}
    at(2, 1)
    assert ask(user) == 200
    assert user.get("/premium/tier").json()["quota"]["ai_encyclopedia"] == {
        "monthly_limit": 2, "monthly_used": 1, "remaining": 1}


def test_moving_east_early_does_not_give_a_second_allowance(user, pet, ai, at):
    live_in(user, SEOUL)
    at(12, 31, 14)  # 서울은 아직 12월, 키리티마티는 1월
    assert [ask(user), ask(user), ask(user)] == [200, 200, 429]
    live_in(user, KIRITIMATI)
    assert [ask(user), ask(user), ask(user)] == [200, 200, 429]  # 1월치를 미리 쓴 것이다
    live_in(user, SEOUL)
    assert ask(user) == 429
    at(12, 31, 16)  # 서울도 1월
    assert ask(user) == 429
    live_in(user, HONOLULU)
    at(1, 1, 12, year=2027)  # 호놀룰루도 1월
    assert ask(user) == 429
    at(2, 1, 11, year=2027)
    assert ask(user) == 200


def test_moving_west_keeps_the_month_that_already_started(user, pet, ai, at):
    live_in(user, SEOUL)
    at(12, 20)
    assert [ask(user), ask(user)] == [200, 200]
    at(12, 31, 16)  # 서울 1월 1일
    assert ask(user) == 200

    live_in(user, HONOLULU)  # 여기는 12월 31일
    assert remaining(user) == 1  # 12월로 돌아가 0이 되지 않는다
    assert resets_at(quota(user)) == utc(2, 1, 10)
    assert [ask(user), ask(user)] == [200, 429]
    at(1, 1, 10, year=2027)  # 호놀룰루 1월 1일 0시
    assert ask(user) == 429


def test_same_photo_waiting_over_midnight_stays_in_the_month_it_started(user, pet, ai, at):
    """12월에 잡은 자리를 1월로 옮기면 한도를 보지 않고 1월 것을 쓰게 된다."""
    live_in(user, SEOUL)
    at(12, 31, 14, 59)
    started, joined = threading.Event(), threading.Barrier(2, timeout=20)
    reply = ai.ai_reply

    def wait_for_both(request):
        if request["response_format"]["json_schema"]["name"] == "photo_judgement":
            started.set()
            joined.wait()
        return reply(request)

    ai.ai_reply = wait_for_both
    same = photo()

    def send():
        return user.post(f"/pets/{pet['id']}/photo-checks", data={"language": "ko"}, files=same).json()["outcome"]

    with ThreadPoolExecutor(2) as pool:
        first = pool.submit(send)
        assert started.wait(20)
        at(12, 31, 15)
        second = pool.submit(send)
        assert [first.result(), second.result()] == ["checked", "checked"]
    assert quota(user)["vision"]["monthly_used"] == 0
    at(12, 31, 14, 59)
    assert quota(user)["vision"]["monthly_used"] == 1


def test_failed_question_is_returned_to_the_month_it_was_taken_from(user, ai, at):
    live_in(user, SEOUL)
    at(12, 31, 14, 59)

    def fail_after_midnight(request):
        at(12, 31, 15)
        return RuntimeError("down")

    ai.ai_reply = fail_after_midnight
    ask_stream(user)
    assert remaining(user) == 2
    at(12, 31, 14, 59)
    assert remaining(user) == 2


def test_a_photo_left_unfinished_by_a_stopped_server_is_not_counted(user, pet, ai, sql):
    check_photo(user, pet)
    sql("UPDATE ai_vision_logs SET overall_status = NULL, in_flight = 1, created_at = now() - interval '9 minutes'")
    assert quota(user)["vision"]["remaining"] == 1
    sql("UPDATE ai_vision_logs SET created_at = now() - interval '11 minutes'")
    assert quota(user)["vision"]["remaining"] == 2
