"""첫 사용 흐름: 약관 동의 저장, 이어서 할 단계, 이미 쓰던 사용자."""
import uuid

import pytest

VERSION = "2026-03-07"
FIRST_USE, SETTINGS = "/users/me/first-use", "/users/me/notification-settings"


def ok(response, status=200):
    assert response.status_code == status, response.text
    return response.json()


def agreements(marketing=False, **changes):
    agreed = {"age_14": True, "terms": True, "privacy": True, "marketing": marketing, **changes}
    return [{"kind": kind, "version": VERSION, "agreed": value} for kind, value in agreed.items()]


def step(api):
    return ok(api.get(FIRST_USE))["next_step"]


def post(api, name, **body):
    return ok(api.post(f"{FIRST_USE}/{name}", json=body))["next_step"]


def weigh(api, pet):
    ok(api.post(f"/pets/{pet['id']}/weight-measurements/", json={
        "id": str(uuid.uuid4()), "recorded_date": "2026-12-23", "measured_time": "20:12", "weight": 40.4,
        "entered_at": "2026-12-23T20:12:00+09:00", "utc_offset_minutes": 540}), 201)


@pytest.fixture
def social(client, fakes):
    """소셜 로그인. 새 앱은 auto_link=false를 보낸다."""
    def run(sub="g1", *, provider="google", name=None, auto_link=False, full_name=None):
        fakes.social[sub] = {"sub": sub, "email": f"{sub}@example.com", "email_verified": True, "name": name}
        body = ok(client.post(f"/auth/oauth/{provider}", json={
            "id_token": sub, "auto_link": auto_link, "full_name": full_name}))
        client.headers["Authorization"] = f"Bearer {body['access_token']}"
        return body

    return run


# ── 약관 ─────────────────────────────────────────────────────────────

def test_social_signup_must_agree_and_the_answer_is_stored(client, social, sql):
    assert social()["next_step"] == "terms"
    assert step(client) == "terms"  # 앱을 껐다 켜도 약관이 먼저다
    assert sql("SELECT * FROM terms_agreements") == []

    assert post(client, "terms", agreements=agreements(marketing=True)) == "nickname"
    rows = sql("SELECT kind, version, agreed, created_at > now() - interval '1 minute' AS recent "
               "FROM terms_agreements ORDER BY kind")
    assert rows == [{"kind": kind, "version": VERSION, "agreed": True, "recent": True}
                    for kind in ("age_14", "marketing", "privacy", "terms")]
    assert ok(client.get(SETTINGS))["marketing"] is True


def test_marketing_is_optional(client, social, sql):
    social()
    assert post(client, "terms", agreements=agreements(marketing=False)) == "nickname"
    assert ok(client.get(SETTINGS))["marketing"] is False
    assert sql("SELECT agreed FROM terms_agreements WHERE kind = 'marketing'") == [{"agreed": False}]

    # 나중에 설정에서 켜고 끈 것도 동의 기록에 이어진다
    for value in (True, False):
        ok(client.put(SETTINGS, json={"marketing": value, "marketing_version": VERSION}))
    assert sql("SELECT agreed FROM terms_agreements WHERE kind = 'marketing' ORDER BY created_at") == [
        {"agreed": False}, {"agreed": True}, {"agreed": False}]


@pytest.mark.parametrize("bad", [
    agreements(terms=False), agreements(privacy=False), agreements()[:1], [],
    agreements(age_14=False), agreements()[1:],
    agreements() + agreements(), [{**a, "version": "v1"} for a in agreements()],
])
def test_required_terms_cannot_be_skipped(client, social, sql, bad):
    social()
    assert client.post(f"{FIRST_USE}/terms", json={"agreements": bad}).status_code == 422
    assert sql("SELECT * FROM terms_agreements") == []
    assert step(client) == "terms"


@pytest.mark.parametrize("sent, expected", [(agreements(marketing=True), "nickname"), (None, "terms")])
def test_email_signup_stores_what_was_agreed_before_the_code(client, fakes, sql, sent, expected):
    ok(client.post("/auth/signup/code", json={"email": "me@example.com"}))
    tokens = ok(client.post("/auth/signup/verified", json={
        "email": "me@example.com", "password": "password1", "code": fakes.emails[-1]["code"], "agreements": sent}))
    assert tokens["next_step"] == expected
    assert len(sql("SELECT * FROM terms_agreements")) == (4 if sent else 0)


