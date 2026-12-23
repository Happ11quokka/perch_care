"""확인한 적 없는 이메일의 계정에 소셜 로그인이 자동으로 연결되거나(출시된 앱) 비밀번호를 다시 만들 때.

새 로그인만 남고, 주인에게 메일로 알린다. 지워진 로그인으로 다시 들어오면 새 앱은 빈 계정을 만들지 않는다.
"""
from datetime import datetime, timedelta, timezone

import pytest
from fastapi.testclient import TestClient

from app.main import app
from app.tests.test_login_methods import LINKS, PASSWORD, access, link, me, ok, signed_in, signup
from app.utils import email

ME = "me@example.com"
HIDDEN = "x7k2@privaterelay.appleid.com"  # Apple의 이메일 가리기


def released(client, fakes, provider="google", sub="g1", address=ME, **options):
    """출시된 앱의 소셜 로그인. auto_link를 보내지 않는다."""
    fakes.social[sub] = {"sub": sub, "email": address, "email_verified": True}
    credential = "access_token" if provider == "kakao" else "id_token"
    return client.post(f"/auth/oauth/{provider}", json={credential: sub, **options.pop("body", {})}, **options)


def new_app(client, fakes, provider, sub, address=ME):
    return ok(released(client, fakes, provider, sub, address, body={"auto_link": False}))


def reset_code(client, fakes):
    ok(client.post("/auth/reset-password", json={"email": ME}))
    return fakes.emails[-1]["code"]


def update_password(client, code, **options):
    return client.post("/auth/update-password", json={"email": ME, "code": code, "new_password": "changed22"}, **options)


def reset(client, fakes, **options):
    """메일로 받은 코드로 비밀번호를 다시 만들고 로그인한다."""
    # 출시된 앱도 쓰는 응답이라 형태가 바뀌면 안 된다
    assert ok(update_password(client, reset_code(client, fakes), **options)) == {
        "message": "Password updated successfully"}
    return ok(client.post("/auth/login", json={"email": ME, "password": "changed22"}))


@pytest.fixture
def account(client, fakes):
    """주소를 확인하지 않은 계정. 이메일을 가린 Apple이 연결돼 있고 새가 한 마리 있다."""
    tokens = signup(client)
    headers = {"Authorization": f"Bearer {tokens['access_token']}"}
    fakes.social["a1"] = {"sub": "a1", "email": HIDDEN, "email_verified": True}
    ok(client.post(LINKS, json={"provider": "apple", "id_token": "a1"}, headers=headers))
    assert client.post("/pets/", json={"name": "코코", "species": "앵무새"}, headers=headers).status_code == 201
    return me(client, tokens)


def test_only_the_new_login_is_left(client, fakes, account):
    before = ok(released(client, fakes, "apple", "a1", HIDDEN))
    linked = ok(released(client, fakes))

    profile = me(client, linked)
    assert (profile["id"], linked["has_pets"]) == (account["id"], True)
    assert profile["has_password"] is False
    assert [a["provider"] for a in profile["social_accounts"]] == ["google"]
    assert access(client, before) == 401
    assert me(client, ok(released(client, fakes, "apple", "a1", HIDDEN)))["id"] != account["id"]


def test_logins_with_the_same_address_can_be_used_side_by_side_afterwards(client, fakes, account):
    """주소가 확인됐으므로 다음 로그인을 연결할 때는 아무것도 지우지 않는다."""
    first = ok(released(client, fakes))
    second = ok(released(client, fakes, "apple", "a2"))
    third = ok(released(client, fakes))
    assert [access(client, t) for t in (first, second, third)] == [200] * 3
    assert sorted(a["provider"] for a in me(client, third)["social_accounts"]) == ["apple", "google"]
    assert len(fakes.notices) == 1


def test_google_then_apple_then_a_password_by_email(client, fakes, account):
    google = ok(released(client, fakes))
    apple = ok(released(client, fakes, "apple", "a2"))
    ok(client.post("/auth/reset-password", json={"email": ME}))
    ok(client.post("/auth/update-password", json={
        "email": ME, "code": fakes.emails[-1]["code"], "new_password": "changed22"}))
    # 비밀번호를 만들면 늘 모든 기기에서 로그아웃된다. 연결된 로그인은 남는다.
    assert access(client, google) == access(client, apple) == 401
    password = ok(client.post("/auth/login", json={"email": ME, "password": "changed22"}))

    sessions = [password, ok(released(client, fakes)), ok(released(client, fakes, "apple", "a2")),
                ok(released(client, fakes, "kakao", "k1"))]  # 하나 더 연결해도 그대로다
    assert [access(client, t) for t in sessions] == [200] * 4
    assert {me(client, t)["id"] for t in sessions} == {account["id"]}
    ok(client.post("/auth/login", json={"email": ME, "password": "changed22"}))
    assert len(fakes.notices) == 1


