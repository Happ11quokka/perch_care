"""새의 기록은 주인만 보고 바꿀 수 있다. 주인이 아니면 404를 준다."""
import asyncio
from io import BytesIO
from pathlib import Path

import pytest
from PIL import Image

from app.config import get_settings
from app.database import async_session_factory
from app.services.image_cleanup_service import cleanup_expired_health_check_images

DAY = "2026-03-10"
DAILY = {"recorded_date": DAY, "notes": "잘 먹음", "mood": "good", "activity_level": 3}
SCHEDULE = {"start_time": f"{DAY}T09:00:00Z", "end_time": f"{DAY}T10:00:00Z", "title": "병원"}
CHECK = {"check_type": "full_body", "status": "warning", "checked_at": f"{DAY}T09:00:00Z"}
RECORDS = {"daily-records": DAILY, "schedules": SCHEDULE, "health-checks": CHECK}


@pytest.fixture
def stranger(new_user):
    return new_user()


def create(owner, pet, kind):
    r = owner.post(f"/pets/{pet['id']}/{kind}/", json=RECORDS[kind])
    assert r.status_code == 201, r.text
    return r.json()


def rows(owner, pet, kind):
    r = owner.get(f"/pets/{pet['id']}/{kind}/")
    assert r.status_code == 200, r.text
    return r.json()


# ── 주인이 아닌 사람 ──────────────────────────────────────────────────

@pytest.mark.parametrize("path", [
    "daily-records/", f"daily-records/by-date/{DAY}", "daily-records/by-month?year=2026&month=3",
    f"daily-records/range?start={DAY}&end={DAY}",
    "schedules/", "schedules/by-month?year=2026&month=3", f"schedules/by-date/{DAY}", "schedules/today",
    "bhi/", f"bhi/?target_date={DAY}",
])
def test_stranger_cannot_read(user, pet, stranger, path):
    create(user, pet, "daily-records")
    create(user, pet, "schedules")
    assert user.get(f"/pets/{pet['id']}/{path}").status_code == 200
    r = stranger.get(f"/pets/{pet['id']}/{path}")
    assert (r.status_code, r.json()) == (404, {"detail": "Pet not found"})


@pytest.mark.parametrize("method, path, body", [
    ("POST", "daily-records/", {**DAILY, "notes": "바뀜"}),
    ("PATCH", f"daily-records/by-date/{DAY}", {"mood": "bad", "edited_at": "2100-01-01T00:00:00Z"}),
    ("DELETE", f"daily-records/by-date/{DAY}", None),
    ("POST", "schedules/", SCHEDULE),
    ("DELETE", "schedules/", None),
])
def test_stranger_cannot_write(user, pet, stranger, method, path, body):
    kind = path.split("/")[0]
    create(user, pet, kind)
    before = rows(user, pet, kind)
    assert stranger.request(method, f"/pets/{pet['id']}/{path}", json=body).status_code == 404
    assert rows(user, pet, kind) == before


# 자기 새의 경로에 다른 기록의 id를 넣는 경우까지 본다.
@pytest.mark.parametrize("through", ["그 새", "내 새"])
@pytest.mark.parametrize("method, kind, body", [
    ("DELETE", "daily-records", None),
    ("PUT", "schedules", {"title": "바뀜"}),
    ("DELETE", "schedules", None),
    ("GET", "health-checks", None),
    ("DELETE", "health-checks", None),
])
def test_stranger_cannot_reach_a_record_by_id(user, pet, stranger, new_pet, through, method, kind, body):
    record = create(user, pet, kind)
    before = rows(user, pet, kind)
    path_pet = pet if through == "그 새" else new_pet(stranger)
    r = stranger.request(method, f"/pets/{path_pet['id']}/{kind}/{record['id']}", json=body)
    assert r.status_code == 404
    assert rows(user, pet, kind) == before


@pytest.mark.parametrize("path, body", [
    ("/chat/sessions", {"first_message": "안녕"}),
    ("/notifications/", {"type": "system", "title": "제목"}),
    ("/ai/encyclopedia", {"query": "콧물이 나요"}),
    ("/ai/encyclopedia/stream", {"query": "콧물이 나요"}),
])
def test_stranger_cannot_attach_the_pet(pet, stranger, sql, fakes, path, body):
    r = stranger.post(path, json={**body, "pet_id": pet["id"]})
    assert (r.status_code, r.json()) == (404, {"detail": "Pet not found"})
    for table in ("ai_chat_sessions", "notifications", "ai_encyclopedia_logs"):
        assert sql(f"SELECT id FROM {table}") == []
    assert fakes.ai_requests == []


@pytest.mark.parametrize("path", [
    f"/reports/share/health/{{}}?date_from={DAY}&date_to={DAY}", "/reports/share/vet-summary/{}",
])
def test_only_the_owner_can_share_a_report(user, pet, stranger, path):
    assert stranger.post(path.format(pet["id"])).status_code == 404
    r = user.post(path.format(pet["id"]))
    assert r.status_code == 200
    assert user.get(r.json()["share_url"]).status_code == 200


