"""확인한 적 없는 이메일의 계정에 소셜 로그인이 자동으로 연결될 때 (출시된 앱).

새 로그인만 남고, 주인에게 메일로 알린다. 지워진 로그인으로 다시 들어오면 새 앱은 빈 계정을 만들지 않는다.
"""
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
