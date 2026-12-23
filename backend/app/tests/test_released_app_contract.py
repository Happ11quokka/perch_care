"""출시된 앱(2.1.1)이 보내는 요청이 앞으로도 같은 형태의 응답을 받는지 확인한다.

요청 본문은 앱의 lib/src/services/ 가 보내는 그대로다. 서버가 아직 쓰지 않는 항목도 넣었다.
응답은 앱이 읽는 항목의 이름·타입·뜻만 본다. 항목이 늘어나는 것은 괜찮다.
여기 테스트가 깨지면 테스트가 아니라 서버를 고친다. 출시된 앱은 고칠 수 없다.
"""
import json
from datetime import datetime
from uuid import UUID

import pytest

from app.tests.test_photo_checks import photo

TODAY = "2026-03-10"
WEEK_AGO = "2026-03-03"


def is_id(value):
    return isinstance(value, str) and bool(UUID(value))


def is_time(value):
    return isinstance(value, str) and datetime.fromisoformat(value.replace("Z", "+00:00")).tzinfo is not None


def is_text(value):
    return isinstance(value, str) and value != ""


def check(body: dict, expected: dict):
    """expected의 항목이 모두 있고 값이 맞는지 본다. 값 대신 is_id 같은 함수를 넣을 수 있다."""
    for key, want in expected.items():
        assert key in body, f"응답에 {key}가 없다: {body}"
        got = body[key]
        if callable(want):
            assert want(got), f"{key}: {got!r}"
        else:
            # 앱은 `as int`처럼 타입까지 맞아야 읽는다. 3과 3.0도 다르게 본다.
            assert got == want and type(got) is type(want), f"{key}: {got!r} != {want!r}"


def ok(response, status=200):
    assert response.status_code == status, f"{response.status_code} {response.text}"
    return response.json() if response.content else None


# ── 로그인 ───────────────────────────────────────────────────────────

TOKENS = {"access_token": is_text, "refresh_token": is_text}


def signup(client, email="me@example.com"):
    return ok(client.post("/auth/signup", json={
        "email": email, "password": "password1", "nickname": "보호자", "marketing_agreed": False}))


def bearer(tokens):
    return {"Authorization": f"Bearer {tokens['access_token']}"}


def test_email_signup_login_and_refresh(client, new_pet):
    tokens = signup(client)
    check(tokens, {**TOKENS, "has_pets": False})

    login = {"email": "me@example.com", "password": "password1"}
    check(ok(client.post("/auth/login", json=login)), {**TOKENS, "has_pets": False})

    client.headers.update(bearer(tokens))
    new_pet(client)
    check(ok(client.post("/auth/login", json=login)), {"has_pets": True})

    refreshed = ok(client.post("/auth/refresh", json={"refresh_token": tokens["refresh_token"]}))
    check(refreshed, TOKENS)
    check(ok(client.get("/users/me/profile", headers=bearer(refreshed))),
          {"email": "me@example.com", "nickname": "보호자", "avatar_url": None})


def test_login_errors(client):
    signup(client)
    assert client.post("/auth/signup", json={"email": "me@example.com", "password": "password1"}).status_code == 409
    assert client.post("/auth/login", json={"email": "me@example.com", "password": "wrong"}).status_code == 401
    assert client.post("/auth/refresh", json={"refresh_token": "broken"}).status_code == 401
    # 앱은 401을 받으면 토큰을 갱신하고 다시 보낸다.
    assert client.get("/pets/", headers={"Authorization": "Bearer expired"}).status_code == 401


@pytest.mark.parametrize("provider, body", [
    ("google", {"id_token": "good"}),
    ("apple", {"id_token": "good", "user_identifier": "s1", "full_name": "홍길동", "email": "social@example.com"}),
])
def test_social_login_creates_an_account_then_reuses_it(client, fakes, provider, body):
    fakes.social["good"] = {"sub": "s1", "email": "social@example.com", "email_verified": True}

    accounts = []
    for _ in range(2):
        tokens = ok(client.post(f"/auth/oauth/{provider}", json=body))
        check(tokens, {**TOKENS, "status": "authenticated", "has_pets": False})
        accounts.append(ok(client.get("/users/me/profile", headers=bearer(tokens)))["id"])

    assert accounts[0] == accounts[1]
    assert client.post(f"/auth/oauth/{provider}", json={**body, "id_token": "bad"}).status_code == 401


