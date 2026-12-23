"""비밀번호 재설정 코드는 다섯 번 틀리면 쓸 수 없다."""
import asyncio
from concurrent.futures import ThreadPoolExecutor

import pytest
from sqlalchemy import text

from app.database import async_session_factory
from app.utils import email

EMAIL = "me@example.com"
VERIFY, UPDATE = "/auth/verify-reset-code", "/auth/update-password"


@pytest.fixture
def code(new_user, fakes):
    """가입한 사용자가 받은 재설정 코드."""
    owner = new_user(EMAIL)
    assert owner.post("/auth/reset-password", json={"email": EMAIL}).status_code == 200
    return fakes.emails[-1]["code"]


@pytest.fixture
def send(new_user):
    """요청마다 다른 IP를 써서 IP별 호출 제한에 걸리지 않게 한다."""
    def run(path, code):
        body = {"email": EMAIL, "code": code}
        if path == UPDATE:
            body["new_password"] = "changed22"
        return new_user().post(path, json=body)

    return run


def wrong(code):
    return "000000" if code != "000000" else "111111"


def stored(sql):
    return sql("SELECT attempts FROM password_reset_codes")


def test_a_mail_that_was_not_sent_is_not_called_sent(new_user, send, monkeypatch):
    sent = []

    def cut_off(to_email, code, language):
        sent.append(code)
        raise OSError("connection lost")

    owner = new_user(EMAIL)
    monkeypatch.setattr(email, "send_reset_code_email", cut_off)
    assert owner.post("/auth/reset-password", json={"email": EMAIL}).status_code == 503
    # 메일 서버가 받은 뒤에 끊겼으면 메일은 온다. 그 코드는 쓸 수 있다.
    assert send(UPDATE, sent[0]).status_code == 200


def test_other_requests_are_answered_while_the_mail_is_sent(new_user, monkeypatch):
    def in_the_event_loop():
        try:
            asyncio.get_running_loop()
        except RuntimeError:
            return False
        return True

    seen = []
    owner = new_user(EMAIL)
    monkeypatch.setattr(email, "send_reset_code_email", lambda *_: seen.append(in_the_event_loop()))
    assert owner.post("/auth/reset-password", json={"email": EMAIL}).status_code == 200
    assert seen == [False]


@pytest.mark.parametrize("guess", [VERIFY, UPDATE])
@pytest.mark.parametrize("final", [VERIFY, UPDATE])
def test_five_wrong_codes_use_up_the_code(send, code, sql, guess, final):
    for _ in range(5):
        assert send(guess, wrong(code)).status_code == 400
    r = send(final, code)
    assert (r.status_code, r.json()["detail"]) == (429, "Too many attempts. Please request a new code.")
    assert stored(sql) == []
    assert send(final, code).status_code == 400


def test_both_paths_share_the_count(send, code):
    for path in (VERIFY, UPDATE, VERIFY, UPDATE, VERIFY):
        assert send(path, wrong(code)).status_code == 400
    assert send(UPDATE, code).status_code == 429


def test_four_wrong_codes_still_leave_one_try(send, code, client):
    for _ in range(4):
        send(VERIFY, wrong(code))
    assert send(VERIFY, code).status_code == 200
    assert send(UPDATE, code).status_code == 200
    assert client.post("/auth/login", json={"email": EMAIL, "password": "changed22"}).status_code == 200
    assert send(UPDATE, code).status_code == 400  # 한 번 쓴 코드는 끝이다


def test_a_new_code_works_after_the_limit(send, code, client, fakes):
    for _ in range(6):
        send(VERIFY, wrong(code))
    client.post("/auth/reset-password", json={"email": EMAIL})
    assert send(UPDATE, fakes.emails[-1]["code"]).status_code == 200


@pytest.mark.parametrize("path", [VERIFY, UPDATE])
def test_expired_code_is_deleted(send, code, sql, path):
    sql("UPDATE password_reset_codes SET expires_at = now() - interval '1 minute'")
    assert send(path, code).status_code == 400
    assert stored(sql) == []


def at_the_same_time(calls, statement):
    """statement로 잠금을 잡아 모든 요청을 DB에서 기다리게 한 뒤 한꺼번에 풀어 준다."""
    async def run():
        loop = asyncio.get_running_loop()
        with ThreadPoolExecutor(len(calls)) as pool:
            async with async_session_factory() as holder, async_session_factory() as watcher:
                await holder.execute(text(statement))
                jobs = [loop.run_in_executor(pool, call) for call in calls]
                for _ in range(200):
                    await asyncio.sleep(0.05)
                    waiting = (await watcher.execute(text(
                        "SELECT count(*) FROM pg_stat_activity WHERE wait_event_type = 'Lock'"))).scalar()
                    await watcher.rollback()
                    if waiting == len(calls):
                        break
                assert waiting == len(calls)
                await holder.rollback()
                return await asyncio.gather(*jobs)

    return asyncio.run(run())


@pytest.mark.parametrize("path", [VERIFY, UPDATE])
def test_wrong_codes_at_the_same_time_are_all_counted(new_user, send, code, path):
    guessers = [new_user() for _ in range(5)]
    body = {"email": EMAIL, "code": wrong(code), "new_password": "changed22"}
    replies = at_the_same_time([lambda g=g: g.post(path, json=body) for g in guessers],
                               "SELECT 1 FROM password_reset_codes FOR UPDATE")
    assert [r.status_code for r in replies] == [400] * 5
    assert send(UPDATE, code).status_code == 429


def test_codes_requested_at_the_same_time_leave_one_row(new_user, sql, client):
    clients = [new_user(EMAIL), new_user(), new_user()]
    at_the_same_time([lambda c=c: c.post("/auth/reset-password", json={"email": EMAIL}) for c in clients],
                     "LOCK TABLE password_reset_codes IN SHARE MODE")
    assert len(stored(sql)) == 1


def test_letter_case_of_the_email_shares_one_code_and_count(new_user, sql, fakes):
    """가입, 코드 요청, 확인에서 대소문자를 다르게 적어도 같은 코드와 횟수를 쓴다."""
    new_user("Bird.Owner@example.com")
    spellings = ["bird.owner@example.com", "BIRD.OWNER@example.com", "Bird.Owner@example.com"]
    for email in spellings:
        assert new_user().post("/auth/reset-password", json={"email": email}).status_code == 200
    assert len(fakes.emails) == 3
    assert len(stored(sql)) == 1

    code = fakes.emails[-1]["code"]
    for i in range(5):
        body = {"email": spellings[i % 3], "code": wrong(code)}
        assert new_user().post(VERIFY, json=body).status_code == 400
    body = {"email": spellings[0], "code": code, "new_password": "changed22"}
    assert new_user().post(UPDATE, json=body).status_code == 429


@pytest.mark.parametrize("header, language", [(None, "ko"), ("zh-Hans-CN", "zh"), ("en-US,en;q=0.9", "en")])
def test_the_code_mail_is_in_the_language_of_the_app(new_user, fakes, header, language):
    owner = new_user(EMAIL)
    headers = {"Accept-Language": header} if header else {}
    assert owner.post("/auth/reset-password", json={"email": EMAIL}, headers=headers).status_code == 200
    assert fakes.emails[-1]["language"] == language
