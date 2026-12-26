"""알림 설정 저장, 기록 알림 대상과 시각, 푸시 발송."""
import asyncio
from datetime import date, datetime, timedelta, timezone
from uuid import UUID

import pytest
from sqlalchemy import text

from app.database import async_session_factory
from app.jobs import weekly_insights
from app.services import notify_service, push_service
from app.services.notify_service import NotificationKind, deliver_pending, notify
from app.services.record_reminder_service import queue_due_reminders

SETTINGS = "/users/me/notification-settings"
# 설정을 바꾼 시각은 실제 시계를 쓰므로 알림은 내일 날짜로 확인한다.
DAY = date.today() + timedelta(days=1)


def utc(hour, minute=0, day=DAY):
    return datetime(day.year, day.month, day.day, hour, minute, tzinfo=timezone.utc)


def configure(api, **changes):
    r = api.put(SETTINGS, json=changes)
    assert r.status_code == 200, r.text
    return r.json()


def add_device(api, token, language="ko"):
    r = api.post("/users/me/device-token", json={"token": token, "platform": "ios", "language": language})
    assert r.status_code == 200, r.text


def inbox(api):
    return api.get("/notifications/").json()


@pytest.fixture
def remind_at(fakes, send_pushes):
    """그 시각의 알림 작업을 돌리고, 이번에 푸시를 받은 기기를 돌려준다."""
    def run(now):
        fakes.pushes.clear()
        asyncio.run(queue_due_reminders(now))
        send_pushes()
        return sorted(p["token"] for p in fakes.pushes)

    return run


# ── 설정 ─────────────────────────────────────────────────────────────

def test_defaults_before_choosing_anything(user):
    assert user.get(SETTINGS).json() == {
        "record_reminder": True, "reminder_time": "20:00", "friend_news": True, "together_streak": True,
        "answer_arrived": True, "weekly_summary": True, "marketing": False, "timezone": None, "language": None,
    }


def test_only_sent_items_change(user, new_user):
    configure(user, timezone="Asia/Seoul", language="ko")
    configure(user, reminder_time="09:30", friend_news=False)
    saved = configure(user, marketing=True)

    assert saved == user.get(SETTINGS).json()
    assert saved == {
        "record_reminder": True, "reminder_time": "09:30", "friend_news": False, "together_streak": True,
        "answer_arrived": True, "weekly_summary": True, "marketing": True, "timezone": "Asia/Seoul", "language": "ko",
    }
    assert new_user().get(SETTINGS).json()["marketing"] is False


@pytest.mark.parametrize("bad", [
    {"timezone": "Mars/Base"}, {"timezone": "../etc/passwd"}, {"language": "ja"}, {"reminder_time": "25:00"},
    {"reminder_time": "09:00+09:00"},
])
def test_bad_values_are_rejected(user, bad):
    assert user.put(SETTINGS, json=bad).status_code == 422


# ── 기록 알림 ─────────────────────────────────────────────────────────

def test_reminder_comes_once_at_the_chosen_local_time(user, pet, remind_at, fakes):
    add_device(user, "phone")
    configure(user, timezone="Asia/Seoul", language="en", reminder_time="21:30")  # 12:30 UTC

    assert remind_at(utc(8)) == []
    assert remind_at(utc(12, 29)) == []
    assert remind_at(utc(12, 30)) == ["phone"]
    assert fakes.pushes[0]["title"] == "No records yet today 🐦"
    [saved] = inbox(user)
    assert saved["data"] == {"type": "daily_reminder"}
    assert fakes.pushes[0]["data"] == {**saved["data"], "notification_id": saved["id"]}
    assert (saved["type"], saved["title"]) == ("reminder", "No records yet today 🐦")

    assert remind_at(utc(12, 31)) == []
    user.delete("/notifications/")  # 알림을 지워도 다시 보내지 않는다
    assert remind_at(utc(12, 32)) == []
    assert remind_at(utc(12, 30, DAY + timedelta(days=1))) == ["phone"]


