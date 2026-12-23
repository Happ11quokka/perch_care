"""새 삭제와 사진 결과 삭제: 무엇이 함께 사라지고 무엇이 남는지."""
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
from pathlib import Path
from uuid import uuid4

import pytest

from app.config import get_settings
from app.tests.test_photo_checks import ai, photo, send  # noqa: F401
from app.tests.test_shelters import device, measurements, new_device, switch, weigh  # noqa: F401


def photo_file(check: dict) -> Path:
    return Path(get_settings().upload_dir) / check["image_url"].removeprefix("/uploads/")


def photo_files() -> set[Path]:
    return {p for p in Path(get_settings().upload_dir).rglob("*") if p.is_file()}


def delete(api, pet):
    r = api.delete(f"/pets/{pet['id']}")
    assert r.status_code == 204, r.text


def active(api) -> str | None:
    bird = api.get("/pets/active").json()
    assert [p["id"] for p in api.get("/pets/").json() if p["is_active"]] == ([bird["id"]] if bird else [])
    return bird and bird["id"]


@pytest.fixture
def check(send, ai):  # noqa: F811
    """사진 확인 결과를 하나 만든다. 사진 파일도 저장된다."""
    def run(to, color="green"):
        r = send(photo(color), to=to)
        assert r.json()["outcome"] == "checked", r.text
        assert photo_file(r.json()["check"]).exists()
        return r.json()["check"]
    return run


# ── 사진 ─────────────────────────────────────────────────────────────

def test_photos_go_with_the_bird(user, pet, new_pet, check):
    other = new_pet(user, name="두부")
    gone, kept = [check(pet), check(pet, "red")], check(other)
    delete(user, pet)
    assert not any(photo_file(c).exists() for c in gone)
    assert photo_file(kept).exists()


def test_photo_goes_with_its_result(user, pet, check, new_user):
    gone, kept = check(pet), check(pet, "red")
    path = f"/pets/{pet['id']}/health-checks/{gone['id']}"
    assert new_user().delete(path).status_code in (403, 404)
    assert photo_file(gone).exists()
    assert user.delete(path).status_code == 204
    assert not photo_file(gone).exists()
    assert photo_file(kept).exists()
    assert [c["id"] for c in user.get(f"/pets/{pet['id']}/health-checks/").json()] == [kept["id"]]


def test_a_missing_photo_does_not_stop_the_deletion(user, pet, check):
    photo_file(check(pet)).unlink()
    delete(user, pet)


def test_photo_of_a_bird_deleted_during_the_check_is_not_left(user, pet, send, ai):  # noqa: F811
    before = photo_files()

    def delete_while_checking(kind):
        if kind == "photo_signs":
            with ThreadPoolExecutor(1) as pool:
                pool.submit(delete, user, pet).result()

    ai.hook = delete_while_checking
    assert send().status_code == 502
    assert photo_files() == before


# ── 활성 새 ───────────────────────────────────────────────────────────

def test_another_bird_becomes_active(user, new_pet):
    first, second, third = (new_pet(user, name=n) for n in ("하나", "둘", "셋"))
    assert active(user) == third["id"]
    delete(user, first)
    assert active(user) == third["id"]  # 활성 새가 아니면 바뀌지 않는다
    delete(user, third)
    assert active(user) == second["id"]
    delete(user, second)
    assert active(user) is None


# ── 다른 곳 ───────────────────────────────────────────────────────────

@pytest.mark.parametrize("kind", ["vet-summary", "health"])
def test_shared_links_stop_working(user, pet, client, kind):
    params = {"date_from": "2026-12-01", "date_to": "2026-12-20"} if kind == "health" else {}
    r = user.post(f"/reports/share/{kind}/{pet['id']}", params=params)
    assert r.status_code == 200, r.text
    link = "/reports/view/" + r.json()["share_url"].rsplit("/", 1)[-1]
    assert client.get(link).status_code == 200
    delete(user, pet)
    assert client.get(link).status_code == 404


def test_days_with_only_this_bird_leave_the_streak(user, pet, new_pet):
    """바꾸려면 streak_service와 앱의 삭제 안내 문구(birdDelete_streak)를 함께 바꾼다."""
    new_pet(user, name="두부")
    now = datetime.now(timezone.utc)
    r = user.post(f"/pets/{pet['id']}/weight-measurements/", json={
        "id": str(uuid4()), "recorded_date": str(now.date()), "weight": 38.9,
        "entered_at": now.isoformat(), "utc_offset_minutes": 0})
    assert r.status_code == 201, r.text
    assert user.get("/users/me/streak").json()["current"] == 1
    delete(user, pet)
    streak = user.get("/users/me/streak").json()
    assert (streak["current"], streak["best"]) == (0, 0)


def test_shelter_goes_on_with_the_birds_that_are_left(user, pet, new_pet, device):  # noqa: F811
    other = new_pet(user, name="두부")
    weigh(user, other, 68.0)
    birds = {"pet_ids": [pet["id"], other["id"]]}
    assert user.put(f"/shelters/{device.id}/birds", json=birds).status_code == 200
    delete(user, pet)
    [shelter] = user.get("/shelters/").json()
    assert shelter["pet_ids"] == [other["id"]]
    assert device.send(device.reading(68.0)).json() == {"results": ["saved"]}
    assert len(measurements(user, other)) == 1

    delete(user, other)
    [shelter] = user.get("/shelters/").json()
    assert shelter["pet_ids"] == []
    assert device.send(device.reading(38.6)).status_code == 200  # 새를 고르면 쓸 수 있게 받아 둔다


def test_conversations_stay_without_the_bird(user, pet):
    r = user.post("/chat/sessions", json={"first_message": "안녕", "pet_id": pet["id"]})
    assert r.status_code in (200, 201), r.text
    delete(user, pet)
    [session] = user.get("/chat/sessions").json()
    assert session["pet_id"] is None


# ── 정보 수정 ─────────────────────────────────────────────────────────

def test_adoption_date_can_be_cleared_and_other_values_stay(user, new_pet):
    bird = new_pet(user, adoption_date="2026-01-02", gender="male")
    r = user.put(f"/pets/{bird['id']}", json={
        "name": "콩이", "adoption_date": None, "birth_date": "2025-03-01", "birth_precision": "month"})
    assert r.status_code == 200, r.text
    assert {k: r.json()[k] for k in ("name", "adoption_date", "birth_date", "birth_precision", "gender")} == {
        "name": "콩이", "adoption_date": None, "birth_date": "2025-03-01", "birth_precision": "month",
        "gender": "male"}


def test_notifications_about_the_bird_go_with_it(user, pet, new_pet, sql):
    other = new_pet(user, name="두부")
    for bird in (pet, other):
        sql(f"""INSERT INTO notifications (id, user_id, pet_id, type, title, message, is_read, created_at)
                VALUES (gen_random_uuid(), '{pet["user_id"]}', '{bird["id"]}', 'insight', '{bird["name"]} 요약', '', false, now())""")
    delete(user, pet)
    assert [n["title"] for n in user.get("/notifications/").json()] == ["두부 요약"]