def test_link_and_unlink_social_account(user, fakes):
    fakes.social["good"] = {"sub": "s1", "email": "social@example.com", "email_verified": True}
    ok(user.post("/users/me/social-accounts", json={
        "provider": "apple", "id_token": "good", "provider_id": "s1", "provider_email": "social@example.com"}))

    [linked] = ok(user.get("/users/me/social-accounts"))
    check(linked, {"provider": "apple", "provider_email": "social@example.com", "created_at": is_time})

    ok(user.delete("/users/me/social-accounts/apple"), 204)
    assert ok(user.get("/users/me/social-accounts")) == []


def test_password_reset(client, fakes):
    signup(client)
    ok(client.post("/auth/reset-password", json={"email": "me@example.com"}))
    [mail] = fakes.emails
    assert mail["to"] == "me@example.com"

    code = {"email": "me@example.com", "code": mail["code"]}
    ok(client.post("/auth/verify-reset-code", json=code))
    ok(client.post("/auth/update-password", json={**code, "new_password": "changed22"}))
    ok(client.post("/auth/login", json={"email": "me@example.com", "password": "changed22"}))


def test_profile_update_and_account_deletion(user):
    check(ok(user.put("/users/me/profile", json={"nickname": "새 이름"})), {"nickname": "새 이름"})
    ok(user.delete("/users/me"), 204)
    assert user.get("/users/me/profile").status_code == 401


# ── 새 ──────────────────────────────────────────────────────────────

def test_pet_lifecycle(user):
    assert ok(user.get("/pets/")) == []
    assert ok(user.get("/pets/active")) is None

    sent = {"name": "코코", "species": "앵무새", "breed": "왕관앵무", "birth_date": "2024-05-01",
            "gender": "male", "growth_stage": "adult", "profile_image_url": "/uploads/a.jpg"}
    first = ok(user.post("/pets/", json={**sent, "weight": 92.5, "adoption_date": "2024-06-01"}), 201)
    check(first, {**sent, "id": is_id, "user_id": is_id, "breed_id": None, "is_active": True,
                  "created_at": is_time, "updated_at": is_time})

    # 새로 등록한 새가 활성 새가 된다.
    second = ok(user.post("/pets/", json={"name": "두리", "species": "앵무새"}), 201)
    assert ok(user.get("/pets/active"))["id"] == second["id"]
    ok(user.put(f"/pets/{first['id']}/activate"))
    assert ok(user.get("/pets/active"))["id"] == first["id"]
    assert {p["name"]: p["is_active"] for p in ok(user.get("/pets/"))} == {"코코": True, "두리": False}

    # 보낸 항목만 바뀐다. 품종은 null을 보내 지운다.
    updated = ok(user.put(f"/pets/{first['id']}", json={"name": "코코2", "breed": None, "breed_id": None}))
    check(updated, {**sent, "name": "코코2", "breed": None})
    check(ok(user.get(f"/pets/{first['id']}")), {"name": "코코2", "gender": "male"})

    ok(user.delete(f"/pets/{first['id']}"), 204)
    assert user.get(f"/pets/{first['id']}").status_code == 404


# ── 체중 ─────────────────────────────────────────────────────────────

def test_weight_records(user, pet):
    url = f"/pets/{pet['id']}/weights"
    assert ok(user.get(f"{url}/")) == []
    assert ok(user.get(f"{url}/by-date/{TODAY}")) is None

    ok(user.post(f"{url}/", json={"recorded_date": WEEK_AGO, "weight": 90}), 201)
    sent = {"recorded_date": TODAY, "weight": 92.5, "memo": "아침"}
    saved = ok(user.post(f"{url}/", json={**sent, "recorded_hour": 9, "recorded_minute": 30}), 201)
    check(saved, {**sent, "id": is_id, "pet_id": pet["id"], "created_at": is_time, "updated_at": is_time})

    # 같은 날 다시 저장하면 그날 기록이 바뀐다. 하루에 한 줄이다.
    ok(user.post(f"{url}/", json={"recorded_date": TODAY, "weight": 93.0}), 201)
    check(ok(user.get(f"{url}/by-date/{TODAY}")), {"weight": 93.0, "memo": None})
    assert [(r["recorded_date"], r["weight"]) for r in ok(user.get(f"{url}/"))] == [(TODAY, 93.0), (WEEK_AGO, 90.0)]

    in_range = ok(user.get(f"{url}/range", params={"start": WEEK_AGO, "end": TODAY}))
    assert [r["recorded_date"] for r in in_range] == [WEEK_AGO, TODAY]
    assert ok(user.get(f"{url}/monthly-averages", params={"year": "2026"})) == [{"month": 3, "avg_weight": 91.5}]
    week = ok(user.get(f"{url}/weekly-data", params={"year": "2026", "month": "3", "week": "11"}))  # ISO 주차
    assert week == [{"recorded_date": TODAY, "weight": 93.0}]

    ok(user.delete(f"{url}/by-date/{TODAY}"), 204)
    assert user.delete(f"{url}/by-date/{TODAY}").status_code == 404


