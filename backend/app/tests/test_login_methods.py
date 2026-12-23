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


def test_exact_address_wins_over_a_case_variant(client, sql):
    """이제는 새로 생기지 않지만 전에 만들어진 계정이 있을 수 있다."""
    first = me(client, signup(client, "Me@Example.com"))
    other = me(client, signup(client, "other@example.com"))
    sql("UPDATE users SET email = 'me@example.com' WHERE id = :id", id=other["id"])
    second = {**other, "email": "me@example.com"}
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
    account = me(client, signup(client))
    body = auto_link(client, fakes, "s1", provider)
    assert body["status"] == "authenticated"
    assert me(client, body)["id"] == account["id"]


def auto_link(client, fakes, sub="s1", provider="google"):
    fakes.social[sub] = {"sub": sub, "email": "me@example.com", "email_verified": True}
    return ok(client.post(f"/auth/oauth/{provider}", json={"id_token": sub}))


def access(client, tokens):
    return client.get("/pets/", headers={"Authorization": f"Bearer {tokens['access_token']}"}).status_code


def test_linking_an_unconfirmed_address_starts_its_login_over(client, fakes, sql):
    """가입할 때 주소를 확인하지 않은 계정은 주소의 주인이 소셜로 들어오면 그 로그인만 남는다."""
    before = signup(client)
    ok(client.post("/users/me/device-token", json={"token": "old", "platform": "ios"},
                   headers={"Authorization": f"Bearer {before['access_token']}"}))
    linked = auto_link(client, fakes)

    assert access(client, before) == 401
    assert client.post("/auth/refresh", json={"refresh_token": before["refresh_token"]}).status_code == 401
    assert sql("SELECT * FROM device_tokens") == []
    assert client.post("/auth/login", json={"email": "me@example.com", "password": PASSWORD}).status_code == 401
    assert access(client, linked) == 200
    assert me(client, linked)["has_password"] is False
    ok(client.post("/auth/refresh", json={"refresh_token": linked["refresh_token"]}))
    # 다음부터는 그냥 로그인이다
    assert auto_link(client, fakes)["status"] == "authenticated"
    assert access(client, linked) == 200


def test_the_owner_can_make_a_password_again_by_email(client, fakes):
    signup(client)
    linked = auto_link(client, fakes)
    ok(client.post("/auth/reset-password", json={"email": "me@example.com"}))
    ok(client.post("/auth/update-password", json={
        "email": "me@example.com", "code": fakes.emails[-1]["code"], "new_password": "changed22"}))
    tokens = ok(client.post("/auth/login", json={"email": "me@example.com", "password": "changed22"}))
    assert me(client, tokens)["id"] == me(client, auto_link(client, fakes))["id"]
    assert access(client, linked) == 401  # 비밀번호를 만들면 늘 모든 기기에서 로그아웃된다

    # 이제 주소를 확인했으므로 다른 소셜을 연결해도 비밀번호와 로그인이 남는다
    auto_link(client, fakes, "a1", "apple")
    assert access(client, tokens) == 200
    ok(client.post("/auth/login", json={"email": "me@example.com", "password": "changed22"}))


def test_linking_a_confirmed_address_changes_nothing_else(client, fakes):
    ok(client.post("/auth/signup/code", json={"email": "me@example.com"}))
    before = ok(client.post("/auth/signup/verified", json={
        "email": "me@example.com", "password": PASSWORD, "code": fakes.emails[-1]["code"]}))
    linked = auto_link(client, fakes)
    assert me(client, linked)["has_password"] is True
    assert access(client, before) == 200
    ok(client.post("/auth/login", json={"email": "me@example.com", "password": PASSWORD}))


def test_linking_in_settings_keeps_the_password_and_the_devices(client, fakes):
    """설정에서 연결하는 사람은 이미 그 계정에 로그인해 있다."""
    other = signup(client)
    mine = ok(client.post("/auth/login", json={"email": "me@example.com", "password": PASSWORD}))
    fakes.social["g1"] = {"sub": "g1", "email": "me@example.com", "email_verified": True}
    ok(client.post("/users/me/social-accounts", json={"provider": "google", "id_token": "g1"},
                   headers={"Authorization": f"Bearer {mine['access_token']}"}))
    assert access(client, other) == access(client, mine) == 200
    assert me(client, mine)["has_password"] is True


# ── 연결 끊기 ─────────────────────────────────────────────────────────

LINKS = "/users/me/social-accounts"


def signed_in(client, tokens):
    client.headers["Authorization"] = f"Bearer {tokens['access_token']}"
    return client


def link(api, fakes, provider, sub):
    fakes.social[sub] = {"sub": sub, "email": f"{sub}@example.com", "email_verified": True}
    credential = "access_token" if provider == "kakao" else "id_token"
    return ok(api.post(LINKS, json={"provider": provider, credential: sub}))


def methods(api):
    profile = ok(api.get("/users/me/profile"))
    return profile["has_password"], sorted(a["provider"] for a in profile["social_accounts"])


def test_the_last_login_method_cannot_be_unlinked(client, fakes):
    api = signed_in(client, social(client, fakes, "google", "g1"))
    assert methods(api) == (False, ["google"])
    assert api.delete(f"{LINKS}/google").status_code == 409

    link(api, fakes, "apple", "a1")
    assert api.delete(f"{LINKS}/google").status_code == 204
    assert api.delete(f"{LINKS}/apple").status_code == 409
    assert methods(api) == (False, ["apple"])


def test_a_password_is_a_login_method(client, fakes):
    api = signed_in(client, signup(client))
    link(api, fakes, "google", "g1")
    assert methods(api) == (True, ["google"])
    assert api.delete(f"{LINKS}/google").status_code == 204
    assert api.delete(f"{LINKS}/google").status_code == 404
    assert methods(api) == (True, [])
    # 끊은 계정으로는 이 계정에 들어올 수 없다
    assert social(client, fakes, "google", "g1")["status"] == "account_exists"


def test_kakao_alone_is_not_enough_for_the_new_app(client, fakes):
    api = signed_in(client, social(client, fakes, "google", "g1"))
    link(api, fakes, "kakao", "k1")
    assert api.delete(f"{LINKS}/google").status_code == 409
    assert api.delete(f"{LINKS}/kakao").status_code == 204


def test_two_accounts_of_one_provider(client, fakes):
    """출시된 앱은 같은 제공자의 계정을 둘 이상 연결할 수 있다."""
    api = signed_in(client, social(client, fakes, "google", "g1"))
    second = link(api, fakes, "google", "g2")
    assert api.delete(f"{LINKS}/google").status_code == 409  # 둘 다 끊으면 남는 방법이 없다
    assert api.delete(f"{LINKS}/apple", params={"account_id": second["id"]}).status_code == 404
    assert api.delete(f"{LINKS}/google", params={"account_id": second["id"]}).status_code == 204
    [left] = ok(api.get(LINKS))
    assert left["provider_email"] == "me@example.com"
    assert api.delete(f"{LINKS}/google", params={"account_id": left["id"]}).status_code == 409


def test_someone_elses_link_cannot_be_unlinked(client, new_user, fakes):
    other = new_user()
    theirs = link(other, fakes, "google", "g1")
    me_ = new_user()
    link(me_, fakes, "google", "g2")
    assert me_.delete(f"{LINKS}/google", params={"account_id": theirs["id"]}).status_code == 404
    assert len(ok(other.get(LINKS))) == 1
