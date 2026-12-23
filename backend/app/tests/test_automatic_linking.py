"""확인한 적 없는 이메일의 계정에 소셜 로그인이 자동으로 연결되거나(출시된 앱) 비밀번호를 다시 만들 때.

새 로그인만 남고, 주인에게 메일로 알린다. 지워진 로그인으로 다시 들어오면 새 앱은 빈 계정을 만들지 않는다.
"""
import asyncio
from datetime import datetime, timedelta, timezone

import httpx
import pytest
from sqlalchemy import text
from fastapi.testclient import TestClient

from app.database import async_session_factory
from app.main import app
from app.services import auth_service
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
    (None, "카카오", ["확인한 기록이 없어서", "지우고", "로그아웃", "비밀번호", "설정의 ‘연결된 계정’", "답장"]),
    ("en-US,en;q=0.9", "Kakao", ["no record", "removed", "logged out", "password", "link it again", "Settings > Linked accounts", "reply"]),
    ("zh-Hans-CN", "Kakao", ["没有此邮箱的验证记录", "移除", "退出登录", "密码", "重新关联", "“设置”的“关联账号”", "回复"]),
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
    (None, ["비밀번호를 다시 만들", "확인한 기록이 없어서", "끊고", "로그아웃", "설정의 ‘연결된 계정’", "다시 연결", "답장"]),
    ("en-US,en;q=0.9", ["password was reset", "no record", "unlinked", "logged out", "link it again", "Settings > Linked accounts", "reply"]),
    ("zh-Hans-CN", ["重新设置了密码", "没有此邮箱的验证记录", "解除", "退出登录", "重新关联", "“设置”的“关联账号”", "回复"]),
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


# ── 비밀번호를 다시 만드는 것과 겹친 요청 ─────────────────────────────────────

def during_the_reset(client, fakes, monkeypatch, request: dict):
    """재설정이 연결을 지우고 아직 저장하지 않은 때에 request를 보낸다. (기다렸는지, request의 응답)을 준다."""
    code = reset_code(client, fakes)
    set_password = auth_service._set_password

    async def run():
        removed, go_on = asyncio.Event(), asyncio.Event()

        async def paused(*args):
            removed.set()
            await go_on.wait()
            await set_password(*args)

        monkeypatch.setattr(auth_service, "_set_password", paused)
        async with httpx.AsyncClient(transport=httpx.ASGITransport(app), base_url=str(client.base_url)) as api:
            resetting = asyncio.create_task(api.post("/auth/update-password", json={
                "email": ME, "code": code, "new_password": "changed22"}))
            await asyncio.wait_for(removed.wait(), 10)
            other = asyncio.create_task(api.request(**request))
            await asyncio.wait({other}, timeout=1)
            waited = not other.done()
            go_on.set()
            ok(await resetting)
            return waited, await other

    return asyncio.run(run())


def test_a_login_cannot_slip_in_while_the_password_is_being_reset(client, fakes, monkeypatch, sql):
    tokens = signup(client)
    fakes.social["g7"] = {"sub": "g7", "email": "g7@example.com", "email_verified": True}
    waited, late = during_the_reset(client, fakes, monkeypatch, {
        "method": "POST", "url": LINKS, "json": {"provider": "google", "id_token": "g7"},
        "headers": {"Authorization": f"Bearer {tokens['access_token']}"}})
    assert (waited, late.status_code) == (True, 401)
    assert sql("SELECT provider FROM social_accounts") == []


def test_a_device_cannot_register_while_the_password_is_being_reset(client, fakes, monkeypatch, sql):
    tokens = signup(client)
    waited, late = during_the_reset(client, fakes, monkeypatch, {
        "method": "POST", "url": "/users/me/device-token", "json": {"token": "old", "platform": "ios"},
        "headers": {"Authorization": f"Bearer {tokens['access_token']}"}})
    assert (waited, late.status_code) == (True, 401)
    assert sql("SELECT token FROM device_tokens") == []


@pytest.mark.parametrize("what", ["reset", "device", "link", "unlink", "auto link"])
def test_a_running_answer_does_not_hold_up_the_account(client, fakes, account, what):
    """AI 답을 기다리는 요청은 사용자를 가리키는 줄을 넣은 채 트랜잭션을 열어 둔다."""
    tokens = ok(released(client, fakes, "apple", "a1", HIDDEN))
    for sub, address in (("g1", ME), ("g7", "g7@example.com")):
        fakes.social[sub] = {"sub": sub, "email": address, "email_verified": True}
    method, url, body = {
        "reset": ("POST", "/auth/update-password",
                  {"email": ME, "code": reset_code(client, fakes), "new_password": "changed22"}),
        "device": ("POST", "/users/me/device-token", {"token": "phone", "platform": "ios"}),
        "link": ("POST", LINKS, {"provider": "google", "id_token": "g7"}),
        "unlink": ("DELETE", f"{LINKS}/apple", None),
        "auto link": ("POST", "/auth/oauth/google", {"id_token": "g1"}),
    }[what]

    async def run():
        async with (async_session_factory() as answering,
                    httpx.AsyncClient(transport=httpx.ASGITransport(app), base_url=str(client.base_url)) as api):
            await answering.execute(text(
                "INSERT INTO unlinked_logins (provider, provider_id, user_id, created_at)"
                " VALUES ('test', 'open', :id, now())"), {"id": account["id"]})
            sent = asyncio.create_task(api.request(
                method, url, json=body, headers={"Authorization": f"Bearer {tokens['access_token']}"}))
            await asyncio.wait({sent}, timeout=3)
            finished = sent.done()
            await answering.rollback()
            return finished, (await sent).is_success

    assert asyncio.run(run()) == (True, True)


