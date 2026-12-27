"""AI가 만든 글의 신고: 내 글만, 운영자에게 닿고, 지우면 함께 없어진다."""
from datetime import datetime, timedelta, timezone

import pytest

from app.services import answer_report_service
from app.tests.test_consultations import ask, check_photo, reply

REPORTS = "/admin/answer-reports"


@pytest.fixture
def answered(user, pet, fakes):
    fakes.ai_reply = reply()
    return ask(user, pet, text="재채기를 해요")


def test_a_reported_answer_reaches_the_operator_with_its_question(operator, user, answered):
    body = {"answer_id": answered["answer"]["id"], "kind": "harmful", "detail": "  따라 하면 위험해요 "}
    assert user.post("/answer-reports", json=body).status_code == 204

    [report] = operator.get(REPORTS).json()
    assert set(report) == {"id", "kind", "detail", "reported_at", "source", "question", "text"}  # 보낸 사람은 없다
    assert (report["kind"], report["detail"], report["source"]) == ("harmful", "따라 하면 위험해요", "answer")
    assert report["question"] == "재채기를 해요"
    assert "따뜻하고 조용하게 쉬게 해 주세요." in report["text"]

    assert operator.post(f"{REPORTS}/{report['id']}/resolve").status_code == 204
    assert operator.get(REPORTS).json() == []


def test_a_photo_check_can_be_reported(operator, user, pet):
    check = check_photo(user, pet, "feces_yellow")
    assert user.post("/answer-reports", json={"photo_check_id": check["id"], "kind": "wrong"}).status_code == 204
    [report] = operator.get(REPORTS).json()
    assert (report["source"], report["question"], report["detail"]) == ("photo", None, None)
    assert "feces_yellow" in report["text"]


def test_reporting_again_changes_the_open_report(operator, user, answered):
    answer = {"answer_id": answered["answer"]["id"]}
    user.post("/answer-reports", json={**answer, "kind": "wrong"})
    user.post("/answer-reports", json={**answer, "kind": "other", "detail": "이상해요"})
    [report] = operator.get(REPORTS).json()
    assert (report["kind"], report["detail"]) == ("other", "이상해요")
    operator.post(f"{REPORTS}/{report['id']}/resolve")
    assert user.post("/answer-reports", json={**answer, "kind": "wrong"}).status_code == 204
    assert [r["kind"] for r in operator.get(REPORTS).json()] == ["wrong"]


def test_only_my_own_ai_answers_can_be_reported(operator, user, new_user, pet, answered):
    stranger = new_user()
    check = check_photo(user, pet, "feces_yellow")
    for target in ({"answer_id": answered["answer"]["id"]}, {"photo_check_id": check["id"]}):
        assert stranger.post("/answer-reports", json={**target, "kind": "wrong"}).status_code == 404
    # 내가 쓴 질문은 AI의 글이 아니다
    assert user.post("/answer-reports", json={"answer_id": answered["question"]["id"], "kind": "wrong"}).status_code == 404
    assert operator.get(REPORTS).json() == []


def test_bad_reports_are_rejected(user, client, answered):
    answer = {"answer_id": answered["answer"]["id"]}
    for body in ({"kind": "wrong"}, {**answer, "photo_check_id": answered["answer"]["id"], "kind": "wrong"},
                 {**answer, "kind": "unknown"}, {**answer, "kind": "other"}, {**answer, "kind": "other", "detail": " "},
                 {**answer, "kind": "wrong", "detail": "가" * 501}):
        assert user.post("/answer-reports", json=body).status_code == 422, body
    assert client.post("/answer-reports", json={**answer, "kind": "wrong"}).status_code in (401, 403)


def test_the_operator_key_is_required(operator, user):
    assert user.get(REPORTS).status_code == 403


def test_new_reports_are_limited_per_day(user, pet, monkeypatch):
    monkeypatch.setattr(answer_report_service, "REPORTS_PER_DAY", 1)
    first, second = ({"photo_check_id": check_photo(user, pet, "feces_yellow", ago=ago)["id"], "kind": "wrong"} for ago in (0, 1))
    assert user.post("/answer-reports", json=first).status_code == 204
    assert user.post("/answer-reports", json=second).status_code == 429
    assert user.post("/answer-reports", json={**first, "detail": "고쳐요"}).status_code == 204  # 앞의 신고는 고칠 수 있다
    monkeypatch.setattr(answer_report_service, "_now", lambda: datetime.now(timezone.utc) + timedelta(days=1, minutes=1))
    assert user.post("/answer-reports", json=second).status_code == 204


@pytest.mark.parametrize("erase", ["conversation", "bird", "account"])
def test_erasing_what_was_reported_erases_the_report(operator, user, pet, answered, erase):
    if erase == "bird":
        body = {"photo_check_id": check_photo(user, pet, "feces_yellow")["id"], "kind": "wrong"}
    else:
        body = {"answer_id": answered["answer"]["id"], "kind": "wrong"}
    assert user.post("/answer-reports", json=body).status_code == 204
    assert len(operator.get(REPORTS).json()) == 1
    path = {"conversation": f"/chat/sessions/{answered['conversation']['id']}", "bird": f"/pets/{pet['id']}",
            "account": "/users/me"}[erase]
    assert user.delete(path).status_code in (200, 204)
    assert operator.get(REPORTS).json() == []
