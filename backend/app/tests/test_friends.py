"""친구: 코드, 요청과 답, 친구에게 보이는 것."""
from concurrent.futures import ThreadPoolExecutor
from datetime import date, datetime, timedelta, timezone
from itertools import cycle
from uuid import uuid4

import pytest
from sqlalchemy import text

from app.services import friend_service, health_state_service, streak_service
from app.utils.display_name import display_name

NOW = datetime(2026, 12, 9, 12, tzinfo=timezone.utc)
FLAT = [95 + t % 3 - 1 for t in range(30)]
LOSS = [*FLAT, 86, 85, 85]


class Person:
    def __init__(self, api, name):
        self.api, self.name = api, name
        self.id = api.get("/users/me/profile").json()["id"]
        self.rename(name)

    def rename(self, name):
        assert self.api.put("/users/me/profile", json={"nickname": name}).status_code == 200

    @property
    def code(self):
        return ok(self.api.get("/friends/code"))["code"]

    def search(self, code):
        return ok(self.api.post("/friends/search", json={"code": code}))

    def ask(self, other):
        return ok(self.api.post("/friends/requests", json={"code": other.code}))["relation"]

    def answer(self, what, status=None):
        [request] = self.all()["requests"]
        return ok(self.api.post(f"/friends/requests/{request['id']}/{what}"), status or 200)

    def all(self):
        return ok(self.api.get("/friends/"))

    def friends(self):
        return [f["name"] for f in self.all()["friends"]]

    def inbox(self):
        return [(n["type"], n["title"]) for n in ok(self.api.get("/notifications/"))]


def ok(response, status=200):
    assert response.status_code == status, response.text
    return response.json() if response.content else None


@pytest.fixture
def new_person(new_user):
    def make(name):
        api = new_user()
        ok(api.put("/users/me/notification-settings", json={"language": "ko"}))
        return Person(api, name)

    return make


@pytest.fixture
def mina(new_person):
    return new_person("민아")


@pytest.fixture
def juno(new_person):
    return new_person("준호")


@pytest.fixture
def later(monkeypatch):
    """친구 요청의 시계를 앞으로 돌린다."""
    def pass_days(days):
        moment = datetime.now(timezone.utc) + timedelta(days=days)
        monkeypatch.setattr(friend_service, "_now", lambda: moment)

    return pass_days


# ── 코드 ─────────────────────────────────────────────────────────────

def test_code_is_four_clear_letters_and_stays_the_same(mina, juno):
    prefix, letters = mina.code.split("-")
    assert prefix == "PERCH" and len(letters) == 4
    assert not set(friend_service.CODE_ALPHABET) & set("0O1IL")
    assert set(letters) <= set(friend_service.CODE_ALPHABET)
    assert mina.code == mina.code != juno.code


def test_codes_stay_unique_when_made_at_the_same_time(new_user, monkeypatch):
    """뽑은 코드가 겹쳐도 세 사람이 서로 다른 코드를 받고, 한 사람이 겹쳐 불러도 하나다."""
    draws = cycle(["2222", "2222", "3333", "4444", "5555"])
    monkeypatch.setattr(friend_service, "_new_code", lambda: next(draws))
    people = [new_user() for _ in range(3)]
    with ThreadPoolExecutor(9) as pool:
        codes = [ok(r)["code"] for r in pool.map(lambda api: api.get("/friends/code"), people * 3)]
    assert codes[:3] == codes[3:6] == codes[6:]
    assert len(set(codes)) == 3
    # 바꿀 때도 남이 쓰는 코드는 건너뛴다.
    assert ok(people[0].post("/friends/code"))["code"] not in codes[1:3]


@pytest.mark.parametrize("typed", ["{}", "perch-{}", " perch {} ", "PERCH{}", "ｐｅｒｃｈ－{}"])
def test_code_can_be_typed_loosely(mina, juno, typed):
    assert juno.search(typed.format(mina.code[-4:].lower()))["name"] == "민아"


