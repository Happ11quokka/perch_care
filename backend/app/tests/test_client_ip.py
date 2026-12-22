"""호출 제한이 실제 사용자 주소로 세는지 본다."""
import pytest

from app.config import get_settings
from app.tests.conftest import _client

PROXY = "100.64.0.3"


@pytest.fixture
def on_railway(monkeypatch):
    monkeypatch.setattr(get_settings(), "railway_environment_name", "production")


def statuses(count, headers, peer=PROXY):
    """/auth/email-status는 IP마다 분당 10회다."""
    api = _client(peer)
    return [api.post("/auth/email-status", json={"email": "me@example.com"},
                     headers=headers(i) if callable(headers) else headers).status_code for i in range(count)]


def test_users_behind_the_proxy_do_not_share_a_limit(client, on_railway):
    assert statuses(11, {"X-Real-IP": "203.0.113.1"}) == [200] * 10 + [429]
    assert statuses(1, {"X-Real-IP": "203.0.113.2"}) == [200]
    # 프록시 주소가 바뀌어도 같은 사용자다
    assert statuses(1, {"X-Real-IP": "203.0.113.1"}, peer="100.64.0.9") == [429]


def test_other_address_headers_are_ignored(client, on_railway):
    def changing(i):
        return {"X-Real-IP": "203.0.113.1", "X-Forwarded-For": f"198.51.100.{i}", "Forwarded": f"for=198.51.100.{i}",
                "CF-Connecting-IP": f"198.51.100.{i}", "X-Demo-Client-IP": f"198.51.100.{i}"}

    assert statuses(11, changing)[-1] == 429


def test_header_is_not_read_outside_railway(client):
    assert statuses(11, lambda i: {"X-Real-IP": f"203.0.113.{i}"})[-1] == 429


@pytest.mark.parametrize("header", [
    lambda i: {},
    lambda i: {"X-Real-IP": f"not-an-ip-{i}"},
    lambda i: [("X-Real-IP", f"203.0.113.{i}"), ("X-Real-IP", "203.0.113.200")],
])
def test_unusable_header_falls_back_to_the_connection(client, on_railway, header):
    assert statuses(11, header)[-1] == 429


def test_one_ipv6_network_is_one_user(client, on_railway):
    assert statuses(11, lambda i: {"X-Real-IP": f"2001:db8:1:2::{i + 1:x}"})[-1] == 429
    assert statuses(1, {"X-Real-IP": "2001:db8:1:3::1"}) == [200]
    # IPv4를 IPv6로 적은 주소는 IPv4와 같다
    assert statuses(10, {"X-Real-IP": "::ffff:203.0.113.7"}) == [200] * 10
    assert statuses(1, {"X-Real-IP": "203.0.113.7"}) == [429]


def test_user_based_limits_use_the_same_address(on_railway):
    """로그인하지 않은 요청을 IP로 세는 다른 라우터도 같은 함수를 쓴다."""
    from starlette.requests import Request
    from app.routers import ai, demo, health_checks, reports

    request = Request({"type": "http", "client": (PROXY, 1), "headers": [(b"x-real-ip", b"203.0.113.1")]})
    keys = [ai._get_user_rate_limit_key(request), health_checks._get_user_rate_limit_key(request),
            reports._get_user_rate_limit_key(request), demo._demo_rate_limit_key(request)]
    assert keys == ["ip:203.0.113.1"] * 3 + ["demo:203.0.113.1"]