@pytest.mark.parametrize("path, body", [
    ("weights", {"weight": 90}),
    ("food-records", {"total_grams": 5, "target_grams": 0}),
    ("daily-records", {"mood": "good"}),
])
def test_any_record_on_the_local_day_stops_the_reminder(user, pet, remind_at, path, body):
    add_device(user, "phone")
    # 20시는 다음 날 04:00 UTC다. UTC 날짜로 보면 하루가 어긋난다.
    configure(user, timezone="America/Los_Angeles")
    next_day_utc = DAY + timedelta(days=1)
    at_eight = datetime.combine(DAY, datetime.min.time().replace(hour=20), _zone("America/Los_Angeles"))
    assert at_eight.astimezone(timezone.utc).date() == next_day_utc

    r = user.post(f"/pets/{pet['id']}/{path}/", json={"recorded_date": DAY.isoformat(), **body})
    assert r.status_code in (200, 201), r.text
    assert remind_at(at_eight) == []
    # 다음 날에는 기록이 없으므로 온다.
    assert remind_at(at_eight + timedelta(days=1)) == ["phone"]


def _zone(name):
    from zoneinfo import ZoneInfo
    return ZoneInfo(name)


def test_a_day_whose_notes_were_all_cleared_is_not_a_recorded_day(user, pet, remind_at):
    add_device(user, "phone")
    configure(user, timezone="Asia/Seoul")
    day = f"/pets/{pet['id']}/daily-records/by-date/{DAY.isoformat()}"
    now = datetime.now(timezone.utc).isoformat()
    assert user.patch(day, json={"mood": "good", "notes": "잘 놀았어요", "edited_at": now}).status_code == 200
    assert remind_at(utc(11)) == []
    now = datetime.now(timezone.utc).isoformat()
    assert user.patch(day, json={"mood": None, "notes": None, "edited_at": now}).status_code == 200
    assert remind_at(utc(11)) == ["phone"]


@pytest.mark.parametrize("zone, hour", [("Asia/Seoul", 11), (None, 8)])
def test_reminders_start_the_day_after_a_first_bird_registered_later_than_that_time(
        user, pet, remind_at, sql, zone, hour):
    add_device(user, "phone")
    if zone:
        configure(user, timezone=zone)
    sql("UPDATE pets SET created_at = :at", at=utc(hour, 5))
    assert remind_at(utc(hour, 10)) == []
    assert remind_at(utc(hour, 0, DAY + timedelta(days=1))) == ["phone"]


def test_reminder_missed_during_a_restart_comes_late_even_past_midnight(user, pet, remind_at):
    add_device(user, "phone")
    configure(user, timezone="UTC", reminder_time="23:55")
    r = user.post(f"/pets/{pet['id']}/weights/",
                  json={"recorded_date": (DAY + timedelta(days=1)).isoformat(), "weight": 90})
    assert r.status_code == 201
    assert remind_at(utc(0, 10, DAY + timedelta(days=1))) == ["phone"]
    # 너무 늦었으면 보내지 않는다.
    assert remind_at(utc(0, 40, DAY + timedelta(days=2))) == []


def test_choosing_a_time_that_just_passed_starts_tomorrow(user, pet, remind_at):
    add_device(user, "phone")
    now = datetime.now(timezone.utc)
    passed = now - timedelta(minutes=2)
    configure(user, timezone="UTC", reminder_time=f"{passed:%H:%M}")
    assert remind_at(now + timedelta(minutes=1)) == []
    assert remind_at(now + timedelta(days=1)) == ["phone"]


def test_reminder_is_not_sent_when_turned_off_or_without_birds(user, new_user, pet, remind_at):
    no_birds = new_user()
    for api, token in ((user, "off"), (no_birds, "no-birds")):
        add_device(api, token)
        configure(api, timezone="Asia/Seoul")
    configure(user, record_reminder=False)
    assert remind_at(utc(11)) == []
    assert inbox(user) == inbox(no_birds) == []