# ── 오래된 사진 정리 ──────────────────────────────────────────────────

def upload(owner, pet) -> tuple[str, Path]:
    photo = BytesIO()
    Image.new("RGB", (8, 8)).save(photo, "JPEG")
    r = owner.post(f"/pets/{pet['id']}/health-checks/upload-image",
                   files={"file": ("a.jpg", photo.getvalue(), "image/jpeg")})
    url = r.json()["image_url"]
    return url, Path(get_settings().upload_dir) / url.removeprefix("/uploads/")


def add_old_check(owner, pet, image_url):
    r = owner.post(f"/pets/{pet['id']}/health-checks/",
                   json={**CHECK, "checked_at": "2020-01-01T00:00:00Z", "image_url": image_url})
    assert r.status_code == 201


def clean_up():
    async def run():
        async with async_session_factory() as db:
            await cleanup_expired_health_check_images(db)

    asyncio.run(run())


def test_cleanup_deletes_the_owners_old_photo(user, pet):
    url, photo = upload(user, pet)
    add_old_check(user, pet, url)
    clean_up()
    assert not photo.exists()
    assert rows(user, pet, "health-checks")[0]["image_url"] is None


def test_cleanup_only_deletes_files_of_the_owner(user, pet, stranger, new_pet):
    url, photo = upload(user, pet)
    outside = Path(get_settings().upload_dir).parent / "outside.txt"
    outside.write_text("keep")
    own_url, _ = upload(stranger, their_pet := new_pet(stranger))
    own_folder = own_url.rpartition("/")[0]

    add_old_check(stranger, their_pet, url)
    add_old_check(stranger, their_pet, "/uploads/../outside.txt")
    add_old_check(stranger, their_pet, f"{own_folder}/../../../outside.txt")
    clean_up()
    assert (photo.exists(), outside.exists()) == (True, True)


# ── 주인 ─────────────────────────────────────────────────────────────
# 출시된 앱이 쓰는 요청이다. 응답이 그대로여야 한다.

def test_owner_daily_records(user, pet):
    saved = create(user, pet, "daily-records")
    assert {**saved, **DAILY, "pet_id": pet["id"]} == saved
    url = f"/pets/{pet['id']}/daily-records"
    assert user.get(f"{url}/by-date/{DAY}").json() == saved
    assert user.get(f"{url}/by-date/2026-03-11").json() is None
    assert user.get(f"{url}/by-month?year=2026&month=3").json() == [saved]
    assert user.get(f"{url}/range?start={DAY}&end={DAY}").json() == [saved]
    assert user.delete(f"{url}/{saved['id']}").status_code == 204
    create(user, pet, "daily-records")
    assert user.delete(f"{url}/by-date/{DAY}").status_code == 204
    assert rows(user, pet, "daily-records") == []


def test_owner_schedules(user, pet):
    saved = create(user, pet, "schedules")
    assert (saved["pet_id"], saved["title"], saved["color"]) == (pet["id"], "병원", "#FF9A42")
    url = f"/pets/{pet['id']}/schedules"
    assert user.get(f"{url}/by-month?year=2026&month=3").json() == [saved]
    assert user.get(f"{url}/by-date/{DAY}").json() == [saved]
    assert user.get(f"{url}/today").json() == []
    changed = user.put(f"{url}/{saved['id']}", json={**SCHEDULE, "title": "미용"})
    assert (changed.status_code, changed.json()["title"]) == (200, "미용")
    assert user.delete(f"{url}/{saved['id']}").status_code == 204
    create(user, pet, "schedules")
    assert user.delete(f"{url}/").status_code == 204
    assert rows(user, pet, "schedules") == []


def test_owner_health_check_by_id(user, pet):
    saved = create(user, pet, "health-checks")
    url = f"/pets/{pet['id']}/health-checks/{saved['id']}"
    assert user.get(url).json() == saved
    assert user.delete(url).status_code == 204
    assert user.get(url).status_code == 404


def test_owner_health_score_uses_the_breed(user, new_pet, sql):
    [breed] = sql("SELECT id::text, weight_ideal_min_g AS weight FROM breed_standards WHERE is_active LIMIT 1")
    scores = []
    for breed_id in (breed["id"], None):
        pet = new_pet(user, growth_stage="adult", breed_id=breed_id)
        url = f"/pets/{pet['id']}"
        for day in ("2026-03-03", DAY):
            user.post(f"{url}/weights/", json={"recorded_date": day, "weight": float(breed["weight"]) * 3})
        scores.append(user.get(f"{url}/bhi/?target_date={DAY}").json()["weight_score"])
    # 품종 표준보다 훨씬 무거우면 품종이 있는 새의 점수가 더 낮다.
    assert scores[0] < scores[1]