# ── 주인에게 보내는 메일 ─────────────────────────────────────────────────

@pytest.mark.parametrize("header, name, words", [
    (None, "카카오", ["지우고", "로그아웃", "비밀번호", "연결", "답장"]),
    ("en-US,en;q=0.9", "Kakao", ["removed", "logged out", "password", "link it again", "reply"]),
    ("zh-Hans-CN", "Kakao", ["移除", "退出登录", "密码", "重新关联", "回复"]),
])
def test_the_owner_is_told_by_mail(client, fakes, account, header, name, words):
    ok(released(client, fakes, "kakao", "k1", headers={"Accept-Language": header} if header else {}))
    [mail] = fakes.notices
    assert mail["to"] == ME
    assert name in mail["subject"]
    for body in (mail["text"], mail["html"]):
        assert [w for w in [name, *words] if w not in body] == []
        assert "http" not in body and "{" not in body


def test_the_login_does_not_wait_for_the_mail(client, fakes, account, sql, monkeypatch):
    events = []

    def deliver(*mail):
        events.append("mail")
        assert [r["provider"] for r in sql("SELECT provider FROM social_accounts")] == ["google"]

    async def recorded(scope, receive, send):
        async def note(message):
            if message["type"] == "http.response.body" and not message.get("more_body"):
                events.append("response")
            await send(message)
        await app(scope, receive, note)

    monkeypatch.setattr(email, "_deliver", deliver)
    ok(released(TestClient(recorded, base_url="http://testserver/api/v1"), fakes))
    assert events == ["response", "mail"]


def test_a_mail_that_cannot_be_sent_does_not_fail_the_login(client, fakes, account, monkeypatch, caplog):
    def fail(*mail):
        raise OSError("mail server is down")

    monkeypatch.setattr(email, "_deliver", fail)
    assert access(client, ok(released(client, fakes))) == 200
    assert "Failed to send login added notice: OSError" in caplog.text
    assert ME not in caplog.text


def test_nobody_is_mailed_when_nothing_was_removed(client, fakes):
    ok(released(client, fakes))  # 새 계정
    ok(released(client, fakes))  # 다시 로그인
    ok(released(client, fakes, "apple", "a2"))  # 확인한 주소에 자동 연결
    other = signed_in(client, signup(client, "other@example.com"))
    link(other, fakes, "google", "g9")  # 설정에서 연결
    assert fakes.notices == []


# ── 지워진 로그인으로 다시 들어올 때 (새 앱) ────────────────────────────────

def test_a_removed_login_is_shown_another_way_in(client, fakes, account, sql):
    ok(released(client, fakes))
    body = new_app(client, fakes, "apple", "a1", HIDDEN)
    assert body["status"] == "account_exists"
    assert body["access_token"] is None and body["refresh_token"] is None
    assert len(sql("SELECT id FROM users")) == 1
    # 그 계정의 주인인지 알 수 없으므로 주소도 지금의 로그인 방법도 알려 주지 않는다
    assert (body["provider_email"], body["login_methods"]) == (None, [])
    assert ME not in str(body) and "google" not in str(body)


def test_the_owner_gets_back_by_email_and_links_apple_again(client, fakes, account):
    ok(released(client, fakes))
    ok(client.post("/auth/reset-password", json={"email": ME}))
    ok(client.post("/auth/update-password", json={
        "email": ME, "code": fakes.emails[-1]["code"], "new_password": "changed22"}))
    tokens = ok(client.post("/auth/login", json={"email": ME, "password": "changed22"}))
    assert (me(client, tokens)["id"], tokens["has_pets"]) == (account["id"], True)

    ok(client.post(LINKS, json={"provider": "apple", "id_token": "a1"},
                   headers={"Authorization": f"Bearer {tokens['access_token']}"}))
    again = new_app(client, fakes, "apple", "a1", HIDDEN)
    assert (again["status"], me(client, again)["id"]) == ("authenticated", account["id"])


