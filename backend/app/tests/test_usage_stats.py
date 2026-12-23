"""이용 통계: 새 앱에서 동의한 사용자만 모으고, 끌 수 있다."""
USAGE = "/users/me/usage-stats"


def agree(api):
    """새 앱에서 약관에 동의한다. 이미 쓰던 사용자도 같은 답을 보낸다."""
    r = api.post("/users/me/first-use/reagree", json={"agreements": [
        {"kind": kind, "version": "2026-03-07", "agreed": True} for kind in ("age_14", "terms", "privacy")]})
    assert r.status_code == 200, r.text


def state(api):
    r = api.get(USAGE)
    assert r.status_code == 200, r.text
    return r.json()["consented"], r.json()["enabled"]


def test_waits_until_the_user_agrees_in_the_new_app(user, new_user):
    # 출시된 앱만 쓴 사용자는 동의한 기록이 없다.
    assert state(user) == (False, True)
    agree(user)
    assert state(user) == (True, True)
    assert state(new_user()) == (False, True)


def test_needs_both_documents(user, sql):
    agree(user)
    sql("DELETE FROM terms_agreements WHERE kind = 'privacy'")
    assert state(user) == (False, True)


def test_can_be_turned_off_and_on(user, new_user):
    other = new_user()
    agree(user)
    r = user.put(USAGE, json={"enabled": False})
    assert (r.status_code, r.json()) == (200, {"consented": True, "enabled": False})
    assert state(user) == (True, False)
    assert state(other) == (False, True)
    assert user.put(USAGE, json={"enabled": True}).json()["enabled"] is True
    assert user.put(USAGE, json={}).status_code == 422


def test_needs_a_login(client):
    assert client.get(USAGE).status_code in (401, 403)
    assert client.put(USAGE, json={"enabled": True}).status_code in (401, 403)
