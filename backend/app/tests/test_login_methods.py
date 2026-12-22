"""새 앱의 로그인: 이메일 가입 확인, 같은 이메일의 다른 소셜 로그인 안내."""
import pytest

PASSWORD = "password1"


def ok(response):
    assert response.status_code == 200, response.text
    return response.json()


def signup(client, email="me@example.com"):
    return ok(client.post("/auth/signup", json={"email": email, "password": PASSWORD}))


def registered(client, email):
    return ok(client.post("/auth/email-status", json={"email": email}))


def social(client, fakes, provider, sub, email="me@example.com", **body):
    fakes.social[sub] = {"sub": sub, "email": email, "email_verified": True}
    return ok(client.post(f"/auth/oauth/{provider}", json={"id_token": sub, "auto_link": False, **body}))


def me(client, tokens):
    return ok(client.get("/users/me/profile", headers={"Authorization": f"Bearer {tokens['access_token']}"}))


# ── 이메일 가입 확인 ───────────────────────────────────────────────────

def test_email_status(client):
    assert registered(client, "me@example.com") == {"registered": False}
    signup(client)
    assert registered(client, "me@example.com") == {"registered": True}
    assert registered(client, " Me@Example.com ") == {"registered": True}


def test_email_status_does_not_tell_how_the_account_signs_in(client, fakes):
    social(client, fakes, "google", "g1")
    assert registered(client, "me@example.com") == {"registered": True}


def test_email_status_is_rate_limited(client):
    codes = [client.post("/auth/email-status", json={"email": f"u{i}@example.com"}).status_code for i in range(11)]
    assert codes == [200] * 10 + [429]


def test_mixed_case_account_can_log_in_and_reset(client, fakes):
    signup(client, "Me@Example.com")
    login = {"email": "me@example.com", "password": PASSWORD}
    ok(client.post("/auth/login", json=login))
    assert client.post("/auth/login", json={**login, "password": "wrong"}).status_code == 401

    ok(client.post("/auth/reset-password", json={"email": "me@example.com"}))
    [mail] = fakes.emails
    assert mail["to"] == "Me@Example.com"
    ok(client.post("/auth/update-password",
                   json={"email": "me@example.com", "code": mail["code"], "new_password": "changed22"}))
    ok(client.post("/auth/login", json={**login, "password": "changed22"}))


def test_exact_address_wins_over_a_case_variant(client):
    first = me(client, signup(client, "Me@Example.com"))
    second = me(client, signup(client, "me@example.com"))
    for account in (first, second):
        tokens = ok(client.post("/auth/login", json={"email": account["email"], "password": PASSWORD}))
        assert me(client, tokens)["id"] == account["id"]


# ── 같은 이메일의 다른 소셜 로그인 (auto_link: false) ────────────────────

def test_existing_email_account_is_not_linked(client, fakes, sql):
    tokens = signup(client)
    body = social(client, fakes, "google", "g1")
    assert body["status"] == "account_exists"
    assert body["login_methods"] == ["email"]
    assert body["provider_email"] == "me@example.com"
    assert body["access_token"] is None and body["refresh_token"] is None
    assert sql("SELECT * FROM social_accounts") == []
    # 다시 시도해도 연결되지 않는다
    assert social(client, fakes, "google", "g1")["status"] == "account_exists"
    assert me(client, tokens)["email"] == "me@example.com"


def test_existing_social_account_names_its_method(client, fakes):
    social(client, fakes, "google", "g1")
    body = social(client, fakes, "apple", "a1")
    assert (body["status"], body["login_methods"]) == ("account_exists", ["google"])


def test_email_case_does_not_split_the_account(client, fakes, sql):
    signup(client, "Me@Example.com")
    assert social(client, fakes, "google", "g1")["status"] == "account_exists"
    assert len(sql("SELECT id FROM users")) == 1


def test_another_account_of_the_same_provider_is_not_suggested(client, fakes):
    tokens = signup(client)
    fakes.social["g2"] = {"sub": "g2", "email": "other@example.com", "email_verified": True}
    ok(client.post("/users/me/social-accounts", json={"provider": "google", "id_token": "g2"},
                   headers={"Authorization": f"Bearer {tokens['access_token']}"}))
    assert social(client, fakes, "google", "g1")["login_methods"] == ["email"]


def test_new_and_returning_social_users_sign_in(client, fakes):
    first = social(client, fakes, "google", "g1")
    again = social(client, fakes, "google", "g1")
    assert first["status"] == again["status"] == "authenticated"
    assert me(client, first)["id"] == me(client, again)["id"]


def test_linked_in_settings_then_signs_in(client, fakes):
    tokens = signup(client)
    fakes.social["g1"] = {"sub": "g1", "email": "me@example.com", "email_verified": True}
    ok(client.post("/users/me/social-accounts", json={"provider": "google", "id_token": "g1"},
                   headers={"Authorization": f"Bearer {tokens['access_token']}"}))
    body = social(client, fakes, "google", "g1")
    assert body["status"] == "authenticated"
    assert me(client, body)["id"] == me(client, tokens)["id"]


def test_unverified_provider_email_reveals_nothing(client, fakes):
    signup(client)
    fakes.social["g1"] = {"sub": "g1", "email": "me@example.com", "email_verified": False}
    body = ok(client.post("/auth/oauth/google", json={"id_token": "g1", "auto_link": False}))
    assert body["status"] == "authenticated"
    assert me(client, body)["email"] != "me@example.com"


# ── 출시된 앱 (auto_link를 보내지 않는다) ────────────────────────────────

@pytest.mark.parametrize("provider", ["google", "apple"])
def test_released_app_still_links_by_email(client, fakes, provider):
    tokens = signup(client)
    fakes.social["s1"] = {"sub": "s1", "email": "me@example.com", "email_verified": True}
    body = ok(client.post(f"/auth/oauth/{provider}", json={"id_token": "s1"}))
    assert body["status"] == "authenticated"
    assert me(client, body)["id"] == me(client, tokens)["id"]
