"""친구와 함께: 함께 연속 기록, 콕 찌르기와 응원, 친구 끊기와 차단."""
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timedelta, timezone

import pytest

from app.services import friend_service, notify_service, streak_service
from app.tests.test_friends import juno, mina, new_person, ok  # noqa: F401
from app.tests.test_shelters import claim, new_device, switch  # noqa: F401
from app.tests.test_streak import LA, SEOUL, Bird, instant

ZONES = {SEOUL: "Asia/Seoul", LA: "America/Los_Angeles"}


@pytest.fixture
def at(monkeypatch):
    """서버의 지금을 그곳의 시각으로 정한다."""
    def move(local, offset=SEOUL):
        now = instant(local, offset).astimezone(timezone.utc)
        for service in (streak_service, friend_service, notify_service):
            monkeypatch.setattr(service, "_now", lambda: now)

    return move


def lives_in(person, offset):
    ok(person.api.put("/users/me/notification-settings", json={"timezone": ZONES[offset]}))


@pytest.fixture
def friends(mina, juno, new_pet, at):  # noqa: F811
    """둘 다 서울에 사는 친구. 각자 새 한 마리가 있다."""
    at("2026-12-01 09:00")
    mina.ask(juno)
    juno.answer("accept")
    for person in (mina, juno):
        lives_in(person, SEOUL)
        person.bird = Bird(person.api, new_pet(person.api))
    return mina, juno


def act(me, friend, what, status=200):
    return ok(me.api.post(f"/friends/{friend.id}/{what}"), status)


def seen(me, friend):
    [shown] = [f for f in me.all()["friends"] if f["id"] == friend.id]
    return shown


@pytest.fixture
def phone(friends, fakes, send_pushes):
    """준호의 휴대폰에 온 푸시의 제목. 친구가 될 때 온 것은 뺀다."""
    _, juno = friends
    send_pushes()
    ok(juno.api.post("/users/me/device-token", json={"token": "juno", "platform": "ios", "language": "ko"}))

    def read():
        send_pushes()
        return fakes.pushes

    return read


@pytest.fixture
def together(friends):
    """12월 1일에 함께 연속 기록을 시작했다."""
    mina, juno = friends
    act(mina, juno, "together")
    assert act(juno, mina, "together")["together"] == "on"
    return friends


def days(together):
    """두 사람에게 늘 같은 일수가 보인다."""
    mina, juno = together
    count = seen(mina, juno)["together_days"]
    assert seen(juno, mina)["together_days"] == count
    return count


def test_deleting_a_bird_keeps_the_days_together(together, at):
    mina, juno = together
    for person in together:
        person.bird.weigh_daily(1, 5)
    at("2026-12-05 21:00")
    before = seen(mina, juno)
    assert (before["together_days"], before["recorded_today"]) == (5, True)
    juno.bird.delete()
    assert seen(mina, juno) == {**before, "state": None}
    assert days(together) == 5
    act(mina, juno, "poke", 409)  # 오늘 기록한 사람이다


# ── 요청과 답 ─────────────────────────────────────────────────────────

def test_ask_and_accept(friends):
    mina, juno = friends
    assert act(mina, juno, "together")["together"] == "requested"
    assert seen(juno, mina)["together"] == "received"
    [asked] = [n for n in juno.api.get("/notifications/").json() if n["type"] == "together_request"]
    assert asked["title"] == "민아님이 함께 연속 기록을 하자고 해요"
    assert asked["data"] == {"type": "together_request", "actor_id": mina.id}
    act(mina, juno, "together")  # 다시 눌러도 요청은 하나다
    assert [kind for kind, _ in juno.inbox()].count("together_request") == 1

    shown = act(juno, mina, "together")
    assert (shown["together"], shown["together_days"]) == ("on", 0)
    assert seen(mina, juno)["together"] == "on"
    assert ("together_started", "민아님과 함께 연속 기록을 시작했어요") in juno.inbox()
    assert ("together_started", "준호님과 함께 연속 기록을 시작했어요") in mina.inbox()
    assert "together_request" not in [kind for kind, _ in juno.inbox()]