def test_replaced_code_stops_working_but_friends_stay(mina, juno):
    old = mina.code
    juno.ask(mina)
    mina.answer("accept")
    new = ok(mina.api.post("/friends/code"))["code"]
    assert new == mina.code != old
    assert juno.api.post("/friends/search", json={"code": old}).status_code == 404
    assert juno.search(new)["relation"] == "friend"
    assert mina.friends() == ["준호"]


def test_guessing_codes_is_limited_per_user_and_address(mina, juno, new_user):
    def guess(api, path="/friends/search"):
        return api.post(path, json={"code": "PERCH-2222"}).status_code

    code = juno.code
    # 찾기와 요청은 같은 횟수를 쓴다.
    assert {guess(mina.api) for _ in range(5)} | {guess(mina.api, "/friends/requests") for _ in range(5)} == {404}
    assert guess(mina.api) == guess(mina.api, "/friends/requests") == 429
    assert mina.api.post("/friends/search", json={"code": code}).status_code == 429
    assert juno.search(code)["relation"] == "self"


def test_new_accounts_on_one_address_do_not_get_more_guesses(new_user, monkeypatch):
    from app.routers import friends
    monkeypatch.setattr(friends, "client_ip", lambda request: "203.0.113.7")
    people = [new_user() for _ in range(4)]
    codes = [p.post("/friends/search", json={"code": "2222"}).status_code for p in people for _ in range(10)]
    assert codes == [404] * 30 + [429] * 10


# ── 찾기 ─────────────────────────────────────────────────────────────

def test_search_shows_only_the_name(mina, juno, new_pet):
    new_pet(juno.api, name="하늘")
    assert mina.search(juno.code) == {"name": "준호", "relation": "none", "request_id": None}


def test_unknown_blocked_and_deleted_look_the_same(mina, juno, new_person):
    gone, blocker = new_person("떠난 사람"), new_person("막은 사람")
    mina.ask(blocker)
    blocker.answer("block", 204)
    gone_code = gone.code
    ok(gone.api.delete("/users/me"), 204)
    unused = next(c for c in ("2222", "3333", "4444") if c not in (juno.code[-4:], blocker.code[-4:], mina.code[-4:]))

    answers = {
        (r.status_code, r.text)
        for code in (unused, "not a code", gone_code, blocker.code)
        for r in (mina.api.post(path, json={"code": code}) for path in ("/friends/search", "/friends/requests"))
    }
    assert len(answers) == 1 and answers.pop()[0] == 404


def test_name_taken_from_the_email_is_hidden_from_strangers(mina, juno):
    """출시된 앱의 소셜 가입은 닉네임을 이메일 앞부분으로 채운다."""
    email = juno.api.get("/users/me/profile").json()["email"]
    juno.rename(email.split("@")[0])
    assert mina.search(juno.code)["name"] is None
    # 요청을 받은 사람도 수락하기 전에는 모르는 사람이다.
    juno.ask(mina)
    assert mina.search(juno.code)["name"] is None
    assert mina.all()["requests"][0]["name"] is None
    assert mina.inbox() == [("friend_request", "친구 요청이 왔어요")]
    # 차단한 사람도 친구가 아니다.
    mina.answer("block", 204)
    assert mina.all()["blocked"] == [{"id": juno.id, "name": None}]


# ── 요청과 답 ─────────────────────────────────────────────────────────

def test_request_then_accept(mina, juno, fakes, send_pushes):
    ok(juno.api.post("/users/me/device-token", json={"token": "juno", "platform": "ios", "language": "ko"}))
    assert mina.ask(juno) == "requested"
    assert mina.search(juno.code)["relation"] == "requested"
    [request] = juno.all()["requests"]
    assert request == {"id": request["id"], "name": "민아"}
    assert juno.search(mina.code)["request_id"] == request["id"]
    assert juno.inbox() == [("friend_request", "민아님이 친구 요청을 보냈어요")]
    send_pushes()
    [push] = fakes.pushes
    assert push["title"] == "민아님이 친구 요청을 보냈어요"
    assert push["data"]["type"] == "friend_request" and push["data"]["request_id"] == request["id"]
    # 수락하기 전에는 서로 볼 수 없다.
    assert mina.friends() == juno.friends() == []

    assert juno.answer("accept")["name"] == "민아"
    assert juno.friends() == ["민아"] and mina.friends() == ["준호"]
    assert juno.all()["requests"] == []
    # 답한 알림은 결과로 바뀌고, 보낸 사람은 새 알림을 받는다.
    [answered] = juno.api.get("/notifications/").json()
    assert (answered["type"], answered["title"], answered["is_read"]) == ("friend_accepted", "민아님과 친구가 됐어요", True)
    assert answered["data"] == {"type": "friend_accepted", "actor_id": mina.id}
    assert mina.inbox() == [("friend_accepted", "준호님과 친구가 됐어요")]
    assert juno.api.post(f"/friends/requests/{request['id']}/accept").status_code == 404