def test_a_login_linked_again_is_no_longer_a_removed_one(client, fakes, account, sql):
    tokens = ok(released(client, fakes))
    api = signed_in(client, tokens)
    ok(api.post(LINKS, json={"provider": "apple", "id_token": "a1"}))
    assert api.delete(f"{LINKS}/apple").status_code == 204
    # 스스로 끊은 뒤에는 전처럼 새 계정으로 시작한다
    assert new_app(client, fakes, "apple", "a1", HIDDEN)["status"] == "authenticated"


def test_a_removed_login_starts_fresh_when_the_account_is_deleted(client, fakes, account, sql):
    tokens = ok(released(client, fakes))
    assert signed_in(client, tokens).delete("/users/me").status_code == 204
    assert sql("SELECT * FROM unlinked_logins") == []
    assert new_app(client, fakes, "apple", "a1", HIDDEN)["status"] == "authenticated"


def test_the_released_app_still_signs_in_with_a_removed_login(client, fakes, account):
    """출시된 앱은 안내를 보여 줄 수 없어 전처럼 새 계정이 된다. 원래 계정은 그대로다."""
    linked = ok(released(client, fakes))
    body = ok(released(client, fakes, "apple", "a1", HIDDEN))
    assert (body["status"], body["has_pets"]) == ("authenticated", False)
    assert access(client, linked) == 200


# ── 같은 때에 설정에서 연결하면 ─────────────────────────────────────────────

def test_a_session_that_ended_meanwhile_cannot_link_a_login(client, fakes, monkeypatch, sql):
    tokens = signup(client)

    class Identities(dict):
        def get(self, token):
            if token == "a1":  # 제공자의 답을 기다리는 사이에 새 로그인이 연결된다
                ok(released(client, fakes))
            return super().get(token)

    from app.utils import security
    fakes.social = Identities(a1={"sub": "a1", "email": HIDDEN, "email_verified": True})
    for verify in ("verify_google_id_token", "verify_apple_id_token"):
        monkeypatch.setattr(security, verify, fakes.social.get)
    late = client.post(LINKS, json={"provider": "apple", "id_token": "a1"},
                       headers={"Authorization": f"Bearer {tokens['access_token']}"})
    assert late.status_code == 401
    assert [r["provider"] for r in sql("SELECT provider FROM social_accounts")] == ["google"]


# ── 비밀번호를 다시 만들 때 ─────────────────────────────────────────────────

def test_a_reset_leaves_only_the_new_password(client, fakes, account):
    before = ok(released(client, fakes, "apple", "a1", HIDDEN))
    tokens = reset(client, fakes)

    profile = me(client, tokens)
    assert (profile["id"], tokens["has_pets"], profile["has_password"]) == (account["id"], True, True)
    assert profile["social_accounts"] == []
    assert access(client, before) == 401
    assert client.post("/auth/refresh", json={"refresh_token": before["refresh_token"]}).status_code == 401


def test_a_login_removed_by_a_reset_is_shown_another_way_in(client, fakes, account, sql):
    tokens = reset(client, fakes)
    body = new_app(client, fakes, "apple", "a1", HIDDEN)
    assert (body["status"], body["provider_email"], body["login_methods"]) == ("account_exists", None, [])
    assert body["access_token"] is None and ME not in str(body)
    assert len(sql("SELECT id FROM users")) == 1

    ok(signed_in(client, tokens).post(LINKS, json={"provider": "apple", "id_token": "a1"}))
    again = new_app(client, fakes, "apple", "a1", HIDDEN)
    assert (again["status"], me(client, again)["id"]) == ("authenticated", account["id"])


def test_logins_added_after_a_reset_stay(client, fakes, account):
    """정리는 한 번뿐이다. 그 뒤의 자동 연결도, 다음 재설정도 아무것도 지우지 않는다."""
    password = reset(client, fakes)
    google = ok(released(client, fakes))
    apple = ok(released(client, fakes, "apple", "a2"))
    assert [access(client, t) for t in (password, google, apple)] == [200] * 3

    tokens = reset(client, fakes)
    profile = me(client, tokens)
    assert profile["id"] == account["id"]
    assert sorted(a["provider"] for a in profile["social_accounts"]) == ["apple", "google"]
    assert len(fakes.notices) == 1