def test_both_asking_at_once_start_together_once(friends):
    mina, juno = friends
    with ThreadPoolExecutor(4) as pool:
        list(pool.map(lambda pair: act(*pair, "together"), [(mina, juno), (juno, mina)] * 2))
    for one, other in ((mina, juno), (juno, mina)):
        assert seen(one, other)["together"] == "on"
        assert [kind for kind, _ in one.inbox()].count("together_started") == 1


def test_declining_is_not_told_and_can_be_asked_again_later(friends, at):
    mina, juno = friends
    act(mina, juno, "together")
    before = (seen(mina, juno), mina.inbox())
    assert act(juno, mina, "together/decline")["together"] == "none"
    assert (seen(mina, juno), mina.inbox()) == before
    assert "together_request" not in [kind for kind, _ in juno.inbox()]
    act(mina, juno, "together")
    assert seen(juno, mina)["together"] == "none"

    at("2026-12-08 09:01")
    assert seen(mina, juno)["together"] == "none"
    act(mina, juno, "together")
    assert seen(juno, mina)["together"] == "received"


def test_changing_ones_mind_after_declining_starts(friends):
    mina, juno = friends
    act(mina, juno, "together")
    act(juno, mina, "together/decline")
    assert act(juno, mina, "together")["together"] == "on"


def test_only_the_asked_friend_can_decline(friends):
    mina, juno = friends
    act(mina, juno, "together")
    assert act(mina, juno, "together/decline")["together"] == "requested"
    assert seen(juno, mina)["together"] == "received"
    act(juno, mina, "together")
    assert act(mina, juno, "together/decline")["together"] == "on"


# ── 세는 규칙 ──────────────────────────────────────────────────────────

def test_only_days_both_recorded_count(together, at):
    mina, juno = together
    mina.bird.weigh_daily(1, 3)
    juno.bird.weigh_daily(1, 2)
    at("2026-12-03 21:00")
    assert days(together) == 2  # 3일은 준호를 기다린다
    juno.bird.weigh("2026-12-03 22:00")
    juno.bird.weigh("2026-12-03 22:10")
    assert days(together) == 3
    # 민아가 4일을 놓치고 준호만 기록했다.
    juno.bird.weigh("2026-12-04 20:00")
    at("2026-12-04 23:59")
    assert days(together) == 3
    at("2026-12-05 00:01")
    assert days(together) == 0
    mina.bird.weigh("2026-12-05 08:00")
    juno.bird.weigh("2026-12-05 08:00")
    assert days(together) == 1


def test_a_day_weighed_only_by_the_shelter_counts(friends, at, new_device):  # noqa: F811
    """쉼터의 측정은 서버의 진짜 시각으로 저장되므로 오늘로 옮겨서 본다."""
    mina, juno = friends
    now = datetime.now(timezone(timedelta(minutes=SEOUL)))
    at(now.strftime("%Y-%m-%d %H:%M"))
    act(mina, juno, "together")
    act(juno, mina, "together")
    mina.bird.weigh((now - timedelta(days=10)).strftime("%Y-%m-%d %H:%M"))  # 쉼터가 견줄 체중
    device = new_device(mina.api)
    shelter = ok(claim(mina.api, device))["shelter"]
    ok(mina.api.put(f"/shelters/{shelter['id']}/birds", json={"pet_ids": [mina.bird.base.split("/")[-1]]}))

    juno.bird.weigh(now.strftime("%Y-%m-%d %H:%M"))
    assert days(friends) == 0
    assert ok(device.send(device.reading(39.0)))["results"] == ["saved"]
    assert days(friends) == 1


def test_starts_on_the_day_it_is_accepted(friends, at):
    mina, juno = friends
    for person in friends:
        person.bird.weigh_daily(1, 5)
    at("2026-12-05 21:00")
    act(mina, juno, "together")
    # 어제까지 함께 기록한 날은 넣지 않는다. 수락한 날은 아침에 적었어도 첫날이다.
    assert act(juno, mina, "together")["together_days"] == 1


def test_records_filled_in_later_do_not_count(together, at):
    mina, juno = together
    mina.bird.weigh_daily(1, 3)
    juno.bird.weigh("2026-12-01 20:00")
    juno.bird.weigh("2026-12-03 20:00", day="2026-12-02")
    juno.bird.weigh("2026-12-03 20:00")
    at("2026-12-03 21:00")
    assert days(together) == 1


