"""회원 탈퇴: 표와 파일에 그 사람의 것이 남지 않고, 다른 사람의 것은 그대로다."""
import asyncio
import json
import os
from datetime import date
from pathlib import Path
from uuid import UUID, uuid4

import pytest

from app.config import get_settings
from app.database import async_session_factory
from app.services import image_cleanup_service, notify_service
from app.tests.test_photo_checks import photo
from app.tests.test_shelters import Device, claim, new_device, switch  # noqa: F401

DAY = str(date.today())
UPLOADS = Path(get_settings().upload_dir)


def ok(response, *statuses):
    assert response.status_code in (statuses or (200, 201, 204)), response.text
    return response.json() if response.content else None


def files_of(user_id: str) -> list[Path]:
    return [p for p in UPLOADS.rglob("*") if p.is_file() and user_id in str(p)]


def rows_about(sql, *words: str) -> dict[str, int]:
    """표마다 이 값이 하나라도 들어 있는 줄의 수. 어느 칸인지, 글이나 JSON 안인지는 가리지 않는다."""
    tables = [r["t"] for r in sql("SELECT tablename AS t FROM pg_tables WHERE schemaname = 'public'")]
    counts = {
        t: sql(f'SELECT count(*) AS n FROM "{t}" AS r WHERE to_jsonb(r)::text ILIKE ANY(:words)',
               words=[f"%{w}%" for w in words])[0]["n"]
        for t in tables
    }
    return {t: n for t, n in counts.items() if n}


class Account:
    """앱을 두루 쓴 사용자."""

    def __init__(self, api, email):
        self.api, self.email = api, email
        self.id = ok(api.get("/users/me/profile"))["id"]
        self.pet = self.device = self.report = None

    def use_everything(self, fakes, client, sql, new_device):  # noqa: F811
        api = self.api
        # 연속 기록에 센 날은 지운 새의 것도 남는다.
        gone = f"/pets/{ok(api.post('/pets/', json={'name': '두부', 'species': '앵무새'}))['id']}"
        ok(api.post(f"{gone}/weight-measurements/", json={
            "id": str(uuid4()), "recorded_date": DAY, "weight": 40.0,
            "entered_at": f"{DAY}T08:00:00+09:00", "utc_offset_minutes": 540}))
        ok(api.delete(gone))
        self.pet = ok(api.post("/pets/", json={"name": "코코", "species": "앵무새", "growth_stage": "adult"}))["id"]
        pet = f"/pets/{self.pet}"
        ok(api.post(f"{pet}/weight-measurements/", json={
            "id": str(uuid4()), "recorded_date": DAY, "measured_time": "08:00", "weight": 40.0,
            "entered_at": f"{DAY}T08:00:00+09:00", "utc_offset_minutes": 540}))
        food = str(uuid4())
        ok(api.post("/registered-foods/", json={"id": food, "name": "펠릿", "kind": "pellet", "nutrients": {}}))
        ok(api.post(f"{pet}/meals/", json={"id": str(uuid4()), "recorded_date": DAY, "food_name": "펠릿",
                                           "food_id": food, "grams": 5}))
        ok(api.post(f"{pet}/water-records/", json={"recorded_date": DAY, "total_ml": 5, "target_ml": 10, "count": 1}))
        ok(api.post(f"{pet}/daily-records/", json={"recorded_date": DAY, "notes": "잘 놀았다", "mood": "good"}))
        ok(api.put(f"{pet}/health-state/care", json={"state": "laying", "since": DAY}))
        ok(api.post(f"{pet}/health-state/vet-visit", json={"date": DAY}))
        ok(api.post(f"{pet}/schedules/", json={"title": "병원", "start_time": f"{DAY}T01:00:00Z",
                                               "end_time": f"{DAY}T02:00:00Z", "color": "#FF9A42"}))
        fakes.ai_reply = json.dumps({"visible": True, "signs": [], "needs_vet_now": False})
        ok(api.post(f"{pet}/health-checks/analyze", data={"mode": "full_body"},
                    files={"image": ("photo.jpg", photo(), "image/jpeg")}))
        fakes.ai_reply = "따뜻하게 해 주세요."
        ok(api.post("/ai/encyclopedia", json={"query": "추워요", "pet_id": self.pet}))
        ok(api.post("/chat/sessions", json={"first_message": "안녕", "pet_id": self.pet}))
        ok(api.post("/consultations/questions", json={
            "id": str(uuid4()), "conversation_id": str(uuid4()), "text": "안녕", "bird_ids": [self.pet]}))
        ok(api.post("/users/me/first-use/terms", json={"agreements": [
            {"kind": kind, "version": "2026-03-07", "agreed": True} for kind in ("age_14", "terms", "privacy", "marketing")]}))
        ok(api.post("/users/me/device-token", json={"token": f"fcm-{self.id}", "platform": "ios", "language": "ko"}))
        fakes.social[self.id] = {"sub": f"google-{self.id}", "email": self.email, "email_verified": True}
        ok(api.post("/users/me/social-accounts", json={"provider": "google", "id_token": self.id}))
        ok(client.post("/auth/reset-password", json={"email": self.email}))
        sql("INSERT INTO signup_codes (email, code, expires_at, attempts, created_at)"
            " VALUES (upper(:email), '123456', now(), 0, now())", email=self.email)

        self.device = new_device(api)
        assert claim(api, self.device).status_code == 200
        [shelter] = ok(api.get("/shelters/"))
        ok(api.put(f"/shelters/{shelter['id']}/birds", json={"pet_ids": [self.pet]}))
        assert self.device.send(self.device.reading(41.0)).json()["results"] == ["saved"]
        self.report = ok(api.post(f"/reports/share/vet-summary/{self.pet}"))["share_url"].split("/api/v1")[1]

    def notify(self, to: "Account"):
        """이 사용자가 한 일을 [to]에게 알린다. 앱 안 알림과 보낼 푸시가 함께 생긴다."""
        async def run():
            async with async_session_factory() as db:
                await notify_service.notify(db, [UUID(to.id)], notify_service.NotificationKind.FRIEND_NEWS,
                    {language: {"title": "소식", "body": "응원이 왔어요"} for language in ("ko", "en", "zh")},
                    type="cheer", actor_id=UUID(self.id))
                await db.commit()

        asyncio.run(run())


