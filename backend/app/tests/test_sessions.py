"""비밀번호를 다시 만들면 모든 기기에서, 소셜 연결을 끊으면 다른 기기에서 로그아웃된다.
로그인 시도와 재설정 코드는 이메일마다, 접속한 곳마다 제한한다."""
import time
from datetime import datetime, timedelta, timezone
from types import SimpleNamespace

import pytest
from jose import jwt
from limits.storage import memory

from app.config import get_settings
from app.main import app
from app.tests.conftest import _client

EMAIL = "me@example.com"
LOGIN = {"email": EMAIL, "password": "password1"}


def ok(response):
    assert response.status_code == 200, response.text
    return response.json()


def bearer(tokens):
    return {"Authorization": f"Bearer {tokens['access_token']}"}


def old_tokens(user_id):
    """버전도 기기도 적혀 있지 않던 때의 토큰."""
    now = datetime.now(timezone.utc)
    return {f"{kind}_token": jwt.encode(
        {"sub": user_id, "exp": now + timedelta(minutes=15), "iat": now, "type": kind},
        get_settings().jwt_secret, algorithm="HS256") for kind in ("access", "refresh")}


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

    tokens = old_tokens(user_id)
    assert is_signed_in(client, tokens)
    reset(client, fakes)
    assert not is_signed_in(client, tokens)


# ── 연결을 끊으면 다른 기기만 로그아웃된다 ───────────────────────────────

LINKS = "/users/me/social-accounts"


def link(client, fakes, tokens, sub="g1"):
    fakes.social[sub] = {"sub": sub, "email": f"{sub}@example.com", "email_verified": True}
    ok(client.post(LINKS, json={"provider": "google", "id_token": sub}, headers=bearer(tokens)))


def unlink(client, tokens):
    return client.delete(f"{LINKS}/google", headers=bearer(tokens)).status_code


def is_signed_in(client, tokens):
    reads = client.get("/pets/", headers=bearer(tokens)).status_code
    refreshes = client.post("/auth/refresh", json={"refresh_token": tokens["refresh_token"]}).status_code
    assert reads == refreshes, "요청과 갱신은 함께 되거나 함께 안 된다"
    return reads == 200


def refresh(client, tokens):
    return ok(client.post("/auth/refresh", json={"refresh_token": tokens["refresh_token"]}))


def test_unlinking_signs_out_the_other_devices(client, new_user, fakes):
    """지금 기기는 앱이 아무것도 하지 않아도 로그인이 유지된다. 출시된 앱도 같다."""
    someone_else = new_user()
    other, mine = ok(client.post("/auth/signup", json=LOGIN)), ok(client.post("/auth/login", json=LOGIN))
    link(client, fakes, mine)
    assert is_signed_in(client, other) and is_signed_in(client, mine)

    assert unlink(client, mine) == 204
    assert not is_signed_in(client, other)
    assert is_signed_in(client, mine)
    renewed = refresh(client, refresh(client, mine))
    assert is_signed_in(client, renewed)
    ok(someone_else.get("/pets/"))
    ok(client.post("/auth/login", json=LOGIN))


def test_only_the_device_that_unlinked_last_stays(client, fakes):
    first = ok(client.post("/auth/signup", json=LOGIN))
    link(client, fakes, first)
    assert unlink(client, first) == 204
    first = refresh(client, first)
    second = ok(client.post("/auth/login", json=LOGIN))
    link(client, fakes, second)
    assert is_signed_in(client, first)
    assert unlink(client, second) == 204
    assert (is_signed_in(client, first), is_signed_in(client, second)) == (False, True)


def test_a_reset_also_signs_out_the_device_that_unlinked(client, fakes):
    tokens = ok(client.post("/auth/signup", json=LOGIN))
    link(client, fakes, tokens)
    assert unlink(client, tokens) == 204
    reset(client, fakes)
    assert not is_signed_in(client, tokens)


