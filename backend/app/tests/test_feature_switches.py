import pytest
from fastapi import Depends, FastAPI
from fastapi.testclient import TestClient

from app.services.feature_switch_service import Feature, require_feature


def _set(operator, feature, state):
    assert operator.put(f"/admin/feature-switches/{feature}", json={"state": state}).status_code == 204


def _enabled(api):
    r = api.get("/feature-switches")
    assert r.status_code == 200, r.text
    return r.json()["enabled"]


def test_every_switch_is_off_by_default(user, operator):
    assert _enabled(user) == []
    switches = operator.get("/admin/feature-switches").json()
    assert {s["key"]: s["state"] for s in switches} == {
        "shelter": "off", "judgment_card": "off", "assertive_medical_text": "off",
        "body_shape_names": "off", "answer_second_check": "off",
    }


def test_operator_turns_one_feature_on_and_off(user, operator):
    _set(operator, "shelter", "on")
    assert _enabled(user) == ["shelter"]

    _set(operator, "shelter", "off")
    assert _enabled(user) == []


def test_testers_only_state_reaches_only_testers(new_user, operator):
    tester, other = new_user("tester@example.com"), new_user()
    _set(operator, "judgment_card", "testers")
    assert _enabled(tester) == _enabled(other) == []

    for _ in range(2):  # 두 번 넣어도 한 명이다
        assert operator.post("/admin/feature-testers", json={"email": "tester@example.com"}).status_code == 204
    assert (_enabled(tester), _enabled(other)) == (["judgment_card"], [])

    [row] = operator.get("/admin/feature-testers").json()
    assert row["email"] == "tester@example.com"
    assert operator.delete(f"/admin/feature-testers/{row['user_id']}").status_code == 204
    assert _enabled(tester) == []


def test_tester_can_still_delete_their_account(new_user, operator):
    tester = new_user("tester@example.com")
    operator.post("/admin/feature-testers", json={"email": "tester@example.com"})

    assert tester.delete("/users/me").status_code in (200, 204)
    assert operator.get("/admin/feature-testers").json() == []


@pytest.mark.parametrize("method, path, body", [
    ("GET", "/admin/feature-switches", None),
    ("PUT", "/admin/feature-switches/shelter", {"state": "on"}),
    ("GET", "/admin/feature-testers", None),
    ("POST", "/admin/feature-testers", {"email": "user1@example.com"}),
    ("DELETE", "/admin/feature-testers/00000000-0000-0000-0000-000000000000", None),
])
def test_only_operators_manage_switches(user, operator, method, path, body):
    assert user.request(method, path, json=body).status_code == 403


def test_wrong_input_is_refused(client, operator):
    assert operator.put("/admin/feature-switches/unknown", json={"state": "on"}).status_code == 422
    assert operator.put("/admin/feature-switches/shelter", json={"state": "maybe"}).status_code == 422
    assert operator.post("/admin/feature-testers", json={"email": "nobody@example.com"}).status_code == 404
    assert client.get("/feature-switches").status_code in (401, 403)


def test_api_of_a_hidden_feature_does_not_exist(user, operator):
    hidden = FastAPI()
    hidden.get("/hidden", dependencies=[Depends(require_feature(Feature.SHELTER))])(lambda: "ok")
    api = TestClient(hidden, headers={"Authorization": user.headers["Authorization"]})

    assert api.get("/hidden").status_code == 404
    _set(operator, "shelter", "on")
    assert api.get("/hidden").status_code == 200


def test_operator_page_opens(client):
    root = client.base_url.join("/admin/ui/")
    assert client.get(str(root) + "feature-switches.html").status_code == 200
    assert client.get(str(root) + "admin.js").status_code == 200