def test_a_confirmed_account_keeps_its_logins_on_a_reset(client, fakes):
    ok(client.post("/auth/signup/code", json={"email": ME}))
    tokens = ok(client.post("/auth/signup/verified", json={
        "email": ME, "code": fakes.emails[-1]["code"], "password": PASSWORD}))
    link(signed_in(client, tokens), fakes, "apple", "a1")
    assert [a["provider"] for a in me(client, reset(client, fakes))["social_accounts"]] == ["apple"]
    assert fakes.notices == []


def test_an_old_google_account_can_make_a_password_and_link_google_again(client, fakes, sql):
    """전에 구글로 가입한 계정. 주소가 같아 새 앱은 이메일 로그인을, 출시된 앱은 같은 계정을 연다."""
    account = me(client, ok(released(client, fakes)))
    sql("UPDATE users SET email_verified_at = NULL")
    reset(client, fakes)
    body = new_app(client, fakes, "google", "g1")
    assert (body["status"], body["provider_email"], body["login_methods"]) == ("account_exists", ME, ["email"])

    google = ok(released(client, fakes))
    assert me(client, google)["id"] == account["id"]
    assert sql("SELECT * FROM unlinked_logins") == []  # 다시 연결됐다


@pytest.mark.parametrize("problem, status", [("wrong", 400), ("expired", 400), ("too many", 429)])
def test_a_reset_that_fails_changes_nothing(client, fakes, account, sql, problem, status):
    before = ok(released(client, fakes, "apple", "a1", HIDDEN))
    code = reset_code(client, fakes)
    if problem == "wrong":
        code = "000000" if code != "000000" else "111111"
    elif problem == "expired":
        sql("UPDATE password_reset_codes SET expires_at = :at", at=datetime.now(timezone.utc) - timedelta(minutes=1))
    else:
        sql("UPDATE password_reset_codes SET attempts = 5")
    assert update_password(client, code).status_code == status

    assert [a["provider"] for a in me(client, before)["social_accounts"]] == ["apple"]
    ok(client.post("/auth/login", json={"email": ME, "password": PASSWORD}))
    assert sql("SELECT email_verified_at FROM users") == [{"email_verified_at": None}]
    assert sql("SELECT * FROM unlinked_logins") == [] and fakes.notices == []


@pytest.mark.parametrize("header, words", [
    (None, ["비밀번호를 다시 만들", "끊고", "로그아웃", "다시 연결", "답장"]),
    ("en-US,en;q=0.9", ["password was reset", "unlinked", "logged out", "link it again", "reply"]),
    ("zh-Hans-CN", ["重新设置了密码", "解除", "退出登录", "重新关联", "回复"]),
])
def test_the_owner_is_told_about_a_reset_by_mail(client, fakes, account, header, words):
    reset(client, fakes, headers={"Accept-Language": header} if header else {})
    [mail] = fakes.notices
    assert mail["to"] == ME
    for body in (mail["text"], mail["html"]):
        assert [w for w in words if w not in body] == []
        assert "http" not in body and "{" not in body and ME not in body
        assert fakes.emails[-1]["code"] not in body


def test_a_reset_that_removes_no_login_is_not_mailed(client, fakes):
    signup(client)
    reset(client, fakes)
    assert fakes.notices == []


def test_a_mail_that_cannot_be_sent_does_not_fail_the_reset(client, fakes, account, sql, monkeypatch, caplog):
    left = []

    def fail(*mail):
        left.append(sql("SELECT provider FROM social_accounts"))  # 이미 저장한 뒤에 보낸다
        raise OSError(f"mail server refused {ME}")

    monkeypatch.setattr(email, "_deliver", fail)
    assert me(client, reset(client, fakes))["social_accounts"] == []
    assert left == [[]]
    assert "Failed to send password reset notice: OSError" in caplog.text
    assert ME not in caplog.text and fakes.emails[-1]["code"] not in caplog.text


def test_a_login_cannot_be_linked_while_the_password_is_being_reset(client, fakes, monkeypatch, sql):
    tokens = signup(client)
    code = reset_code(client, fakes)

    class Identities(dict):
        def get(self, token):  # 제공자의 답을 기다리는 사이에 주인이 비밀번호를 다시 만든다
            ok(update_password(client, code))
            return super().get(token)

    from app.utils import security
    identities = Identities(a1={"sub": "a1", "email": HIDDEN, "email_verified": True})
    monkeypatch.setattr(security, "verify_apple_id_token", identities.get)
    late = signed_in(client, tokens).post(LINKS, json={"provider": "apple", "id_token": "a1"})
    assert late.status_code == 401
    assert sql("SELECT provider FROM social_accounts") == []