def test_declining_is_not_told_to_the_sender(mina, juno, later):
    mina.ask(juno)
    before = (mina.search(juno.code), mina.all(), mina.inbox())
    juno.answer("decline", 204)
    assert juno.all()["requests"] == [] == juno.inbox()
    assert (mina.search(juno.code), mina.all(), mina.inbox()) == before

    # 다시 보내도 같은 답이고 받는 사람에게는 가지 않는다.
    later(29)
    assert mina.ask(juno) == "requested"
    assert juno.all()["requests"] == [] == juno.inbox()
    later(31)
    assert mina.search(juno.code)["relation"] == "none"
    assert mina.ask(juno) == "requested"
    assert len(juno.all()["requests"]) == len(juno.inbox()) == 1


def test_unanswered_request_can_be_sent_again_after_the_same_time(mina, juno, later):
    """거절당했을 때와 같아야 한다. 받은 사람의 목록과 알림함에는 하나만 있다."""
    mina.ask(juno)
    later(31)
    assert mina.search(juno.code)["relation"] == "none"
    assert mina.ask(juno) == "requested"
    assert len(juno.all()["requests"]) == len(juno.inbox()) == 1


def test_own_code_and_repeated_requests(mina, juno, sql):
    assert mina.search(mina.code)["relation"] == "self"
    assert mina.api.post("/friends/requests", json={"code": mina.code}).status_code == 409
    assert [mina.ask(juno) for _ in range(3)] == ["requested"] * 3
    assert len(juno.all()["requests"]) == len(juno.inbox()) == 1
    juno.answer("accept")
    assert mina.ask(juno) == juno.ask(mina) == "friend"
    assert len(sql("SELECT 1 FROM friendships")) == 1 and sql("SELECT 1 FROM friend_requests") == []


def test_asking_someone_who_already_asked_makes_friends(mina, juno):
    mina.ask(juno)
    assert juno.ask(mina) == "friend"
    assert mina.friends() == ["준호"] and juno.friends() == ["민아"]
    assert juno.inbox() == [("friend_accepted", "민아님과 친구가 됐어요")]
    assert mina.inbox() == [("friend_accepted", "준호님과 친구가 됐어요")]


def test_changing_ones_mind_after_declining(mina, juno, later):
    mina.ask(juno)
    juno.answer("decline", 204)
    assert juno.ask(mina) == "friend"


def test_old_declined_request_is_not_taken_as_a_yes(mina, juno, later):
    mina.ask(juno)
    juno.answer("decline", 204)
    later(31)
    assert juno.ask(mina) == "requested"
    mina.answer("accept")
    assert mina.friends() == ["준호"]


def test_both_asking_at_once_end_as_one_friendship(new_person, sql):
    people = [new_person(f"사람{i}") for i in range(6)]
    pairs = [(people[i], people[i + 1]) for i in range(0, 6, 2)]
    asks = [(a, b.code) for one, other in pairs for a, b in ((one, other), (other, one)) for _ in range(2)]
    with ThreadPoolExecutor(12) as pool:
        results = list(pool.map(lambda a: a[0].api.post("/friends/requests", json={"code": a[1]}), asks))
    assert {r.status_code for r in results} == {200}
    assert len(sql("SELECT 1 FROM friendships")) == 3
    assert sql("SELECT 1 FROM friend_requests") == []
    for one, other in pairs:
        assert one.friends() == [other.name] and other.friends() == [one.name]
        assert one.inbox() == [("friend_accepted", f"{other.name}님과 친구가 됐어요")]
        assert other.inbox() == [("friend_accepted", f"{one.name}님과 친구가 됐어요")]