# ── 대소문자만 다른 주소 ────────────────────────────────────────────────────

def test_an_address_in_another_case_is_the_same_account(client, fakes, sql):
    account = me(client, signup(client, "Me@Example.com"))
    linked = ok(released(client, fakes))
    assert me(client, linked)["id"] == account["id"]

    again = client.post("/auth/signup", json={"email": "ME@example.com", "password": PASSWORD})
    assert (again.status_code, again.json()) == (409, {"detail": "Signup failed"})
    assert sql("SELECT email FROM users") == [{"email": "Me@Example.com"}]  # 저장된 주소는 그대로다


def test_google_comes_back_to_the_account_after_a_reset_in_another_case(client, fakes, sql):
    tokens = signup(client, "Me@Example.com")
    fakes.social["g1"] = {"sub": "g1", "email": ME, "email_verified": True}
    ok(signed_in(client, tokens).post(LINKS, json={"provider": "google", "id_token": "g1"}))
    account = me(client, reset(client, fakes))
    assert me(client, ok(released(client, fakes)))["id"] == account["id"]
    assert me(client, reset(client, fakes))["id"] == account["id"]
    assert len(sql("SELECT id FROM users")) == 1


def test_two_accounts_that_differ_only_in_case_stay_apart(client, fakes, sql):
    """전에 만들어진 두 계정. 적은 그대로의 주소가 먼저다."""
    addresses = ("Me@Example.com", ME)
    ids = {}
    for n, address in enumerate(addresses):
        signup(client, f"u{n}@example.com")
        sql("UPDATE users SET email = :to WHERE email = :of", to=address, of=f"u{n}@example.com")

    for n, address in enumerate(addresses):
        ids[address] = me(client, ok(client.post("/auth/login", json={"email": address, "password": PASSWORD})))["id"]
        assert me(client, ok(released(client, fakes, "google", f"g{n}", address)))["id"] == ids[address]
    assert len(set(ids.values())) == 2

    for n, address in enumerate(addresses):
        ok(client.post("/auth/reset-password", json={"email": address}))
        code, new = fakes.emails[-1], {"email": address, "password": f"changed{n}{n}"}
        assert code["to"] == address
        ok(client.post("/auth/verify-reset-code", json={"email": address, "code": code["code"]}))
        # 한 계정에 보낸 코드로 다른 계정의 비밀번호를 바꿀 수 없다
        assert client.post("/auth/update-password", json={
            "email": addresses[1 - n], "code": code["code"], "new_password": "stolen222"}).status_code == 400
        ok(client.post("/auth/update-password", json={
            "email": address, "code": code["code"], "new_password": new["password"]}))
        assert me(client, ok(client.post("/auth/login", json=new)))["id"] == ids[address]


# ── 메일의 언어 ──────────────────────────────────────────────────────────

def speaks(sql, account, saved, devices):
    """설정에 저장된 언어와, 오래된 것부터 등록한 기기의 언어."""
    sql("UPDATE users SET language = :saved", saved=saved)
    for n, language in enumerate(devices):
        sql("INSERT INTO device_tokens (id, user_id, token, platform, language, created_at, updated_at)"
            " VALUES (gen_random_uuid(), :user, :token, 'ios', :language, now(), now() + :n * interval '1 minute')",
            user=account["id"], token=f"phone{n}", language=language, n=n)


LANGUAGES = pytest.mark.parametrize("saved, devices, header, language", [
    (None, [], None, "ko"),
    (None, ["zh", "en"], None, "en"),  # 출시된 앱만 쓴 사람은 기기에만 언어가 있다
    ("zh", ["en"], None, "zh"),
    ("zh", ["zh"], "en-US", "en"),
])


@LANGUAGES
def test_the_language_of_the_reset_mails(client, fakes, account, sql, saved, devices, header, language):
    speaks(sql, account, saved, devices)
    headers = {"Accept-Language": header} if header else {}
    ok(client.post("/auth/reset-password", json={"email": ME}, headers=headers))
    assert fakes.emails[-1]["language"] == language
    ok(update_password(client, fakes.emails[-1]["code"], headers=headers))
    assert email._PASSWORD_RESET_TEXT[language][0] in fakes.notices[-1]["subject"]


@LANGUAGES
def test_the_language_of_the_linking_mail(client, fakes, account, sql, saved, devices, header, language):
    speaks(sql, account, saved, devices)
    ok(released(client, fakes, headers={"Accept-Language": header} if header else {}))
    assert email._LOGIN_ADDED_TEXT[language][0].format(provider="Google") in fakes.notices[-1]["subject"]


def test_asking_for_a_code_answers_the_same_whether_or_not_there_is_an_account(client, fakes, account, sql):
    sql("UPDATE users SET language = 'zh'")
    answers = [client.post("/auth/reset-password", json={"email": e}) for e in (ME, "nobody@example.com")]
    assert answers[0].status_code == answers[1].status_code == 200
    assert answers[0].json() == answers[1].json()
    assert [m["to"] for m in fakes.emails] == [ME]