@pytest.fixture
def two(new_user, client, fakes, sql, new_device):  # noqa: F811
    """떠날 사람과 남을 사람. 둘 다 같은 것을 모두 썼고, 서로 알림을 보냈고, 친구다."""
    accounts = [Account(new_user(email), email) for email in ("leaving@example.com", "staying@example.com")]
    for account in accounts:
        account.use_everything(fakes, client, sql, new_device)
    leaving, staying = accounts
    leaving.notify(staying)
    staying.notify(leaving)
    code = ok(staying.api.get("/friends/code"))["code"]
    ok(leaving.api.get("/friends/code"))
    ok(leaving.api.post("/friends/requests", json={"code": code}))
    [request] = ok(staying.api.get("/friends/"))["requests"]
    ok(staying.api.post(f"/friends/requests/{request['id']}/accept"))
    for one, other in ((leaving, staying), (staying, leaving)):
        ok(one.api.post(f"/friends/{other.id}/cheer"))
        ok(one.api.post(f"/friends/{other.id}/together"))
    return leaving, staying


def test_nothing_about_the_person_is_left(two, client, sql):
    leaving, staying = two
    about_leaving, about_staying = (leaving.id, leaving.pet, leaving.email), (staying.id, staying.pet, staying.email)
    before = rows_about(sql, *about_leaving)
    # 지울 것이 있어야 지웠는지 알 수 있다.
    assert before.keys() >= {
        "users", "pets", "weight_measurements", "weight_records", "food_meals", "food_records", "registered_foods",
        "water_records", "daily_records", "schedules", "ai_health_checks", "ai_vision_logs", "ai_encyclopedia_logs",
        "ai_chat_sessions", "ai_chat_session_birds", "terms_agreements", "first_use_steps", "notification_settings", "device_tokens",
        "social_accounts", "password_reset_codes", "signup_codes", "feature_testers", "shelters", "shelter_birds",
        "shelter_readings", "notifications", "push_outbox", "friend_codes", "friendships", "friend_nudges",
        "kept_streak_days",
    }
    assert files_of(leaving.id) and files_of(staying.id)
    messages = len(sql("SELECT id FROM ai_chat_messages"))
    # 누구 것인지는 질문의 ID로만 알 수 있어 rows_about에 나오지 않는다. 한 사람에 하나씩이다.
    assert len(sql("SELECT question_id FROM pending_answers")) == 2

    kept = rows_about(sql, *about_staying)
    ok(leaving.api.delete("/users/me"), 204)
    # 답을 못 받은 앱이 다시 보내면 이 이유를 보고 탈퇴가 끝난 것을 안다.
    assert ok(leaving.api.delete("/users/me"), 401)["detail"] == "User not found"

    assert rows_about(sql, *about_leaving) == {}
    assert files_of(leaving.id) == []
    assert len(sql("SELECT id FROM ai_chat_messages")) == messages / 2
    assert len(sql("SELECT question_id FROM pending_answers")) == 1

    # 남은 사람은 떠난 사람과 주고받은 알림과 그 사람과의 연결만 잃는다.
    after = rows_about(sql, *about_staying)
    lost = {t: n - after.get(t, 0) for t, n in kept.items() if n != after.get(t, 0)}
    assert lost == {"notifications": 8, "push_outbox": 8, "friendships": 1, "friend_nudges": 2}
    assert files_of(staying.id)
    assert ok(staying.api.get("/pets/"))[0]["id"] == staying.pet
    assert staying.device.send(staying.device.reading(40.5)).json()["results"] == ["saved"]


