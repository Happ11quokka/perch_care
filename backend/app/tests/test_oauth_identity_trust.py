"""소셜 로그인·연결은 검증된 토큰에서 나온 신원만 믿는지 확인한다.

요청 본문의 email / provider_id 는 누구나 적어 보낼 수 있으므로 계정 매칭에 쓰면 안 된다.
DB 없이 라우터 계층만 검증한다 (TestClient를 `with` 밖에서 써서 lifespan을 띄우지 않음).
"""
import time
import uuid
from datetime import datetime, timezone
from types import SimpleNamespace

import pytest
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric import rsa
from fastapi.testclient import TestClient
from google.auth import crypt
from google.auth import jwt as google_jwt

from app.config import get_settings
from app.database import get_db
from app.dependencies import get_current_user
from app.main import app
from app.services import auth_service, user_service
from app.utils import security

PREFIX = get_settings().api_v1_prefix
VICTIM = "victim@example.com"


@pytest.fixture
def calls(monkeypatch):
    seen = []

    async def fake_login(db, **kw):
        seen.append(kw)
        return {"status": "signup_required"}

    async def fake_link(db, **kw):
        seen.append(kw)
        return SimpleNamespace(id=uuid.uuid4(), provider=kw["provider"], provider_id=kw["provider_id"],
                               provider_email=kw["provider_email"], created_at=datetime.now(timezone.utc))

    async def no_db():
        yield None

    monkeypatch.setattr(auth_service, "oauth_login", fake_login)
    monkeypatch.setattr(user_service, "link_social_account", fake_link)
    app.dependency_overrides[get_db] = no_db
    app.dependency_overrides[get_current_user] = lambda: SimpleNamespace(id=uuid.uuid4())
    app.state.limiter.enabled = False
    yield seen
    app.state.limiter.enabled = True
    app.dependency_overrides.clear()


def _google(monkeypatch, **claims):
    monkeypatch.setattr(security.google_id_token, "verify_oauth2_token", lambda *a, **k: claims)


def _apple(monkeypatch, **claims):
    monkeypatch.setattr(security.settings, "apple_client_id", "test.app")
    monkeypatch.setattr(security, "_get_apple_public_key", lambda kid: "key")
    monkeypatch.setattr(security.jwt, "get_unverified_header", lambda t: {"kid": "k"})
    monkeypatch.setattr(security.jwt, "decode", lambda *a, **k: claims)


def _kakao(monkeypatch, account):
    monkeypatch.setattr(security.httpx, "get", lambda *a, **k: SimpleNamespace(
        status_code=200, json=lambda: {"id": 7, "kakao_account": account}))


def _login(provider, **body):
    return TestClient(app).post(f"{PREFIX}/auth/oauth/{provider}", json=body)


def _link(**body):
    return TestClient(app).post(f"{PREFIX}/users/me/social-accounts", json=body)


def test_google_tokens_for_the_ios_and_android_apps_only(monkeypatch):
    """직접 서명한 토큰을 Google 라이브러리가 그대로 검사한다. 서명을 확인할 공개 키만 바꾼다."""
    key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
    signer = crypt.RSASigner.from_string(key.private_bytes(
        serialization.Encoding.PEM, serialization.PrivateFormat.TraditionalOpenSSL, serialization.NoEncryption()), "k")
    public = key.public_key().public_bytes(serialization.Encoding.PEM, serialization.PublicFormat.SubjectPublicKeyInfo)
    monkeypatch.setattr(security.google_id_token, "_fetch_certs", lambda *a: {"k": public})
    monkeypatch.setattr(security.settings, "google_client_id", "ios-audience")
    now = int(time.time())

    def accepted(audience, issuer="https://accounts.google.com"):
        token = google_jwt.encode(signer, {"iss": issuer, "sub": "g1", "aud": audience, "iat": now, "exp": now + 60})
        return security.verify_google_id_token(token.decode()) is not None

    assert accepted("ios-audience") and accepted(security.settings.google_android_audience)
    assert not accepted("other-app") and not accepted("") and not accepted("ios-audience", issuer="https://evil.example")
    monkeypatch.setattr(security.settings, "google_client_id", "")
    assert not accepted("") and not accepted("other-app")


def test_google_login_ignores_email_in_body(calls, monkeypatch):
    _google(monkeypatch, sub="g1", email="me@example.com", email_verified=True)
    assert _login("google", id_token="t", email=VICTIM).status_code == 200
    assert calls[0]["email"] == "me@example.com"


def test_google_login_ignores_unverified_email(calls, monkeypatch):
    _google(monkeypatch, sub="g1", email=VICTIM, email_verified=False)
    assert _login("google", id_token="t").status_code == 200
    assert calls[0]["email"] is None


@pytest.mark.parametrize("claims, expected", [
    ({"email": "me@example.com", "email_verified": "true"}, "me@example.com"),
    ({"email": "me@example.com"}, "me@example.com"),
    ({}, None),
])
def test_apple_login_ignores_email_in_body(calls, monkeypatch, claims, expected):
    _apple(monkeypatch, sub="a1", **claims)
    assert _login("apple", id_token="t", email=VICTIM, full_name="홍길동").status_code == 200
    assert calls[0]["email"] == expected
    assert calls[0]["nickname"] == "홍길동"


@pytest.mark.parametrize("verified, expected", [(True, "me@example.com"), (False, None)])
def test_kakao_login_uses_only_verified_email(calls, monkeypatch, verified, expected):
    _kakao(monkeypatch, {"has_email": True, "email": "me@example.com",
                         "is_email_valid": True, "is_email_verified": verified})
    assert _login("kakao", access_token="t", email=VICTIM).status_code == 200
    assert calls[0]["email"] == expected


@pytest.mark.parametrize("provider", ["google", "apple", "kakao"])
def test_link_requires_a_token(calls, provider):
    assert _link(provider=provider, provider_id="someone-else").status_code == 400
    assert calls == []


def test_link_apple_uses_verified_subject(calls, monkeypatch):
    # 출시된 앱이 보내는 형태: id_token + provider_id + provider_email
    _apple(monkeypatch, sub="a1", email="me@example.com", email_verified=True)
    r = _link(provider="apple", id_token="t", provider_id="someone-else", provider_email=VICTIM)
    assert r.status_code == 200
    assert (calls[0]["provider_id"], calls[0]["provider_email"]) == ("a1", "me@example.com")


def test_link_apple_rejects_invalid_token(calls, monkeypatch):
    monkeypatch.setattr(security.settings, "apple_client_id", "test.app")
    assert _link(provider="apple", id_token="broken", provider_id="x").status_code == 401
    assert calls == []
