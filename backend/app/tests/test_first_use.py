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


# ── 글이 바뀌면 다시 동의받기 ───────────────────────────────────────────

NEXT = "2027-02-01"


def renewed(version=NEXT, kinds=("age_14", "terms", "privacy")):
    return [{"kind": kind, "version": version, "agreed": True} for kind in kinds]


def opened(api, version=NEXT):
    """앱을 켰다. version은 그 앱이 보여 줄 수 있는 약관의 버전이다."""
    return ok(api.get(FIRST_USE, params={"terms_version": version}))["next_step"]


def settled(api, new_pet):
    """새 앱에서 첫 사용 흐름을 마쳤다."""
    post(api, "terms", agreements=agreements(marketing=True))
    post(api, "nickname", nickname="지우")
    bird = new_pet(api)
    weigh(api, bird)
    assert post(api, "reminder") is None
    return bird


def test_an_older_agreement_is_asked_once_more(client, social, new_pet, sql):
    social()
    bird = settled(client, new_pet)
    assert opened(client, VERSION) is None
    assert opened(client) == "reagree"
    assert opened(client) == "reagree"  # 답할 때까지 묻는다

    assert post(client, "reagree", agreements=renewed()) is None
    assert opened(client) is None
    # 새, 이름, 소식 수신은 그대로고 앞의 동의도 남아 있다
    assert [p["id"] for p in ok(client.get("/pets/"))] == [bird["id"]]
    assert ok(client.get("/users/me/profile"))["nickname"] == "지우"
    assert ok(client.get(SETTINGS))["marketing"] is True
    rows = sql("SELECT kind, version FROM terms_agreements ORDER BY version, kind")
    assert [(r["kind"], r["version"]) for r in rows] == [
        (kind, VERSION) for kind in ("age_14", "marketing", "privacy", "terms")
    ] + [(kind, NEXT) for kind in ("age_14", "privacy", "terms")]


@pytest.mark.parametrize("old", ["terms", "privacy"])
def test_either_document_can_be_the_older_one(client, social, new_pet, sql, old):
    social()
    settled(client, new_pet)
    post(client, "reagree", agreements=renewed())
    sql("DELETE FROM terms_agreements WHERE kind = :kind AND version = :version", kind=old, version=NEXT)
    assert opened(client) == "reagree"


@pytest.mark.parametrize("birds", [0, 1])
def test_released_app_users_are_asked_only_when_the_text_changes(user, new_pet, sql, birds):
    """출시된 앱의 동의는 서버에 없지만, 보여 준 글은 2026-03-07 것이다. 답한 뒤 첫 사용 흐름은 시작하지 않는다."""
    for _ in range(birds):
        new_pet(user)
    assert opened(user, VERSION) is None
    assert opened(user) == "reagree"
    assert post(user, "reagree", agreements=renewed()) is None
    assert opened(user) is None
    assert sql("SELECT * FROM first_use_steps") == []


def test_signing_in_asks_too(client, social, user, new_pet, fakes):
    new_pet(user)
    login = {"email": "user1@example.com", "password": "password1"}
    assert ok(user.post("/auth/login", json={**login, "terms_version": VERSION}))["next_step"] is None
    assert ok(user.post("/auth/login", json={**login, "terms_version": NEXT}))["next_step"] == "reagree"

    social()
    settled(client, new_pet)
    again = {"id_token": "g1", "auto_link": False}
    assert ok(client.post("/auth/oauth/google", json={**again, "terms_version": NEXT}))["next_step"] == "reagree"


def test_released_app_is_never_asked(user, new_pet):
    """출시된 앱은 버전을 보내지 않는다."""
    new_pet(user)
    login = ok(user.post("/auth/login", json={"email": "user1@example.com", "password": "password1"}))
    assert login["next_step"] is None
    assert step(user) is None
    ok(user.get("/pets/"))


def test_the_flow_goes_on_where_it_was(client, social, new_pet):
    social()
    assert opened(client) == "terms"  # 처음 동의하는 사람에게는 한 번만 묻는다
    assert post(client, "terms", agreements=agreements()) == "nickname"
    assert opened(client) == "reagree"
    assert post(client, "reagree", agreements=renewed()) == "nickname"
    post(client, "nickname", nickname="지우")
    new_pet(client)
    assert opened(client) == "weight"
    assert opened(client, "2028-01-01") == "reagree"
    assert post(client, "reagree", agreements=renewed("2028-01-01")) == "weight"


def test_an_app_with_older_text_is_not_asked_again(client, social, new_pet):
    """새 글에 동의한 뒤 아직 업데이트하지 않은 휴대폰으로 들어와도 옛 글을 다시 묻지 않는다."""
    social()
    settled(client, new_pet)
    post(client, "reagree", agreements=renewed())
    assert opened(client, VERSION) is None


def test_reagreeing_needs_every_required_item(client, social, new_pet, sql):
    social()
    settled(client, new_pet)
    for kinds in (("terms", "privacy"), ("age_14", "terms"), ("age_14", "privacy")):
        assert client.post(f"{FIRST_USE}/reagree", json={"agreements": renewed(kinds=kinds)}).status_code == 422
    assert opened(client) == "reagree"
