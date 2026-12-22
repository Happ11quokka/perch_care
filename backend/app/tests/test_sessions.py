"""비밀번호를 다시 만들면 모든 기기에서 로그아웃된다. 로그인 시도는 이메일마다 제한한다."""
from datetime import datetime, timedelta, timezone

import pytest
from jose import jwt

from app.config import get_settings
from app.tests.conftest import _client

EMAIL = "me@example.com"
LOGIN = {"email": EMAIL, "password": "password1"}


def ok(response):
    assert response.status_code == 200, response.text
    return response.json()


def bearer(tokens):
    return {"Authorization": f"Bearer {tokens['access_token']}"}


def reset(client, fakes, password="changed22"):
    ok(client.post("/auth/reset-password", json={"email": EMAIL}))
    ok(client.post("/auth/update-password",
                   json={"email": EMAIL, "code": fakes.emails[-1]["code"], "new_password": password}))


# 앱이 쓰는 두 가지 로그인 확인(get_current_user, get_current_user_id)을 모두 본다.
@pytest.mark.parametrize("path", ["/users/me/profile", "/pets/", "/pets/active", "/hospitals"])
def test_reset_signs_out_every_session(client, fakes, path):
    sessions = [ok(client.post("/auth/signup", json=LOGIN)), ok(client.post("/auth/login", json=LOGIN))]
    for tokens in sessions:
        ok(client.get(path, headers=bearer(tokens)))

    reset(client, fakes)

    for tokens in sessions:
        # 출시된 앱은 두 번의 401(요청, 갱신)을 받으면 토큰을 지우고 로그인 화면으로 간다.
        assert client.get(path, headers=bearer(tokens)).status_code == 401
        assert client.post("/auth/refresh", json={"refresh_token": tokens["refresh_token"]}).status_code == 401

    tokens = ok(client.post("/auth/login", json={**LOGIN, "password": "changed22"}))
    refreshed = ok(client.post("/auth/refresh", json={"refresh_token": tokens["refresh_token"]}))
    for current in (tokens, refreshed):
        ok(client.get(path, headers=bearer(current)))


def test_other_accounts_stay_signed_in(client, new_user, fakes):
    other = new_user()
    ok(client.post("/auth/signup", json=LOGIN))
    reset(client, fakes)
    ok(other.get("/users/me/profile"))


def test_wrong_code_signs_nobody_out(client, fakes):
    tokens = ok(client.post("/auth/signup", json=LOGIN))
    ok(client.post("/auth/reset-password", json={"email": EMAIL}))
    code = "000000" if fakes.emails[-1]["code"] != "000000" else "111111"
    assert client.post("/auth/update-password",
                       json={"email": EMAIL, "code": code, "new_password": "changed22"}).status_code == 400
    ok(client.get("/users/me/profile", headers=bearer(tokens)))


def test_signed_out_devices_get_no_push(client, new_user, fakes, sql):
    other = new_user()
    tokens = ok(client.post("/auth/signup", json=LOGIN))
    device = {"token": "phone", "platform": "ios"}
    ok(client.post("/users/me/device-token", json=device, headers=bearer(tokens)))
    ok(other.post("/users/me/device-token", json={**device, "token": "other"}))
    reset(client, fakes)
    assert sql("SELECT token FROM device_tokens") == [{"token": "other"}]


def test_reset_and_device_moves_work_together(client, new_user, fakes, sql):
    """다른 계정으로 옮겨 간 기기는 남고, 다시 로그인한 기기는 다시 등록된다."""
    other = new_user()
    tokens = ok(client.post("/auth/signup", json=LOGIN))
    for name in ("moved", "mine"):
        ok(client.post("/users/me/device-token", json={"token": name, "platform": "ios"}, headers=bearer(tokens)))
    ok(other.post("/users/me/device-token", json={"token": "moved", "platform": "ios"}))
    reset(client, fakes)
    assert sql("SELECT token FROM device_tokens") == [{"token": "moved"}]

    # 끝난 로그인으로는 등록할 수 없다.
    mine = {"token": "mine", "platform": "ios"}
    assert client.post("/users/me/device-token", json=mine, headers=bearer(tokens)).status_code == 401
    tokens = ok(client.post("/auth/login", json={**LOGIN, "password": "changed22"}))
    ok(client.post("/users/me/device-token", json=mine, headers=bearer(tokens)))
    assert sql("SELECT token FROM device_tokens ORDER BY token") == [{"token": "mine"}, {"token": "moved"}]


def test_tokens_issued_before_the_version_keep_working_until_a_reset(client, fakes):
    """배포 전에 로그인한 앱은 그대로 쓰고, 비밀번호를 다시 만들면 로그아웃된다."""
    user_id = ok(client.get("/users/me/profile", headers=bearer(ok(client.post("/auth/signup", json=LOGIN)))))["id"]

    def old(kind):
        now = datetime.now(timezone.utc)
        return jwt.encode({"sub": user_id, "exp": now + timedelta(minutes=15), "iat": now, "type": kind},
                          get_settings().jwt_secret, algorithm="HS256")

    access, refresh = {"Authorization": f"Bearer {old('access')}"}, {"refresh_token": old("refresh")}
    ok(client.get("/pets/", headers=access))
    ok(client.post("/auth/refresh", json=refresh))
    reset(client, fakes)
    assert client.get("/pets/", headers=access).status_code == 401
    assert client.post("/auth/refresh", json=refresh).status_code == 401


# ── 이메일마다 세는 제한 ────────────────────────────────────────────────

def tries(path, body, count, subnet):
    return [_client(f"10.{subnet}.0.{i}").post(path, json=body).status_code for i in range(count)]


@pytest.mark.parametrize("registered", [True, False])
def test_login_failures_are_limited_per_email(client, registered):
    if registered:
        ok(client.post("/auth/signup", json=LOGIN))
    assert tries("/auth/login", {**LOGIN, "password": "wrong"}, 21, 1) == [401] * 20 + [429]
    # 대소문자를 바꿔도 같은 주소다
    assert tries("/auth/login", {**LOGIN, "email": "ME@example.com"}, 1, 2) == [429]


def test_login_success_clears_the_count(client):
    ok(client.post("/auth/signup", json=LOGIN))
    for subnet in (1, 2):
        assert set(tries("/auth/login", {**LOGIN, "password": "wrong"}, 19, subnet)) == {401}
        assert tries("/auth/login", LOGIN, 1, subnet + 10) == [200]


def test_reset_opens_login_again(client, fakes):
    ok(client.post("/auth/signup", json=LOGIN))
    tries("/auth/login", {**LOGIN, "password": "wrong"}, 21, 1)
    reset(client, fakes)
    ok(client.post("/auth/login", json={**LOGIN, "password": "changed22"}))


@pytest.mark.parametrize("registered", [True, False])
def test_reset_codes_per_address_are_limited(client, fakes, registered):
    if registered:
        ok(client.post("/auth/signup", json=LOGIN))
    assert tries("/auth/reset-password", {"email": EMAIL}, 6, 1) == [200] * 5 + [429]
    assert len(fakes.emails) == (5 if registered else 0)