def test_released_app_users_keep_the_old_time_in_their_device_language(user, pet, remind_at, fakes):
    add_device(user, "korean-phone", "ko")
    add_device(user, "english-pad", "en")

    assert remind_at(utc(7, 59)) == []
    assert remind_at(utc(8)) == ["english-pad", "korean-phone"]
    assert {p["token"]: p["title"] for p in fakes.pushes} == {
        "korean-phone": "오늘 아직 기록이 없어요 🐦", "english-pad": "No records yet today 🐦"}
    assert inbox(user)[0]["title"] == "No records yet today 🐦"  # 마지막에 등록한 기기의 언어

    # 같은 날 새 앱으로 바꿔도 또 오지 않는다.
    configure(user, timezone="Asia/Seoul", language="ko")
    assert remind_at(utc(11)) == []
    assert remind_at(utc(8, 0, DAY + timedelta(days=1))) == []
    assert remind_at(utc(11, 0, DAY + timedelta(days=1))) == ["english-pad", "korean-phone"]
    assert {p["title"] for p in fakes.pushes} == {"오늘 아직 기록이 없어요 🐦"}


def test_overlapping_jobs_do_not_send_twice(user, pet, fakes, sql):
    add_device(user, "phone")
    configure(user, timezone="Asia/Seoul")

    async def overlapping():
        await asyncio.gather(*(queue_due_reminders(utc(11)) for _ in range(5)))
        await asyncio.gather(*(deliver_pending() for _ in range(5)))

    asyncio.run(overlapping())
    assert [p["token"] for p in fakes.pushes] == ["phone"]
    assert len(inbox(user)) == 1


# ── 발송 ─────────────────────────────────────────────────────────────

TEXTS = {language: {"title": f"제목 {language}", "body": "본문"} for language in ("ko", "en", "zh")}


def send(kind, *apis, cancel=False, **options):
    ids = [UUID(api.get("/users/me/profile").json()["id"]) for api in apis]

    async def run():
        async with async_session_factory() as db:
            saved = await notify(db, ids, kind, TEXTS, type=options.pop("type", kind.value), **options)
            await (db.rollback() if cancel else db.commit())
            return len(saved)

    return asyncio.run(run())


def test_marketing_reaches_only_people_who_agreed(user, new_user, fakes, send_pushes):
    never_asked, withdrew = new_user(), new_user()
    for api, token in ((user, "agreed"), (never_asked, "never-asked"), (withdrew, "withdrew")):
        add_device(api, token)
    configure(user, marketing=True)
    configure(withdrew, marketing=True)
    configure(withdrew, marketing=False)

    assert send(NotificationKind.MARKETING, user, never_asked, withdrew) == 1
    send_pushes()
    assert [p["token"] for p in fakes.pushes] == ["agreed"]
    assert inbox(never_asked) == inbox(withdrew) == []


@pytest.mark.parametrize("kind", [k for k in NotificationKind if k != NotificationKind.MARKETING])
def test_each_kind_can_be_turned_off(user, kind):
    assert send(kind, user) == 1
    configure(user, **{kind.value: False})
    assert send(kind, user) == 0


def test_push_is_sent_only_after_the_action_is_saved(user, fakes, send_pushes):
    add_device(user, "phone")
    send(NotificationKind.FRIEND_NEWS, user, cancel=True)
    send_pushes()
    assert fakes.pushes == [] and inbox(user) == []

    send(NotificationKind.FRIEND_NEWS, user, data={"friend_id": "1"})
    assert fakes.pushes == []
    send_pushes()
    assert len(fakes.pushes) == 1


def test_push_and_inbox_open_the_same_place(user, new_user, fakes, send_pushes):
    add_device(user, "phone")
    friend = new_user()
    friend_id = friend.get("/users/me/profile").json()["id"]
    send(NotificationKind.FRIEND_NEWS, user, type="friend_poke", actor_id=UUID(friend_id), data={"streak": "6"})
    send_pushes()

    [item] = inbox(user)
    assert item["type"] == "friend_poke"
    assert item["data"] == {"type": "friend_poke", "actor_id": friend_id, "streak": "6"}
    assert fakes.pushes[0]["data"] == {**item["data"], "notification_id": item["id"]}

    # 알림을 일으킨 사용자가 탈퇴하면 그 사용자에 대한 알림도 남지 않는다.
    assert friend.delete("/users/me").status_code == 204
    assert inbox(user) == []