def test_accept_and_decline_at_once_give_one_result(mina, juno):
    mina.ask(juno)
    [request] = juno.all()["requests"]
    with ThreadPoolExecutor(4) as pool:
        results = list(pool.map(
            lambda what: juno.api.post(f"/friends/requests/{request['id']}/{what}").status_code,
            ["accept", "decline", "accept", "decline"]))
    assert sorted(results)[1:] == [404, 404, 404]
    assert mina.friends() == (["준호"] if 200 in results else [])


def test_only_the_receiver_can_answer(mina, juno, new_person):
    mina.ask(juno)
    [request] = juno.all()["requests"]
    for other in (mina, new_person("남")):
        for what in ("accept", "decline", "block"):
            assert other.api.post(f"/friends/requests/{request['id']}/{what}").status_code == 404
    assert juno.answer("accept")["name"] == "민아"


def test_request_list_works_with_friend_news_off(mina, juno, fakes, send_pushes):
    ok(juno.api.post("/users/me/device-token", json={"token": "juno", "platform": "ios", "language": "ko"}))
    ok(juno.api.put("/users/me/notification-settings", json={"friend_news": False}))
    mina.ask(juno)
    send_pushes()
    assert juno.inbox() == [] == fakes.pushes
    juno.answer("accept")
    assert mina.friends() == ["준호"]


def test_blocking(mina, juno):
    mina.ask(juno)
    juno.answer("block", 204)
    assert juno.inbox() == [] == juno.all()["requests"]
    assert juno.all()["blocked"] == [{"id": mina.id, "name": "민아"}]
    for one, other in ((mina, juno), (juno, mina)):
        for path in ("/friends/search", "/friends/requests"):
            assert one.api.post(path, json={"code": other.code}).status_code == 404
    assert mina.all() == {"friends": [], "requests": [], "blocked": []}

    # 막힌 사람은 풀 수 없다.
    ok(mina.api.delete(f"/friends/blocked/{juno.id}"), 204)
    assert mina.api.post("/friends/search", json={"code": juno.code}).status_code == 404
    ok(juno.api.delete(f"/friends/blocked/{mina.id}"), 204)
    assert juno.all()["blocked"] == []
    # 풀어도 거절한 요청이 되살아나지 않고, 보낸 사람에게는 처음처럼 보인다.
    assert juno.all()["requests"] == []
    assert mina.search(juno.code)["relation"] == "requested"


def test_friend_limit(mina, juno, new_person, monkeypatch):
    monkeypatch.setattr(friend_service, "MAX_FRIENDS", 1)
    mina.ask(juno)
    juno.answer("accept")
    third = new_person("셋째")
    third.ask(mina)
    mina.answer("accept", 409)
    assert mina.friends() == ["준호"] and len(mina.all()["requests"]) == 1


def test_login_is_required(client):
    for method, path in (("get", "/friends/"), ("get", "/friends/code"), ("post", "/friends/search")):
        assert getattr(client, method)(path).status_code in (401, 403)


# ── 이름은 아무 글이나 올 수 있다 ────────────────────────────────────────────

def test_strange_names_are_made_safe(mina, juno, fakes, send_pushes):
    ok(juno.api.post("/users/me/device-token", json={"token": "juno", "platform": "ios", "language": "ko"}))
    mina.rename("\u202e{name}\n\n%s <b>공지</b>\u200b " + "가" * 60)
    mina.ask(juno)
    [request] = juno.all()["requests"]
    assert request["name"].startswith("{name} %s <b>공지</b> 가") and len(request["name"]) == 50
    send_pushes()
    [push] = fakes.pushes
    assert push["title"] == "{name} %s <b>공지</b>…님이 친구 요청을 보냈어요"
    assert juno.inbox() == [("friend_request", push["title"])]