def test_every_way_in_is_closed(two, client, new_user):
    leaving, staying = two
    assert "코코" in client.get(leaving.report).text
    ok(leaving.api.delete("/users/me"), 204)

    assert leaving.api.get("/users/me/profile").status_code == 401
    assert client.post("/auth/login", json={"email": leaving.email, "password": "password1"}).status_code == 401
    assert "코코" not in client.get(leaving.report).text
    # 쉼터는 더 보낼 수 없고, 다음 사람이 등록할 수 있다.
    assert leaving.device.send(leaving.device.reading(41.0)).status_code == 401
    assert claim(staying.api, leaving.device).status_code == 200
    # 같은 이메일로 다시 가입하면 빈 계정이다.
    again = new_user(leaving.email)
    assert ok(again.get("/pets/")) == []
    assert ok(again.get("/users/me/profile"))["social_accounts"] == []


def test_files_that_could_not_be_deleted_are_deleted_by_the_daily_job(two, sql):
    leaving, staying = two
    folder = files_of(leaving.id)[0].parent
    ok(leaving.api.delete("/users/me"), 204)
    # 탈퇴하는 순간에 저장된 사진
    os.makedirs(folder)
    (folder / "late.jpg").write_bytes(b"x")

    async def run():
        async with async_session_factory() as db:
            return await image_cleanup_service.delete_files_of_deleted_accounts(db)

    asyncio.run(run())
    assert files_of(leaving.id) == []
    assert files_of(staying.id)


def test_new_tables_are_deleted_with_the_account(sql):
    """사용자 데이터를 담는 표를 더하면 users나 pets를 ON DELETE CASCADE로 가리켜야 한다.

    이 테스트가 실패하면 외래 키를 고치거나, user_service.delete_user에서 직접 지우고 아래에 적는다.
    """
    handled = {
        ("shelters", "owner_id"),       # 줄은 남고 연결만 푼다
        ("premium_codes", "used_by"),   # 더 쓰지 않는 표. 코드에는 쓴 사람의 정보가 없다
        ("signup_codes", "email"),
        ("password_reset_codes", "email"),
        ("users", "email"),
    }
    keys = sql("""
        SELECT k.conrelid::regclass::text AS t, a.attname AS c, k.confrelid::regclass::text AS target,
               k.confdeltype::text AS on_delete
        FROM pg_constraint k JOIN pg_attribute a ON a.attrelid = k.conrelid AND a.attnum = ANY(k.conkey)
        WHERE k.contype = 'f'""")
    cascades = {(k["t"], k["c"]): k["target"] for k in keys if k["on_delete"] == "c"}

    # 지워지는 표를 따라가며 모은다: users → pets → weight_records ...
    deleted = {"users"}
    while more := {t for (t, _), target in cascades.items() if target in deleted} - deleted:
        deleted |= more
    pointing = {k["t"] for k in keys if k["target"] in deleted}
    assert pointing - deleted - {t for t, _ in handled} == set()

    # 외래 키 없이 사람이나 새를 적은 칸
    known = {(k["t"], k["c"]) for k in keys} | handled
    columns = {(r["t"], r["c"]) for r in sql(r"""
        SELECT table_name AS t, column_name AS c FROM information_schema.columns
        WHERE table_schema = 'public' AND column_name ~ '(^|_)(user|owner|friend|pet|email)(_id)?$'""")}
    assert columns - known - {("social_accounts", "provider_email")} == set()