def test_a_refused_unlink_signs_nobody_out(client, fakes):
    fakes.social["g1"] = {"sub": "g1", "email": EMAIL, "email_verified": True}
    other, mine = (ok(client.post("/auth/oauth/google", json={"id_token": "g1"})) for _ in range(2))
    assert unlink(client, mine) == 409
    assert client.delete(f"{LINKS}/apple", headers=bearer(mine)).status_code == 404
    assert is_signed_in(client, other) and is_signed_in(client, mine)


def test_devices_signed_out_by_unlinking_get_no_push(client, fakes, sql):
    other, mine = ok(client.post("/auth/signup", json=LOGIN)), ok(client.post("/auth/login", json=LOGIN))
    for name, tokens in (("other", other), ("mine", mine)):
        ok(client.post("/users/me/device-token", json={"token": name, "platform": "ios"}, headers=bearer(tokens)))
    link(client, fakes, mine)
    assert unlink(client, refresh(client, mine)) == 204
    assert sql("SELECT token FROM device_tokens") == [{"token": "mine"}]


def test_an_app_signed_in_before_the_deploy_can_unlink(client, fakes, sql):
    """배포 전 토큰에는 어느 기기인지가 없다. 앱은 401을 받으면 토큰을 갱신하고 다시 보낸다."""
    other = ok(client.post("/auth/signup", json=LOGIN))
    link(client, fakes, other)
    user_id = ok(client.get("/users/me/profile", headers=bearer(other)))["id"]
    mine = old_tokens(user_id)
    device = {"token": "phone", "platform": "ios"}

    assert unlink(client, mine) == 401
    assert client.post("/users/me/device-token", json=device, headers=bearer(mine)).status_code == 401
    mine = refresh(client, mine)
    ok(client.post("/users/me/device-token", json=device, headers=bearer(mine)))
    assert unlink(client, mine) == 204
    assert (is_signed_in(client, other), is_signed_in(client, mine)) == (False, True)
    assert sql("SELECT token FROM device_tokens") == [{"token": "phone"}]


# ── 이메일마다 세는 제한 ────────────────────────────────────────────────

WRONG = {**LOGIN, "password": "wrong"}


@pytest.fixture
def later(monkeypatch):
    """호출 제한이 보는 시계만 앞으로 돌린다."""
    passed = 0

    def run(seconds):
        nonlocal passed
        passed += seconds

    monkeypatch.setattr(memory, "time", SimpleNamespace(time=lambda: time.time() + passed))
    return run


@pytest.fixture
def tries(later):
    """한 곳에서 이어서 보낸다. 주소마다 분당 몇 번인지 세는 제한에는 걸리지 않게 1분씩 띄운다."""
    def run(path, body, count, place):
        replies = []
        for i in range(count):
            if i % 3 == 0:
                later(61)
            replies.append(_client(place).post(path, json=body).status_code)
        return replies

    return run


@pytest.mark.parametrize("registered", [True, False])
def test_wrong_passwords_are_limited_per_place(client, tries, registered):
    if registered:
        ok(client.post("/auth/signup", json=LOGIN))
    assert tries("/auth/login", WRONG, 21, "10.1.0.1") == [401] * 20 + [429]
    # 대소문자를 바꿔도 같은 이메일이다
    assert tries("/auth/login", {**LOGIN, "email": " ME@example.com"}, 1, "10.1.0.1") == [429]
    # 다른 곳에 있는 주인은 로그인할 수 있다
    assert tries("/auth/login", LOGIN, 1, "10.1.0.2") == [200 if registered else 401]


def test_wrong_passwords_are_limited_over_all_places(client, tries, later):
    ok(client.post("/auth/signup", json=LOGIN))
    ok(client.post("/auth/signup", json={**LOGIN, "email": "other@example.com"}))
    for place in range(10):
        assert tries("/auth/login", WRONG, 10, f"10.1.1.{place}") == [401] * 10
        later(-61 * 4)
    assert tries("/auth/login", WRONG, 1, "10.1.2.1") == [429]
    assert tries("/auth/login", LOGIN, 1, "10.1.2.2") == [429]
    assert tries("/auth/login", {**LOGIN, "email": "other@example.com"}, 1, "10.1.2.1") == [200]
    later(3600)
    assert tries("/auth/login", LOGIN, 1, "10.1.2.2") == [200]


