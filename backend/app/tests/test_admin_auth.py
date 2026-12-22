"""운영자 인증. 실제 관리 API는 각 기능의 테스트에서 확인한다."""
from fastapi import Depends, FastAPI
from fastapi.testclient import TestClient

from app.config import get_settings
from app.dependencies import verify_admin_api_key

_app = FastAPI(dependencies=[Depends(verify_admin_api_key)])
_app.get("/")(lambda: "ok")


def _status(key: str | None) -> int:
    headers = {} if key is None else {"X-Admin-API-Key": key}
    return TestClient(_app).get("/", headers=headers).status_code


def test_only_the_operator_key_opens_admin_apis(monkeypatch):
    monkeypatch.setattr(get_settings(), "admin_api_key", "secret")
    assert [_status(k) for k in ("secret", "wrong", "", None)] == [200, 403, 403, 403]


def test_admin_apis_stay_closed_without_a_configured_key(monkeypatch):
    monkeypatch.setattr(get_settings(), "admin_api_key", "")
    assert [_status(k) for k in ("", None, "anything")] == [503, 503, 503]