def test_notifications_without_data_are_still_listed(user, sql):
    """이 칸이 생기기 전에 저장된 알림과 출시된 앱이 만든 알림."""
    user.post("/notifications/", json={"type": "system", "title": "예전 알림"})
    assert sql("SELECT data::text AS data FROM notifications") == [{"data": None}]
    assert [(n["title"], n["data"]) for n in inbox(user)] == [("예전 알림", None)]


def test_action_survives_when_the_notification_cannot_be_saved(user):
    """종류가 30자를 넘어 저장이 실패하는 경우."""
    user_id = UUID(user.get("/users/me/profile").json()["id"])

    async def run():
        async with async_session_factory() as db:
            from app.models.user import User
            (await db.get(User, user_id)).nickname = "바뀐 이름"
            assert await notify(db, [user_id], NotificationKind.FRIEND_NEWS, TEXTS, type="x" * 31) == set()
            await db.commit()

    asyncio.run(run())
    assert user.get("/users/me/profile").json()["nickname"] == "바뀐 이름"


def test_push_failure_leaves_the_notification_and_is_not_repeated(user, fakes, send_pushes, monkeypatch):
    add_device(user, "phone")
    send(NotificationKind.FRIEND_NEWS, user)

    def broken():
        raise RuntimeError("FCM down")

    with monkeypatch.context() as m:
        m.setattr(push_service, "_get_access_token", broken)
        send_pushes()
    send_pushes()
    assert fakes.pushes == []
    assert len(inbox(user)) == 1


def test_expired_device_is_removed(user, fakes, send_pushes, sql):
    add_device(user, "old-phone")
    send(NotificationKind.FRIEND_NEWS, user)
    fakes.push_result = (False, True)
    send_pushes()
    assert sql("SELECT token FROM device_tokens") == []


def test_temporary_failure_keeps_the_device(user, fakes, send_pushes, sql):
    add_device(user, "phone")
    send(NotificationKind.FRIEND_NEWS, user)
    fakes.push_result = (False, False)
    send_pushes()
    assert len(sql("SELECT token FROM device_tokens")) == 1


def test_old_pushes_are_dropped_and_unconfigured_process_leaves_them(user, fakes, send_pushes, sql, monkeypatch):
    add_device(user, "phone")
    send(NotificationKind.FRIEND_NEWS, user)
    with monkeypatch.context() as m:
        m.setattr(push_service, "is_configured", lambda: False)
        send_pushes()
    assert sql("SELECT taken_at FROM push_outbox") == [{"taken_at": None}]

    sql("UPDATE push_outbox SET created_at = now() - interval '2 hours'")
    send_pushes()
    assert fakes.pushes == []

    sql("UPDATE push_outbox SET created_at = now() - interval '31 days'")
    asyncio.run(notify_service.purge_old_pushes())
    assert sql("SELECT id FROM push_outbox") == []


# ── 기기 ─────────────────────────────────────────────────────────────

def test_device_belongs_to_whoever_logged_in_last(user, new_user, fakes, send_pushes, sql):
    other = new_user()
    add_device(user, "shared")
    add_device(user, "own")
    add_device(other, "shared")

    send(NotificationKind.FRIEND_NEWS, user)
    send_pushes()
    assert [p["token"] for p in fakes.pushes] == ["own"]

    # 이전 사용자의 늦은 해제는 지금 사용자의 등록을 지우지 않는다.
    assert user.request("DELETE", "/users/me/device-token", json={"token": "shared"}).status_code == 204
    assert len(sql("SELECT 1 FROM device_tokens WHERE token = 'shared'")) == 1


# ── 주간 요약 ─────────────────────────────────────────────────────────

LAST_MONDAY = date.today() - timedelta(days=date.today().weekday() + 7)


def weigh(api, bird, day=LAST_MONDAY):
    r = api.post(f"/pets/{bird['id']}/weights/", json={"recorded_date": day.isoformat(), "weight": 92.5})
    assert r.status_code == 201, r.text


