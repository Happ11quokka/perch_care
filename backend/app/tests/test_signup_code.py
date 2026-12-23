"""새 앱의 가입: 메일로 받은 코드를 확인한 뒤에 계정을 만든다."""
import pytest
from fastapi.testclient import TestClient

from app.tests.test_password_reset_limit import at_the_same_time, wrong
from app.tests.test_sessions import later, tries  # noqa: F401 — fixtures
from app.utils import email as mailer

EMAIL = "me@example.com"
CODE, SIGNUP = "/auth/signup/code", "/auth/signup/verified"


def ok(response):
    assert response.status_code == 200, response.text
    return response.json()


@pytest.fixture
def phone(client):
    """요청마다 IP가 다른 앱. IP별 제한에 걸리지 않게 한다."""
    from app.tests.conftest import _client
    count = 0

    def make() -> TestClient:
        nonlocal count
        count += 1
        return _client(f"10.0.3.{count}")

    return make


@pytest.fixture
def request_code(phone, fakes):
    def run(email=EMAIL):
        ok(phone().post(CODE, json={"email": email}))
        return fakes.emails[-1]["code"]

    return run


@pytest.fixture
def signup(phone):
    def run(code, email=EMAIL, password="password1"):
        return phone().post(SIGNUP, json={"email": email, "code": code, "password": password,
                                          "marketing_agreed": False})

    return run


def users(sql):
    return sql("SELECT email, email_verified_at IS NOT NULL AS verified FROM users ORDER BY email")


def test_the_account_exists_only_after_the_code(client, request_code, signup, sql):
    code = request_code()
    assert users(sql) == []
    assert client.post("/auth/login", json={"email": EMAIL, "password": "password1"}).status_code == 401

    tokens = ok(signup(code))
    assert tokens["has_pets"] is False
    profile = ok(client.get("/users/me/profile", headers={"Authorization": f"Bearer {tokens['access_token']}"}))
    assert (profile["email"], profile["nickname"]) == (EMAIL, None)
    assert users(sql) == [{"email": EMAIL, "verified": True}]
    ok(client.post("/auth/login", json={"email": EMAIL, "password": "password1"}))

    assert sql("SELECT * FROM signup_codes") == []
    assert signup(code).status_code == 400  # 한 번 쓴 코드는 끝이다


def test_no_account_without_the_right_code(request_code, signup, client, sql):
    assert signup("123456").status_code == 400  # 코드를 받은 적이 없다
    code = request_code()
    assert signup(wrong(code)).status_code == 400
    assert signup(code, email="other@example.com").status_code == 400
    assert client.post(SIGNUP, json={"email": EMAIL, "password": "password1"}).status_code == 422
    assert users(sql) == []


def test_reset_code_does_not_sign_up(client, new_user, signup, fakes, sql):
    owner = new_user(EMAIL)
    ok(client.post("/auth/reset-password", json={"email": EMAIL}))
    ok(owner.get("/users/me/profile"))
    assert signup(fakes.emails[-1]["code"]).status_code == 400
    assert len(users(sql)) == 1


def test_five_wrong_codes_use_up_the_code(request_code, signup, sql):
    code = request_code()
    for _ in range(5):
        assert signup(wrong(code)).status_code == 400
    assert signup(code).status_code == 429
    assert users(sql) == []
    ok(signup(request_code()))


def test_a_weak_password_does_not_use_an_attempt(request_code, signup, sql):
    code = request_code()
    assert signup(code, password="short").status_code == 422
    assert sql("SELECT attempts FROM signup_codes") == [{"attempts": 0}]
    ok(signup(code))


def test_expired_code(request_code, signup, sql):
    code = request_code()
    sql("UPDATE signup_codes SET expires_at = now() - interval '1 minute'")
    assert signup(code).status_code == 400
    assert sql("SELECT * FROM signup_codes") == []


def test_only_the_latest_code_works(request_code, signup):
    first = request_code()
    second = request_code()
    if first != second:
        assert signup(first).status_code == 400
    ok(signup(second))


def test_wrong_codes_at_the_same_time_are_all_counted(request_code, signup, phone):
    code = request_code()
    replies = at_the_same_time([lambda: signup(wrong(code))] * 5, "SELECT 1 FROM signup_codes FOR UPDATE")
    assert [r.status_code for r in replies] == [400] * 5
    assert signup(code).status_code == 429


def test_one_code_makes_one_account(request_code, signup, sql):
    code = request_code()
    replies = at_the_same_time([lambda: signup(code)] * 3, "SELECT 1 FROM signup_codes FOR UPDATE")
    assert sorted(r.status_code for r in replies) == [200, 400, 400]
    assert len(users(sql)) == 1


def test_registered_address_gets_no_mail(client, new_user, phone, fakes, request_code, signup):
    new_user("Me@Example.com")
    assert phone().post(CODE, json={"email": EMAIL}).status_code == 409
    assert fakes.emails == []

    # 코드를 받은 뒤에 출시된 앱에서 먼저 가입한 경우
    code = request_code("other@example.com")
    new_user("other@example.com")
    assert signup(code, email="other@example.com").status_code == 409


def test_address_is_stored_in_lower_case(phone, fakes, signup, sql):
    ok(phone().post(CODE, json={"email": " Me@Example.com "}))
    assert fakes.emails[-1]["to"] == EMAIL
    ok(signup(fakes.emails[-1]["code"], email="ME@example.com"))
    assert users(sql) == [{"email": EMAIL, "verified": True}]