def test_logging_in_is_not_counted(client, tries, later):
    ok(client.post("/auth/signup", json=LOGIN))
    assert set(tries("/auth/login", LOGIN, 25, "10.1.0.1")) == {200}


def test_login_clears_the_count_of_that_place_only(client, tries):
    ok(client.post("/auth/signup", json=LOGIN))
    for _ in range(2):
        assert set(tries("/auth/login", WRONG, 19, "10.1.0.1")) == {401}
        assert tries("/auth/login", LOGIN, 1, "10.1.0.1") == [200]
    assert tries("/auth/login", WRONG, 20, "10.1.0.2") == [401] * 20
    assert tries("/auth/login", LOGIN, 1, "10.1.0.1") == [200]
    assert tries("/auth/login", LOGIN, 1, "10.1.0.2") == [429]


def test_places_are_told_apart_behind_the_proxy(client, tries, monkeypatch):
    """운영에서는 연결 상대가 모두 프록시라 프록시가 적어 준 주소로 나눈다."""
    monkeypatch.setattr(get_settings(), "railway_environment_name", "production")
    ok(client.post("/auth/signup", json=LOGIN))

    def login(body, address):
        return _client("100.64.0.3").post("/auth/login", json=body, headers={"X-Real-IP": address}).status_code

    monkeypatch.setattr(app.state.limiter, "enabled", False)  # 주소마다 분당 10회는 여기서 보지 않는다
    assert [login(WRONG, "203.0.113.1") for _ in range(21)] == [401] * 20 + [429]
    assert login(LOGIN, "203.0.113.2") == 200


def test_reset_opens_login_again(client, tries, fakes):
    ok(client.post("/auth/signup", json=LOGIN))
    for place in range(5):
        tries("/auth/login", WRONG, 20, f"10.1.0.{place}")
    assert tries("/auth/login", LOGIN, 1, "10.0.0.1") == [429]
    reset(client, fakes)
    ok(client.post("/auth/login", json={**LOGIN, "password": "changed22"}))


RESET = "/auth/reset-password"


@pytest.mark.parametrize("registered", [True, False])
def test_reset_codes_are_limited_per_place(client, tries, fakes, registered):
    if registered:
        ok(client.post("/auth/signup", json=LOGIN))
    assert tries(RESET, {"email": EMAIL}, 6, "10.1.0.1") == [200] * 5 + [429]
    assert tries(RESET, {"email": "ME@example.com"}, 1, "10.1.0.1") == [429]
    # 다른 곳에 있는 주인은 코드를 받을 수 있다
    assert tries(RESET, {"email": EMAIL}, 1, "10.1.0.2") == [200]
    assert len(fakes.emails) == (6 if registered else 0)


def test_reset_codes_per_place_and_day(client, tries, later):
    for _ in range(2):
        assert tries(RESET, {"email": EMAIL}, 5, "10.1.0.1") == [200] * 5
        later(3600)
    assert tries(RESET, {"email": EMAIL}, 1, "10.1.0.1") == [429]
    assert tries(RESET, {"email": EMAIL}, 1, "10.1.0.2") == [200]


def test_reset_codes_are_limited_over_all_places(client, tries, later):
    """메일함이 코드로 차지 않게 어디서 요청하든 이메일 하나에 시간당 25번, 하루 50번까지 보낸다."""
    for hour in range(2):
        for place in range(5):
            assert tries(RESET, {"email": EMAIL}, 5, f"10.1.{hour}.{place}") == [200] * 5
            later(-61 * 2)
        assert tries(RESET, {"email": EMAIL}, 1, "10.1.9.1") == [429]
        later(3600)
    assert tries(RESET, {"email": EMAIL}, 1, "10.1.9.1") == [429]
    assert tries(RESET, {"email": "other@example.com"}, 1, "10.1.9.1") == [200]