@pytest.mark.parametrize("answers", [agreements(age_14=False), agreements()[1:]])
def test_email_signup_asks_for_the_age(client, fakes, sql, answers):
    """만 14세 이상이라고 확인하지 않으면 계정을 만들지 않는다. 받은 코드는 그대로 쓸 수 있다."""
    ok(client.post("/auth/signup/code", json={"email": "me@example.com"}))
    body = {"email": "me@example.com", "password": "password1", "code": fakes.emails[-1]["code"]}
    assert client.post("/auth/signup/verified", json={**body, "agreements": answers}).status_code == 422
    assert sql("SELECT * FROM users") == []
    ok(client.post("/auth/signup/verified", json={**body, "agreements": agreements()}))
    assert sql("SELECT version, agreed FROM terms_agreements WHERE kind = 'age_14'") == [
        {"version": VERSION, "agreed": True}]


# ── 이어서 하기 ────────────────────────────────────────────────────────

def test_steps_resume_on_any_phone(client, social, new_pet):
    social()
    post(client, "terms", agreements=agreements())
    assert social()["next_step"] == "nickname"

    assert client.post(f"{FIRST_USE}/nickname", json={"nickname": "  "}).status_code == 422
    assert client.post(f"{FIRST_USE}/nickname", json={"nickname": "가" * 51}).status_code == 422
    assert post(client, "nickname", nickname=" 지우 ") == "bird"
    assert ok(client.get("/users/me/profile"))["nickname"] == "지우"
    assert social()["next_step"] == "bird"

    bird = new_pet(client)
    assert step(client) == social()["next_step"] == "weight"
    weigh(client, bird)
    assert step(client) == social()["next_step"] == "reminder"

    assert post(client, "reminder") is None
    assert post(client, "reminder") is None
    assert step(client) is None

    # 끝난 뒤에는 새를 모두 지워도 다시 시작하지 않는다
    ok_delete = client.delete(f"/pets/{bird['id']}")
    assert ok_delete.status_code == 204, ok_delete.text
    assert step(client) is None
    assert social()["next_step"] is None


def test_someone_with_a_bird_is_not_sent_back(client, social, new_pet):
    """약관 전에 나가 출시된 앱에서 새를 등록한 사람도 등록 전 단계로 가지 않는다."""
    social()
    new_pet(client)
    assert step(client) == social()["next_step"] == "weight"


# ── 이미 쓰던 사용자 ───────────────────────────────────────────────────

def test_existing_users_are_not_asked(user, new_pet, sql):
    """출시된 앱에서 가입한 사용자. 동의 기록이 없고 소식은 받지 않는다."""
    assert step(user) is None  # 새가 없어도 앱을 켤 때 끼어들지 않는다
    weigh(user, new_pet(user))
    assert step(user) is None
    login = ok(user.post("/auth/login", json={"email": "user1@example.com", "password": "password1"}))
    assert (login["has_pets"], login["next_step"]) == (True, None)
    assert ok(user.get(SETTINGS))["marketing"] is False
    assert sql("SELECT * FROM terms_agreements") == []


def test_existing_user_without_a_bird_starts_when_logging_in(user):
    login = {"email": "user1@example.com", "password": "password1"}
    assert ok(user.post("/auth/login", json=login))["next_step"] == "terms"
    assert step(user) is None  # 답하지 않고 나갔으면 다음에 켤 때는 묻지 않는다
    assert post(user, "terms", agreements=agreements()) == "nickname"
    assert step(user) == "nickname"


def test_released_app_social_signup_is_unchanged(client, social):
    social(auto_link=True)
    assert ok(client.get("/users/me/profile"))["nickname"] == "g1"
    assert step(client) is None


# ── 이름 ─────────────────────────────────────────────────────────────

def test_social_name_is_offered_but_the_email_is_not(client, social):
    social("a1", provider="apple")  # Apple은 이름을 주지 않을 수 있다
    assert ok(client.get("/users/me/profile"))["nickname"] is None
    social("a2", provider="apple", full_name="홍길동")
    assert ok(client.get("/users/me/profile"))["nickname"] == "홍길동"
    social("g2", name="Jiwoo")
    assert ok(client.get("/users/me/profile"))["nickname"] == "Jiwoo"


def test_account_deletion_removes_the_records(client, social, sql):
    social()
    post(client, "terms", agreements=agreements())
    assert client.delete("/users/me").status_code == 204
    assert sql("SELECT * FROM terms_agreements") == []
    assert sql("SELECT * FROM first_use_steps") == []