def test_offline_records_count_when_they_arrive(together, at):
    mina, juno = together
    mina.bird.weigh_daily(1, 4)
    juno.bird.weigh("2026-12-01 20:00")
    juno.bird.weigh("2026-12-04 20:00")
    at("2026-12-04 21:00")
    assert days(together) == 1
    juno.bird.weigh("2026-12-03 20:00")
    juno.bird.weigh("2026-12-02 20:00")
    assert days(together) == 4


def test_deleting_a_record_recounts(together, at):
    mina, juno = together
    for person in together:
        person.bird.weigh_daily(1, 5)
    at("2026-12-05 21:00")
    assert days(together) == 5
    juno.bird.delete_day("2026-12-03")
    assert days(together) == 2


# ── 시간대가 다른 두 사람: 각자의 달력 날짜로 센다 ────────────────────────────

@pytest.fixture
def apart(friends, at):
    """민아는 서울, 준호는 로스앤젤레스. 서울이 17시간 빠르다. 서울 2일(LA 1일)에 시작했다."""
    mina, juno = friends
    lives_in(juno, LA)
    at("2026-12-02 09:00")
    act(mina, juno, "together")
    act(juno, mina, "together")
    return friends


def test_same_calendar_date_counts_in_different_timezones(apart, at):
    mina, juno = apart
    mina.bird.weigh("2026-12-02 08:00")
    mina.bird.weigh("2026-12-03 08:00")
    # LA의 2일 밤은 서울의 3일 오후다.
    juno.bird.weigh("2026-12-02 23:00", LA)
    at("2026-12-02 23:01", LA)
    assert days(apart) == 1
    juno.bird.weigh("2026-12-03 07:00", LA)
    at("2026-12-03 07:01", LA)
    assert days(apart) == 2


def test_starts_on_the_later_of_the_two_dates(apart, at):
    """LA의 1일은 수락하기 전에 서울에서 끝난 날이다."""
    mina, juno = apart
    mina.bird.weigh("2026-12-01 20:00")
    juno.bird.weigh("2026-12-01 20:00", LA)
    at("2026-12-01 21:00", LA)
    assert days(apart) == 0


def test_waits_until_the_day_is_over_for_both(apart, at):
    mina, juno = apart
    mina.bird.weigh_daily(2, 4)
    for day in (2, 3):
        juno.bird.weigh(f"2026-12-0{day} 20:00", LA)
    # 서울은 5일 오후지만 LA의 4일은 아직 끝나지 않았다.
    at("2026-12-04 23:59", LA)
    assert days(apart) == 2
    at("2026-12-05 00:01", LA)
    assert days(apart) == 0


def test_missed_day_ends_it_even_while_the_other_is_still_on_that_day(apart, at):
    mina, juno = apart
    mina.bird.weigh("2026-12-02 20:00")
    juno.bird.weigh("2026-12-02 20:00", LA)
    at("2026-12-04 00:01")  # 민아의 3일이 끝났다. LA는 3일 아침이다.
    assert days(apart) == 0


def test_flying_east_over_a_date_does_not_end_it(apart, at):
    mina, juno = apart
    mina.bird.weigh_daily(2, 5)
    juno.bird.weigh("2026-12-02 20:00", LA)
    juno.bird.weigh("2026-12-03 20:00", LA)
    # 준호가 3일 밤 LA를 떠나 5일 새벽 서울에 내린다. 준호에게는 4일이 없었다.
    lives_in(juno, SEOUL)
    at("2026-12-05 21:00")
    assert days(apart) == 2
    juno.bird.weigh("2026-12-05 21:00")
    assert days(apart) == 3  # 4일은 더하지 않는다
    # 같은 날을 민아가 놓쳤으면 끊긴다.
    mina.bird.delete_day("2026-12-04")
    assert days(apart) == 1


def test_flying_west_repeats_a_date_and_counts_it_once(together, at):
    mina, juno = together
    for person in together:
        person.bird.weigh_daily(1, 3)
    # 준호가 서울 3일 밤에 떠나 LA에서 3일을 다시 맞는다.
    lives_in(juno, LA)
    juno.bird.weigh("2026-12-03 20:00", LA)
    at("2026-12-03 21:00", LA)
    assert days(together) == 3


# ── 콕 찌르기와 응원 ───────────────────────────────────────────────────────