# ── 사료 ─────────────────────────────────────────────────────────────

def test_food_records(user, pet):
    url = f"/pets/{pet['id']}/food-records"
    assert ok(user.get(f"{url}/")) == []
    assert ok(user.get(f"{url}/by-date/{TODAY}")) is None

    entries = json.dumps([{"foodName": "펠렛", "grams": 12.5}], ensure_ascii=False)
    sent = {"recorded_date": TODAY, "total_grams": 12.5, "target_grams": 15.0, "count": 2, "entries_json": entries}
    saved = ok(user.post(f"{url}/", json=sent), 201)
    check(saved, {**sent, "id": is_id, "pet_id": pet["id"], "created_at": is_time, "updated_at": is_time})

    # 앱은 하루치 합계를 보내므로 더하지 않고 바꾼다.
    ok(user.post(f"{url}/", json={**sent, "total_grams": 14.0, "count": 3}), 201)
    check(ok(user.get(f"{url}/by-date/{TODAY}")), {"total_grams": 14.0, "count": 3, "entries_json": entries})
    assert len(ok(user.get(f"{url}/"))) == 1
    assert len(ok(user.get(f"{url}/range?start={WEEK_AGO}&end={TODAY}"))) == 1

    ok(user.delete(f"{url}/by-date/{TODAY}"), 204)
    assert user.delete(f"{url}/by-date/{TODAY}").status_code == 404


# ── 건강 점수 ─────────────────────────────────────────────────────────

def test_health_score(user, new_pet):
    pet = new_pet(user, growth_stage="adult")
    url = f"/pets/{pet['id']}"
    empty = {"bhi_score": 0.0, "weight_score": 0.0, "food_score": 0.0, "water_score": 0.0, "wci_level": 0,
             "target_date": TODAY, "has_weight_data": False, "has_food_data": False, "has_water_data": False}
    check(ok(user.get(f"{url}/bhi/?target_date={TODAY}")), empty)
    check(ok(user.get(f"{url}/bhi/")), {"wci_level": 0, "target_date": is_text})  # 앱은 날짜 없이도 부른다

    # 7일 전보다 5% 줄면 체중 점수는 60점의 절반, 목표를 채운 사료는 25점 만점이다.
    ok(user.post(f"{url}/weights/", json={"recorded_date": WEEK_AGO, "weight": 100}), 201)
    ok(user.post(f"{url}/weights/", json={"recorded_date": TODAY, "weight": 95}), 201)
    ok(user.post(f"{url}/food-records/", json={
        "recorded_date": TODAY, "total_grams": 15, "target_grams": 15, "count": 1}), 201)
    check(ok(user.get(f"{url}/bhi/?target_date={TODAY}")), {
        "bhi_score": 55.0, "weight_score": 30.0, "food_score": 25.0, "water_score": 0.0, "wci_level": 3,
        "growth_stage": "adult", "target_date": TODAY,
        "has_weight_data": True, "has_food_data": True, "has_water_data": False,
        "debug_food_total": 15.0, "debug_food_target": 15.0, "debug_water_total": None, "debug_water_target": None})

    # 그날 기록이 없으면 마지막으로 기록한 날의 점수와 날짜를 준다.
    check(ok(user.get(f"{url}/bhi/?target_date=2026-03-12")), {"bhi_score": 55.0, "target_date": TODAY})


# ── 사진 진단 ─────────────────────────────────────────────────────────

def analyze(user, pet, **fields):
    return user.post(f"/pets/{pet['id']}/health-checks/analyze", data=fields,
                     files={"image": ("photo.jpg", photo(), "image/jpeg")})