@pytest.mark.parametrize("email", ["", "no-at-sign", "a@b", "a@b.com\nBcc: x@y.com", "a@b.com,c@d.com"])
def test_invalid_address(phone, fakes, email):
    assert phone().post(CODE, json={"email": email}).status_code == 422
    assert fakes.emails == []


def test_codes_per_address_and_place_are_limited(tries, request_code, signup, fakes):
    assert tries(CODE, {"email": EMAIL}, 6, "10.1.0.1") == [200] * 5 + [429]
    assert tries(CODE, {"email": "ME@example.com"}, 1, "10.1.0.1") == [429]
    assert len(fakes.emails) == 5
    ok(signup(fakes.emails[-1]["code"]))  # 마지막 코드는 계속 쓸 수 있다
    assert tries(CODE, {"email": "other@example.com"}, 1, "10.1.0.1") == [200]


def test_codes_can_be_requested_from_another_place(client, tries, fakes, signup):
    tries(CODE, {"email": EMAIL}, 6, "10.1.0.1")
    assert tries(CODE, {"email": EMAIL}, 1, "10.1.0.2") == [200]
    ok(signup(fakes.emails[-1]["code"]))


def test_codes_per_address_are_limited_over_all_places(client, tries, later):
    """메일함이 코드로 차지 않게 어디서 요청하든 이메일 하나에 시간당 25번, 하루 50번까지 보낸다."""
    for hour in range(2):
        for place in range(5):
            assert tries(CODE, {"email": EMAIL}, 5, f"10.1.{hour}.{place}") == [200] * 5
            later(-61 * 2)
        assert tries(CODE, {"email": EMAIL}, 1, "10.1.9.1") == [429]
        later(3600)
    assert tries(CODE, {"email": EMAIL}, 1, "10.1.9.1") == [429]


def test_mail_failure_is_reported(phone, monkeypatch):
    def fail(*_):
        raise OSError("mail server down")

    monkeypatch.setattr(mailer, "send_signup_code_email", fail)
    assert phone().post(CODE, json={"email": EMAIL}).status_code == 503


def test_unfinished_signups_are_removed(request_code, sql):
    request_code("old@example.com")
    sql("UPDATE signup_codes SET expires_at = now() - interval '2 hours'")
    request_code()
    assert sql("SELECT email FROM signup_codes") == [{"email": EMAIL}]


@pytest.mark.parametrize("language, word", [("ko", "가입"), ("en", "sign-up"), ("zh", "注册"), ("fr", "sign-up")])
def test_mail_language(phone, fakes, monkeypatch, language, word):
    ok(phone().post(CODE, json={"email": EMAIL, "language": language}))
    assert fakes.emails[-1]["language"] == language
    assert word in mailer._SIGNUP_TEXT.get(language, mailer._SIGNUP_TEXT["en"])[0]


@pytest.mark.parametrize("header, language", [(None, "ko"), ("zh-Hans-CN", "zh")])
def test_mail_language_without_one_in_the_body(phone, fakes, header, language):
    ok(phone().post(CODE, json={"email": EMAIL}, headers={"Accept-Language": header} if header else {}))
    assert fakes.emails[-1]["language"] == language


# ── 이메일이 확인됐는지 ────────────────────────────────────────────────

def test_released_app_signup_is_recorded_as_not_verified_until_a_reset(client, fakes, sql):
    ok(client.post("/auth/signup", json={"email": EMAIL, "password": "password1"}))
    assert users(sql) == [{"email": EMAIL, "verified": False}]

    ok(client.post("/auth/reset-password", json={"email": EMAIL}))
    ok(client.post("/auth/update-password",
                   json={"email": EMAIL, "code": fakes.emails[-1]["code"], "new_password": "changed22"}))
    assert users(sql) == [{"email": EMAIL, "verified": True}]


def test_social_signup_is_verified_only_with_a_confirmed_email(client, fakes, sql):
    fakes.social["yes"] = {"sub": "1", "email": "a@example.com", "email_verified": True}
    fakes.social["no"] = {"sub": "2", "email": "b@example.com", "email_verified": False}
    for token in ("yes", "no"):
        ok(client.post("/auth/oauth/google", json={"id_token": token}))
    assert users(sql) == [{"email": "a@example.com", "verified": True},
                          {"email": "google_2@oauth.placeholder", "verified": False}]


def test_only_automatic_linking_marks_the_account_as_verified(client, fakes, sql):
    """자동 연결은 전의 로그인을 지우고 주소를 확인받은 로그인만 남긴다. 설정에서 하는 연결은 아무것도 바꾸지 않는다."""
    tokens = ok(client.post("/auth/signup", json={"email": EMAIL, "password": "password1"}))
    fakes.social["g"] = {"sub": "1", "email": EMAIL, "email_verified": True}
    fakes.social["a"] = {"sub": "2", "email": EMAIL, "email_verified": True}
    ok(client.post("/users/me/social-accounts", json={"provider": "apple", "id_token": "a"},
                   headers={"Authorization": f"Bearer {tokens['access_token']}"}))
    assert users(sql) == [{"email": EMAIL, "verified": False}]
    ok(client.post("/auth/oauth/google", json={"id_token": "g"}))
    assert users(sql) == [{"email": EMAIL, "verified": True}]