def test_poke_and_cheer_once_a_day_each(friends, at):
    mina, juno = friends
    assert act(mina, juno, "poke")["poked"] is True
    shown = act(mina, juno, "cheer")
    assert (shown["poked"], shown["cheered"]) == (True, True)
    act(mina, juno, "poke", 409)
    act(mina, juno, "cheer", 409)
    assert juno.inbox()[:2] == [
        ("friend_cheer", "민아님이 응원을 보냈어요"), ("friend_poke", "민아님이 콕! 찔렀어요")]
    # 받은 사람은 답할 수 있고, 자기가 보낸 것만 센다.
    assert (seen(juno, mina)["poked"], seen(juno, mina)["cheered"]) == (False, False)
    act(juno, mina, "poke")

    at("2026-12-01 23:59")
    act(mina, juno, "poke", 409)
    at("2026-12-02 00:01")
    assert (seen(mina, juno)["poked"], seen(mina, juno)["cheered"]) == (False, False)
    act(mina, juno, "poke")


def test_the_day_is_the_receivers(friends, at):
    mina, juno = friends
    lives_in(juno, LA)
    at("2026-12-01 20:00", LA)  # 서울은 2일 오후
    act(mina, juno, "poke")
    at("2026-12-01 23:59", LA)
    act(mina, juno, "poke", 409)
    at("2026-12-02 00:01", LA)
    act(mina, juno, "poke")
    # 받는 사람이 서쪽으로 가 날짜가 되돌아가도 다시 보낼 수 없다.
    lives_in(juno, SEOUL)
    at("2026-12-03 09:00")
    act(mina, juno, "poke")
    lives_in(juno, LA)
    act(mina, juno, "poke", 409)


def test_simultaneous_pokes_send_one(friends):
    mina, juno = friends
    with ThreadPoolExecutor(6) as pool:
        codes = list(pool.map(
            lambda what: mina.api.post(f"/friends/{juno.id}/{what}").status_code, ["poke", "cheer"] * 3))
    assert sorted(codes) == [200, 200, 409, 409, 409, 409]
    assert sorted(kind for kind, _ in juno.inbox() if kind != "friend_accepted") == ["friend_cheer", "friend_poke"]


def test_a_friend_who_recorded_cannot_be_poked(friends):
    mina, juno = friends
    assert seen(mina, juno)["recorded_today"] is False
    juno.bird.weigh("2026-12-01 08:00")
    assert seen(mina, juno)["recorded_today"] is True
    act(mina, juno, "poke", 409)
    assert seen(mina, juno)["poked"] is False
    act(mina, juno, "cheer")


def test_a_record_from_a_released_app_also_means_recorded(friends):
    mina, juno = friends
    ok(juno.api.post(f"{juno.bird.base}/weights/", json={"recorded_date": "2026-12-01", "weight": 38.9}), 201)
    assert seen(mina, juno)["recorded_today"] is True


def hides_today(person, hidden=True):
    ok(person.api.put("/friends/sharing", json={"recorded_today": not hidden}))


def test_nothing_changes_when_a_friend_who_hides_today_records(together, at):
    """일수, 함께한 일수, 콕 찌르기의 답 어느 것으로도 오늘 기록했는지 알 수 없다."""
    mina, juno = together
    hides_today(juno)
    for person in together:
        person.bird.weigh_daily(1, 4)
    mina.bird.weigh("2026-12-05 08:00")
    at("2026-12-05 21:00")
    refused = mina.api.post(f"/friends/{juno.id}/poke")
    before = seen(mina, juno)
    assert (before["streak"], before["recorded_today"], before["together_days"]) == (4, None, 4)

    juno.bird.weigh("2026-12-05 20:00")
    assert seen(mina, juno) == before
    again = mina.api.post(f"/friends/{juno.id}/poke")
    assert (again.status_code, again.text) == (refused.status_code, refused.text) == (409, refused.text)
    assert "friend_poke" not in [kind for kind, _ in juno.inbox()]
    act(mina, juno, "cheer")  # 응원은 언제나 보낼 수 있다
    # 두 사람에게 같은 일수가 보이고, 본인의 연속 기록은 그대로다.
    assert days(together) == 4
    assert ok(juno.api.get("/users/me/streak"))["current"] == 5
    assert seen(juno, mina)["recorded_today"] is True

    at("2026-12-06 00:01")
    shown = seen(mina, juno)
    assert (shown["streak"], shown["together_days"]) == (5, 5)
    hides_today(juno, False)
    assert seen(mina, juno)["recorded_today"] is False
    act(mina, juno, "poke")