@pytest.mark.parametrize("fields, sign, status, finding", [
    ({"mode": "part_specific", "part": "eye", "language": "ko"}, "eye_wet", "warning", {"observation": "눈 주위가 젖어 있어요"}),
    ({"mode": "full_body", "notes": "산책을 다녀왔어요"}, "body_bare", "caution", {"observation": is_text}),
    ({"mode": "droppings", "language": "ko"}, "feces_loose", "warning",
     {"component": "feces", "status": "warning", "color": is_text, "texture": "변의 모양이 잡혀 있지 않아요"}),
    ({"mode": "droppings", "language": "ko"}, "feces_red", "warning",
     {"component": "feces", "status": "warning", "color": is_text, "texture": is_text}),
])
def test_photo_analysis(user, pet, fakes, fields, sign, status, finding):
    """앱이 읽는 모양은 그대로다. 글은 정해 둔 문장만 나가고 점수는 비운다."""
    fakes.ai_reply = json.dumps({"visible": True, "signs": [sign], "needs_vet_now": False})
    saved = ok(analyze(user, pet, **fields), 201)
    check(saved, {"id": is_id, "pet_id": pet["id"], "check_type": fields["mode"], "status": status,
                  "image_url": is_text, "confidence_score": None, "checked_at": is_time, "created_at": is_time})
    ask_vet = status == "warning"
    check(saved["result"], {"mode": fields["mode"], "overall_status": status, "confidence_score": None,
                            "vet_visit_needed": ask_vet,
                            "vet_reason": is_text if sign == "feces_red" else None})
    check(saved["result"]["findings"][0], {**finding, "severity": status})
    assert all(map(is_text, saved["result"]["recommendations"]))
    # 같은 사진을 다시 보내도 지금처럼 매번 센다.
    ok(analyze(user, pet, **fields), 201)
    assert len(ok(user.get(f"/pets/{pet['id']}/health-checks/"))) == 2
    check(ok(user.get("/ai/quota"))["vision"], {"monthly_limit": 10, "monthly_used": 2, "remaining": 8})


def test_photo_analysis_errors(user, pet, fakes, sql):
    assert analyze(user, pet, mode="part_specific").status_code == 422
    fakes.ai_reply = RuntimeError("down")
    assert analyze(user, pet, mode="full_body").status_code == 500
    sql("""INSERT INTO ai_vision_logs (id, user_id, mode, image_size_bytes, response_time_ms, model, created_at)
           SELECT gen_random_uuid(), users.id, 'full_body', 1, 1, 'test', now() FROM users, generate_series(1, 10)""")
    r = analyze(user, pet, mode="full_body")
    assert r.status_code == 403
    assert is_text(r.json()["detail"])


# ── 알림 ─────────────────────────────────────────────────────────────

@pytest.mark.parametrize("kind", ["reminder", "healthWarning", "system"])
def test_create_notification(user, pet, kind):
    sent = {"pet_id": pet["id"], "type": kind, "title": "제목", "message": "내용"}
    check(ok(user.post("/notifications/", json=sent), 201),
          {**sent, "id": is_id, "user_id": is_id, "is_read": False, "created_at": is_time})


def test_read_and_delete_notifications(user, pet):
    def create(title, **fields):
        return ok(user.post("/notifications/", json={"type": "system", "title": title, "message": "", **fields}), 201)

    def titles(**params):
        return [n["title"] for n in ok(user.get("/notifications/", params=params))]

    first = create("하나")
    create("둘", pet_id=pet["id"])
    create("셋")
    assert titles() == ["셋", "둘", "하나"]
    assert titles(limit="1") == ["셋"]
    assert ok(user.get("/notifications/unread-count")) == {"count": 3}

    ok(user.put(f"/notifications/{first['id']}/read"))
    assert titles(unread_only="true") == ["셋", "둘"]
    ok(user.put("/notifications/read-all"), 204)
    assert ok(user.get("/notifications/unread-count")) == {"count": 0}

    ok(user.delete(f"/notifications/{first['id']}"), 204)
    ok(user.delete(f"/notifications/by-pet/{pet['id']}"), 204)
    assert titles() == ["셋"]
    ok(user.delete("/notifications/"), 204)
    assert titles() == []


def test_device_token(user, sql):
    device = {"token": "device-1", "platform": "ios", "language": "ko"}
    ok(user.post("/users/me/device-token", json=device))
    ok(user.post("/users/me/device-token", json={**device, "language": "en"}))
    assert sql("SELECT token, platform, language FROM device_tokens") == [{**device, "language": "en"}]

    # 로그아웃할 때 본문이 있는 DELETE를 보낸다.
    ok(user.request("DELETE", "/users/me/device-token", json={"token": "device-1"}), 204)
    assert sql("SELECT token FROM device_tokens") == []


# ── 대화 ─────────────────────────────────────────────────────────────

def test_chat_history(user, pet):
    check(ok(user.post("/chat/sessions", json={"first_message": "안녕"}), 201), {"pet_id": None})
    question = "깃털을 뽑아요. " * 10
    session = ok(user.post("/chat/sessions", json={"first_message": question, "pet_id": pet["id"]}), 201)
    check(session, {"id": is_id, "pet_id": pet["id"], "title": question[:50], "message_count": 1,
                    "started_at": is_time, "last_message_at": is_time})

    # 첫 질문은 대화를 만들 때 저장되고, 답변부터 따로 보낸다.
    url = f"/chat/sessions/{session['id']}"
    ok(user.post(f"{url}/messages", json={"role": "assistant", "content": "언제부터요?"}), 201)
    messages = ok(user.get(f"{url}/messages"))
    assert [(m["role"], m["content"]) for m in messages] == [("user", question), ("assistant", "언제부터요?")]
    check(messages[0], {"id": is_id, "session_id": session["id"], "created_at": is_time})

    ok(user.delete(url), 204)
    assert user.get(f"{url}/messages").status_code == 404