@pytest.mark.parametrize("raw, shown", [
    (None, None), ("", None), (" \u200b\u3164 ", None), ("\u0301\u0301", None),
    ("앵 집사", "앵 집사"), ("👨‍👩‍👧 네", "👨‍👩‍👧 네"), ("a" + "\u0301" * 40, "a" + "\u0301" * 3), ("José", "José"),
])
def test_display_name(raw, shown):
    assert display_name(raw) == shown


def test_no_name(mina, juno, sql):
    sql("UPDATE users SET nickname = NULL WHERE id = :id", id=mina.id)
    mina.ask(juno)
    assert juno.all()["requests"][0]["name"] is None
    assert juno.inbox() == [("friend_request", "친구 요청이 왔어요")]


# ── 친구에게 보이는 것 ───────────────────────────────────────────────────

@pytest.fixture
def friends(mina, juno, monkeypatch):
    for service in (streak_service, health_state_service):
        monkeypatch.setattr(service, "_now", lambda: NOW)
    mina.ask(juno)
    juno.answer("accept")
    return mina, juno


@pytest.fixture
def weigh(new_pet):
    def run(person, *grams, last_ago=0, **bird):
        pet = new_pet(person.api, growth_stage="adult", **bird)
        for i, weight in enumerate(reversed(grams)):
            day = str(NOW.date() - timedelta(days=last_ago + i))
            ok(person.api.post(f"/pets/{pet['id']}/weights/", json={"recorded_date": day, "weight": weight}), 201)
        return pet

    return run


def seen(me, friend):
    [shown] = me.all()["friends"]
    assert shown["id"] == friend.id
    return shown


def test_friend_sees_name_streak_and_state_and_nothing_else(friends, weigh):
    mina, juno = friends
    pet = weigh(juno, *FLAT, name="비밀이름")
    base, day = f"/pets/{pet['id']}", str(NOW.date())
    ok(juno.api.post(f"{base}/daily-records/", json={"recorded_date": day, "notes": "비밀메모", "mood": "good"}), 201)
    ok(juno.api.post(f"{base}/food-records/", json={
        "recorded_date": day, "total_grams": 7.77, "target_grams": 0, "count": 1}), 201)
    ok(juno.api.post("/chat/sessions", json={"first_message": "비밀대화", "pet_id": pet["id"]}), 201)

    shown = {"id": juno.id, "name": "준호", "streak": 0, "state": "stable", "recorded_today": True,
             "together": "none", "together_days": 0, "poked": False, "cheered": False}
    assert mina.all() == {"friends": [shown], "requests": [], "blocked": []}
    assert mina.search(juno.code) == {"name": "준호", "relation": "friend", "request_id": None}
    assert "비밀" not in mina.api.get("/notifications/").text
    # 친구가 되어도 새의 기록에는 다가갈 수 없다.
    for path in ("weights/", "health-state/", "daily-records/", "health-checks/"):
        assert mina.api.get(f"{base}/{path}").status_code == 404


def share(person, **change):
    return ok(person.api.put("/friends/sharing", json=change))


def test_sharing_is_on_until_turned_off_one_by_one(mina):
    assert ok(mina.api.get("/friends/sharing")) == {"state": True, "recorded_today": True}
    assert share(mina, state=False) == {"state": False, "recorded_today": True}
    assert share(mina, recorded_today=False) == {"state": False, "recorded_today": False}
    assert share(mina, state=True) == {"state": True, "recorded_today": False}
    assert ok(mina.api.get("/friends/sharing")) == {"state": True, "recorded_today": False}


def test_a_hidden_state_looks_like_one_that_cannot_be_told(friends, weigh):
    mina, juno = friends
    unknown = seen(mina, juno)
    share(juno, state=False)
    assert seen(mina, juno) == unknown
    weigh(juno, *LOSS)
    assert seen(mina, juno) == {**unknown, "recorded_today": True}
    assert ok(mina.api.post(f"/friends/{juno.id}/cheer"))["state"] is None
    weigh(mina, *LOSS)
    assert seen(juno, mina)["state"] == "changed"  # 끈 사람에게도 친구의 것은 보인다
    share(juno, state=True)
    assert seen(mina, juno)["state"] == "changed"