def test_weekly_summary_goes_once_to_those_who_recorded_and_want_it(user, new_user, new_pet, fakes):
    off, idle, before = new_user(), new_user(), new_user()
    birds = {}
    for api, token in ((user, "on"), (off, "off"), (idle, "idle"), (before, "before")):
        birds[token] = new_pet(api, name="콩이")
        add_device(api, token)
    configure(off, weekly_summary=False)
    weigh(user, birds["on"])
    weigh(off, birds["off"])
    weigh(before, birds["before"], LAST_MONDAY - timedelta(days=1))

    for _ in range(2):
        asyncio.run(weekly_insights.run())
    [push] = fakes.pushes
    assert (push["token"], push["data"]["type"]) == ("on", "weekly_insight")
    assert push["body"] == "콩이의 한 주 기록을 확인해 보세요"
    assert push["data"]["pet_id"] == birds["on"]["id"]
    assert [n["type"] for n in inbox(user)] == ["insight"]
    assert inbox(off) == inbox(idle) == inbox(before) == []


def test_weekly_summary_is_about_the_bird_with_records(user, new_pet, fakes):
    new_pet(user, name="콩이")
    recorded = new_pet(user, name="보리")
    r = user.post(f"/pets/{recorded['id']}/daily-records/",
                  json={"recorded_date": (LAST_MONDAY + timedelta(days=6)).isoformat(), "notes": "잘 놀았어요"})
    assert r.status_code == 201, r.text
    add_device(user, "phone")
    asyncio.run(weekly_insights.run())
    assert [p["data"]["pet_id"] for p in fakes.pushes] == [recorded["id"]]


def test_weekly_summary_sends_no_records_to_ai(user, pet, fakes, sql):
    add_device(user, "phone")
    weigh(user, pet)
    asyncio.run(weekly_insights.run())
    # 출시된 앱의 홈 화면은 null이면 주간 인사이트 칸을 그리지 않는다.
    r = user.get(f"/pets/{pet['id']}/insights", params={"type": "weekly"})
    assert (r.status_code, r.json()) == (200, None)
    assert len(fakes.pushes) == 1
    assert fakes.ai_requests == []
    assert sql("SELECT id FROM pet_insights") == []


@pytest.mark.parametrize("weeks_ago, shown", [(0, True), (1, False)])
def test_released_app_sees_only_last_weeks_insight(user, pet, sql, weeks_ago, shown):
    """출시된 앱은 받은 것을 "이번 주 인사이트"라고 보여 준다. 지난 것을 그렇게 부르지 않는다."""
    start = LAST_MONDAY - timedelta(weeks=weeks_ago)
    sql(f"""INSERT INTO pet_insights (id, pet_id, user_id, insight_type, period_start, period_end, summary,
                                      key_metrics, recommendations, language, generated_at, created_at)
            VALUES (gen_random_uuid(), '{pet["id"]}', '{pet["user_id"]}', 'weekly', '{start}',
                    '{start + timedelta(days=6)}', '지난주 글', '{{}}', '[]', 'ko', now(), now())""")
    insight = user.get(f"/pets/{pet['id']}/insights").json()
    assert (insight and insight["summary"]) == ("지난주 글" if shown else None)


def test_one_failure_does_not_stop_the_weekly_summary_of_others(new_user, new_pet, fakes, monkeypatch):
    first, second = new_user(), new_user()
    for api, token in ((first, "first"), (second, "second")):
        weigh(api, new_pet(api))
        add_device(api, token)
    save, calls = weekly_insights.notify, []

    async def notify_once_broken(db, *args, **kwargs):
        calls.append(args)
        if len(calls) == 1:
            await db.execute(text("SELECT 1 / 0"))  # 저장하는 중에 DB가 거절한다
        return await save(db, *args, **kwargs)

    monkeypatch.setattr(weekly_insights, "notify", notify_once_broken)
    asyncio.run(weekly_insights.run())
    assert len(calls) == 2 and len(fakes.pushes) == 1