def test_chat_session_list(user, pet):
    ok(user.post("/chat/sessions", json={"first_message": "안녕", "pet_id": pet["id"]}), 201)
    [listed] = ok(user.get("/chat/sessions"))
    # 앱은 started_at이 없어 이 목록을 읽지 못하고 휴대폰의 대화를 보여 준다. 더하면 앱이 서버의 최근 대화
    # 하나로 휴대폰의 대화를 덮어써서, 휴대폰에만 있던 것이 사라진다.
    assert "started_at" not in listed
    check(listed, {"id": is_id, "pet_id": pet["id"], "title": "안녕", "message_count": 1, "last_message_at": is_time})


ANSWER = "<!-- META: category=disease severity=caution vet=true -->\n따뜻하게 해 주세요."


def question(pet):
    return {"query": "콧물이 나요", "history": [{"role": "user", "content": "안녕"}, {"role": "assistant", "content": "네"}],
            "pet_id": pet["id"], "temperature": 0.2, "max_tokens": 2048, "pet_profile_context": "이름: 코코"}


def test_ask(user, pet, fakes):
    fakes.ai_reply = ANSWER
    check(ok(user.post("/ai/encyclopedia", json=question(pet))), {"answer": "따뜻하게 해 주세요."})
    sent = [m["content"] for m in fakes.ai_requests[0]["messages"]]
    assert sent[1:] == ["안녕", "네", "콧물이 나요"]
    assert "코코" in sent[0]


def test_ask_stream(user, pet, fakes):
    fakes.ai_reply = ANSWER
    r = user.post("/ai/encyclopedia/stream", json=question(pet))
    assert r.status_code == 200 and r.headers["content-type"].startswith("text/event-stream")

    # 앱은 `data: ` 줄만 읽어 token을 이어 붙이고 done에서 멈춘다.
    events = [json.loads(line.removeprefix("data: ")) for line in r.text.splitlines() if line]
    assert "".join(e["token"] for e in events[:-1]) == "따뜻하게 해 주세요."
    assert events[-1]["done"] is True


def test_ask_stream_reports_ai_failure(user, pet, fakes):
    fakes.ai_reply = RuntimeError("down")
    r = user.post("/ai/encyclopedia/stream", json=question(pet))
    assert r.status_code == 200
    [event] = [json.loads(line.removeprefix("data: ")) for line in r.text.splitlines() if line]
    assert is_text(event["error"])


@pytest.mark.parametrize("path", ["/ai/encyclopedia", "/ai/encyclopedia/stream"])
def test_monthly_limit_returns_429(user, pet, sql, path):
    sql("""INSERT INTO ai_encyclopedia_logs (id, user_id, query_length, response_length, response_time_ms, model, created_at)
           SELECT gen_random_uuid(), users.id, 1, 1, 1, 'test', now() FROM users, generate_series(1, 30)""")
    assert user.post(path, json=question(pet)).status_code == 429


def test_water_is_saved_once_a_day_and_read_by_date(user, pet):
    """새 앱도 휴대폰에 남아 있던 음수를 이 경로로 보낸다."""
    url = f"/pets/{pet['id']}/water-records"
    record = {"recorded_date": TODAY, "total_ml": 12.5, "target_ml": 20.0, "count": 2}
    first = ok(user.post(f"{url}/", json=record), 201)
    check(first, {**record, "pet_id": pet["id"], "id": is_id, "created_at": is_time, "updated_at": is_time})

    # 같은 날 다시 저장하면 그 줄이 바뀐다. count를 빼면 1이다.
    again = ok(user.post(f"{url}/", json={"recorded_date": TODAY, "total_ml": 15.0, "target_ml": 20.0}), 201)
    check(again, {"id": first["id"], "total_ml": 15.0, "count": 1})
    for path in (f"by-date/{TODAY}", f"range?start={TODAY}&end={TODAY}", ""):
        found = ok(user.get(f"{url}/{path}"))
        check(found if isinstance(found, dict) else found[0], {"id": first["id"], "total_ml": 15.0, "target_ml": 20.0})
    assert ok(user.get(f"{url}/by-date/2020-01-01")) is None