def test_the_state_does_not_give_away_a_record_of_today(friends, weigh):
    """오늘 재면 달라지는 상태는 다음 날부터 보인다."""
    mina, juno = friends
    share(juno, recorded_today=False)
    pet = weigh(juno, *FLAT, last_ago=9)
    before = seen(mina, juno)
    assert before["state"] is None  # 오래된 기록이다
    ok(juno.api.post(f"/pets/{pet['id']}/weights/", json={"recorded_date": str(NOW.date()), "weight": 95}), 201)
    ok(juno.api.post(f"/pets/{pet['id']}/daily-records/", json={"recorded_date": str(NOW.date()), "mood": "sick"}), 201)
    assert seen(mina, juno) == before
    share(juno, recorded_today=True)
    assert seen(mina, juno)["state"] == "changed"


def test_state_is_changed_when_any_bird_changed(friends, weigh):
    mina, juno = friends
    assert seen(mina, juno)["state"] is None  # 새가 없다
    weigh(juno, 95, 95)
    assert seen(mina, juno)["state"] is None  # 기록이 모자란다
    weigh(juno, *FLAT)
    assert seen(mina, juno)["state"] == "stable"
    weigh(juno, *LOSS)
    assert seen(mina, juno)["state"] == "changed"


def test_state_is_not_told_while_asking_to_weigh_again_or_when_old(friends, weigh):
    mina, juno = friends
    weigh(juno, *LOSS, last_ago=8)
    assert seen(mina, juno)["state"] is None
    weigh(juno, *FLAT)
    assert seen(mina, juno)["state"] == "stable"
    weigh(juno, *FLAT, 75)
    assert seen(mina, juno)["state"] is None


def test_streak_uses_the_friends_own_today(friends, new_pet, monkeypatch):
    """로스앤젤레스의 친구에게는 아직 어제가 끝나지 않았다."""
    mina, juno = friends
    ok(mina.api.put("/users/me/notification-settings", json={"timezone": "Asia/Seoul"}))
    ok(juno.api.put("/users/me/notification-settings", json={"timezone": "America/Los_Angeles"}))
    pet = new_pet(juno.api)
    la = timezone(timedelta(hours=-8))
    for day in (7, 8):
        ok(juno.api.post(f"/pets/{pet['id']}/weight-measurements/", json={
            "id": str(uuid4()), "recorded_date": str(date(2026, 12, day)), "weight": 95,
            "entered_at": datetime(2026, 12, day, 20, tzinfo=la).isoformat(), "utc_offset_minutes": -480}), 201)

    def streak_at(*when):
        monkeypatch.setattr(streak_service, "_now", lambda: datetime(*when, tzinfo=la).astimezone(timezone.utc))
        return seen(mina, juno)["streak"]

    assert streak_at(2026, 12, 9, 23, 50) == 2  # 서울은 10일 오후
    assert streak_at(2026, 12, 10, 0, 10) == 0


def test_deleted_account_disappears_from_friends(mina, juno, new_person):
    third = new_person("셋째")
    juno.ask(mina)
    mina.answer("accept")
    third.ask(mina)
    ok(juno.api.delete("/users/me"), 204)
    ok(third.api.delete("/users/me"), 204)
    assert mina.all() == {"friends": [], "requests": [], "blocked": []}
    assert mina.inbox() == []


def test_a_friend_whose_state_cannot_be_read_is_still_listed(mina, juno, new_person, new_pet, monkeypatch):
    sora = new_person("소라")
    for friend in (juno, sora):
        mina.ask(friend)
        friend.answer("accept")
    broken = new_pet(juno.api)["id"]
    fine = new_pet(sora.api)["id"]
    ok(sora.api.post(f"/pets/{fine}/daily-records/", json={"recorded_date": date.today().isoformat(), "mood": "sick"}), 201)
    read = health_state_service.get_health_state

    async def fail_for_one(db, pet_id, until):
        if str(pet_id) == broken:
            await db.execute(text("SELECT 1 / 0"))
        return await read(db, pet_id, until)

    monkeypatch.setattr(health_state_service, "get_health_state", fail_for_one)
    assert {f["name"]: f["state"] for f in mina.all()["friends"]} == {"준호": None, "소라": "changed"}