def test_a_break_shows_the_next_day_even_if_today_is_hidden(together, at):
    mina, juno = together
    hides_today(juno)
    for person in together:
        person.bird.weigh_daily(1, 3)
    at("2026-12-05 09:00")
    assert (seen(mina, juno)["streak"], days(together)) == (0, 0)
    juno.bird.weigh("2026-12-05 08:00")
    assert (seen(mina, juno)["streak"], days(together)) == (0, 0)


@pytest.mark.parametrize("off, silent, loud", [
    ("friend_news", ["poke", "cheer"], ["together"]),
    ("together_streak", ["together"], ["poke", "cheer"]),
])
def test_turned_off_news_is_not_sent_and_the_sender_cannot_tell(friends, phone, off, silent, loud):
    mina, juno = friends
    ok(juno.api.put("/users/me/notification-settings", json={off: False}))
    before = juno.inbox()
    for what in silent:
        act(mina, juno, what)
    assert phone() == [] and juno.inbox() == before
    for what in loud:
        act(mina, juno, what)
    assert len(phone()) == len(loud)
    assert seen(juno, mina)["together"] == "received"


def test_pushes_use_the_receivers_language_and_a_safe_name(friends, phone):
    mina, juno = friends
    ok(juno.api.put("/users/me/notification-settings", json={"language": "en"}))
    mina.rename("\u202e{name}\n%s")
    act(mina, juno, "poke")
    [push] = phone()
    assert push["title"] == "{name} %s poked you"
    assert push["data"]["type"] == "friend_poke" and push["data"]["actor_id"] == mina.id


@pytest.mark.parametrize("time, pushed", [
    ("21:59", True), ("22:00", False), ("03:00", False), ("07:59", False), ("08:00", True)])
def test_no_push_during_the_receivers_night(friends, at, phone, time, pushed):
    mina, juno = friends
    lives_in(mina, LA)
    at(f"2026-12-05 {time}")
    act(mina, juno, "cheer")
    assert len(phone()) == pushed
    assert juno.inbox()[0][0] == "friend_cheer"  # 알림함에는 남는다


# ── 끊기와 차단 ─────────────────────────────────────────────────────────

def test_unfriending_ends_everything_for_both_without_a_word(together, at):
    mina, juno = together
    for person in together:
        person.bird.weigh("2026-12-01 20:00")
    act(mina, juno, "cheer")
    act(juno, mina, "cheer")
    ok(mina.api.delete(f"/friends/{juno.id}"), 204)
    for one, other in ((mina, juno), (juno, mina)):
        assert one.all() == {"friends": [], "requests": [], "blocked": []}
        assert one.inbox() == []
        for what in ("together", "together/decline", "poke", "cheer", "block"):
            act(one, other, what, 404)
        ok(one.api.delete(f"/friends/{other.id}"), 404)

    # 다시 친구가 되면 함께 기록은 처음부터이고, 오늘 응원은 이미 보냈다.
    assert juno.ask(mina) == "requested"
    mina.answer("accept")
    shown = seen(mina, juno)
    assert (shown["together"], shown["together_days"], shown["cheered"]) == ("none", 0, True)
    act(mina, juno, "cheer", 409)


def test_blocking_a_friend(together):
    mina, juno = together
    act(mina, juno, "block", 204)
    assert mina.all() == {"friends": [], "requests": [], "blocked": [{"id": juno.id, "name": "준호"}]}
    assert juno.all() == {"friends": [], "requests": [], "blocked": []} and juno.inbox() == []
    assert juno.api.post("/friends/requests", json={"code": mina.code}).status_code == 404


def test_strangers_get_the_same_404(friends, new_person):  # noqa: F811
    mina, _ = friends
    stranger = new_person("남")
    unknown = "00000000-0000-0000-0000-000000000000"
    for what in ("together", "together/decline", "poke", "cheer", "block"):
        answers = {mina.api.post(f"/friends/{id}/{what}").text for id in (stranger.id, unknown, mina.id)}
        assert len(answers) == 1
        act(mina, stranger, what, 404)
