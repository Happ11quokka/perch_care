"""사료 등록과 끼니 기록. 화면이 아니라 앱이 받는 응답으로 확인한다."""
import asyncio
import json
from concurrent.futures import ThreadPoolExecutor
from datetime import date, datetime, timedelta, timezone
from uuid import UUID, uuid4

import pytest

from app.database import async_session_factory
from app.services import food_record_service

DAY = "2026-12-09"


def food(**fields):
    return {"id": str(uuid4()), "name": "소형 펠릿", "kind": "pellet", "nutrients": {}, **fields}


def ago(**time):
    return (datetime.now(timezone.utc) - timedelta(**time)).isoformat()


class Foods:
    """한 새의 사료를 새 앱(add, all)과 출시된 앱(old_*)이 보는 대로 다룬다."""

    def __init__(self, api, pet):
        self.api, self.base = api, f"/pets/{pet['id']}"

    def add(self, name, grams, time=None, **fields):
        r = self.api.post(f"{self.base}/meals/", json={
            "id": str(uuid4()), "recorded_date": DAY, "recorded_time": time, "food_name": name, "grams": grams, **fields})
        assert r.status_code == 201, r.text
        return r.json()

    def all(self, **params):
        r = self.api.get(f"{self.base}/meals/", params=params)
        assert r.status_code == 200, r.text
        return [(m["type"], m["food_name"], m["grams"], m["recorded_time"]) for m in r.json()]

    def id(self, name):
        return next(m["id"] for m in self.api.get(f"{self.base}/meals/").json() if m["food_name"] == name)

    def edit(self, id, name, grams, status=200, edited_at=None):
        r = self.api.patch(f"{self.base}/meals/{id}", json={
            "recorded_date": DAY, "food_name": name, "grams": grams, "edited_at": edited_at or ago()})
        assert r.status_code == status, r.text
        return r.json()

    def remove(self, id, status=204, deleted_at=None):
        r = self.api.delete(f"{self.base}/meals/{id}", params={"recorded_date": DAY, "deleted_at": deleted_at or ago()})
        assert r.status_code == status, r.text

    def old_open(self):
        """출시된 앱이 그날 화면을 연다. 아는 항목만 읽고 id는 버린다."""
        day = self.daily()
        known = ("foodName", "type", "grams", "recordedHour", "recordedMinute", "memo")
        return [{k: e[k] for k in known if k in e} for e in json.loads(day["entries_json"])] if day else []

    def old_save(self, entries):
        """출시된 앱이 그날 전체를 다시 쓴다."""
        def total(kind):
            return sum(e["grams"] for e in entries if e["type"] == kind)
        r = self.api.post(f"{self.base}/food-records/", json={
            "recorded_date": DAY, "total_grams": total("eating"), "target_grams": total("serving"),
            "count": len(entries), "entries_json": json.dumps(entries, ensure_ascii=False)})
        assert r.status_code == 201, r.text
        return r.json()

    def daily(self):
        return self.api.get(f"{self.base}/food-records/by-date/{DAY}").json()

    def numbers(self):
        day = self.daily()
        return day["total_grams"], day["target_grams"], day["count"]


def old(kind, name, grams, hour=None, minute=None, **fields):
    entry = {"foodName": name, "type": kind, "grams": grams, **fields}
    return entry if hour is None else {**entry, "recordedHour": hour, "recordedMinute": minute}


@pytest.fixture
def foods(user, pet):
    return Foods(user, pet)


# ── 사료 등록 ─────────────────────────────────────────────────────────

def test_register_food_with_nutrients(user):
    nutrients = {"protein": {"value": 18, "bound": "min"}, "fiber": {"value": 4, "bound": "max"},
                 "energy": {"value": 3.5}}
    sent = food(nutrients=nutrients)
    saved = user.post("/registered-foods/", json=sent)
    assert saved.status_code == 201
    # 비운 성분은 0이 아니라 아예 없다.
    assert saved.json()["nutrients"] == nutrients
    assert saved.json()["name"] == "소형 펠릿" and saved.json()["kind"] == "pellet"
    assert user.get("/registered-foods/").json() == [saved.json()]


def test_same_food_is_registered_once(user):
    sent = food()
    first = user.post("/registered-foods/", json=sent).json()
    assert user.post("/registered-foods/", json={**sent, "name": "다른 이름"}).json() == first
    assert len(user.get("/registered-foods/").json()) == 1


@pytest.mark.parametrize("wrong", [
    {"name": "  "}, {"kind": "fruit"}, {"id": "local_1"},
    {"nutrients": {"protein": {"value": 101}}}, {"nutrients": {"protein": {"value": -1}}},
    {"nutrients": {"energy": {"value": 3500}}},  # kcal/kg
    {"nutrients": {"protein": {"value": 18, "bound": "about"}}},
])
def test_wrong_food_is_refused(user, wrong):
    assert user.post("/registered-foods/", json=food(**wrong)).status_code == 422
    assert user.get("/registered-foods/").json() == []


def test_deleted_food_leaves_past_meals(user, foods):
    mine = user.post("/registered-foods/", json=food()).json()
    foods.add("소형 펠릿", 6, "20:00:00", food_id=mine["id"])

    assert user.delete(f"/registered-foods/{mine['id']}").status_code == 204
    assert user.get("/registered-foods/").json() == []
    assert foods.all() == [("eating", "소형 펠릿", 6.0, "20:00:00")]
    assert foods.numbers() == (6.0, 0.0, 1)
    assert user.delete(f"/registered-foods/{mine['id']}").status_code == 404
    # 늦게 도착한 등록이 지운 사료를 되살리지 않는다.
    user.post("/registered-foods/", json=food(id=mine["id"]))
    assert user.get("/registered-foods/").json() == []


def test_other_users_food_is_out_of_reach(user, new_user, new_pet, client):
    mine = user.post("/registered-foods/", json=food(name="비밀 사료")).json()
    stranger = new_user()
    assert stranger.get("/registered-foods/").json() == []
    assert stranger.delete(f"/registered-foods/{mine['id']}").status_code == 404
    r = stranger.post("/registered-foods/", json=food(id=mine["id"]))
    assert r.status_code == 409 and "비밀" not in r.text
    # 남의 사료를 가리켜 기록하면 연결 없이 자기가 적은 이름과 양만 남는다.
    meal = Foods(stranger, new_pet(stranger)).add("내 사료", 5, food_id=mine["id"])
    assert (meal["food_id"], meal["food_name"], meal["grams"]) == (None, "내 사료", 5.0)
    assert user.get("/registered-foods/").json() == [mine]
    assert client.get("/registered-foods/").status_code in (401, 403)


# ── 끼니 ─────────────────────────────────────────────────────────────

def test_every_meal_of_a_day_is_kept(foods):
    foods.add("펠릿", 6, "20:12:00")
    foods.add("이유식", 4, "08:00:00")
    foods.add("간식", 0)
    assert foods.all() == [
        ("eating", "간식", 0.0, None), ("eating", "이유식", 4.0, "08:00:00"), ("eating", "펠릿", 6.0, "20:12:00")]
    assert foods.numbers() == (10.0, 0.0, 3)
    foods.add("펠릿", 1, recorded_date="2026-12-10")
    assert len(foods.all(end=DAY)) == 3
    assert foods.all(start="2026-12-10") == [("eating", "펠릿", 1.0, None)]


def test_same_meal_is_saved_once(foods):
    first = foods.add("펠릿", 6, "20:00:00")
    assert foods.add("펠릿", 9, "21:00:00", id=first["id"]) == first
    assert foods.numbers() == (6.0, 0.0, 1)


def test_meal_can_arrive_before_its_food(user, foods):
    late = food()
    assert foods.add("소형 펠릿", 6, food_id=late["id"])["food_id"] == late["id"]
    assert user.post("/registered-foods/", json=late).status_code == 201


def test_meals_saved_at_once_all_count(foods):
    with ThreadPoolExecutor(8) as pool:
        list(pool.map(lambda hour: foods.add("펠릿", hour, f"{hour:02}:00:00"), range(1, 9)))
    assert foods.numbers() == (36.0, 0.0, 8)


def test_other_users_meals_are_out_of_reach(foods, new_user, new_pet):
    mine = foods.add("펠릿", 6, "20:00:00")
    stranger = new_user()
    assert stranger.get(f"{foods.base}/meals/").status_code == 404
    body = {"id": mine["id"], "recorded_date": DAY, "food_name": "x", "grams": 1}
    assert stranger.post(f"{foods.base}/meals/", json=body).status_code == 404
    r = stranger.post(f"/pets/{new_pet(stranger)['id']}/meals/", json=body)
    assert r.status_code == 409 and "펠릿" not in r.text
    assert foods.numbers() == (6.0, 0.0, 1)


# ── 출시된 앱과 같은 날 쓰기 ─────────────────────────────────────────────

SERVED = old("serving", "씨앗", 10, 8, 0)
EATEN = old("eating", "씨앗", 8, 8, 30, memo="잘 먹음")


def test_released_app_reads_meals_as_its_own_entries(foods):
    foods.add("펠릿", 6, "20:12:00")
    assert foods.old_open() == [old("eating", "펠릿", 6.0, 20, 12)]


def test_both_apps_keep_each_others_entries_whichever_saves_first(foods):
    foods.old_save([SERVED, EATEN])
    foods.add("펠릿", 6, "20:12:00")
    foods.old_save(foods.old_open() + [old("eating", "간식", 1, 21, 0)])
    foods.add("펠릿", 5, "22:00:00")
    assert foods.all() == [
        ("serving", "씨앗", 10.0, "08:00:00"), ("eating", "씨앗", 8.0, "08:30:00"),
        ("eating", "펠릿", 6.0, "20:12:00"), ("eating", "간식", 1.0, "21:00:00"),
        ("eating", "펠릿", 5.0, "22:00:00")]
    assert foods.numbers() == (20.0, 10.0, 5)
    assert foods.old_open()[1]["memo"] == "잘 먹음"


def test_stale_released_app_does_not_drop_meals(foods):
    opened = [SERVED]
    foods.old_save(opened)
    foods.add("펠릿", 6, "20:12:00")
    # 끼니가 생긴 것을 모르는 채로 저장하고, 응답을 못 받아 한 번 더 보낸다.
    for _ in range(2):
        reply = foods.old_save(opened + [EATEN])
        assert (reply["total_grams"], reply["target_grams"], reply["count"]) == (14.0, 10.0, 3)
    assert ("eating", "펠릿", 6.0, "20:12:00") in foods.all()


def test_meal_edited_in_released_app_is_not_counted_twice(foods):
    meal = foods.add("펠릿", 6, "20:12:00")
    entries = foods.old_open()
    entries[0] |= {"grams": 7.5, "memo": "남김"}
    foods.old_save(entries)
    assert foods.numbers() == (7.5, 0.0, 1)
    now = foods.api.get(f"{foods.base}/meals/").json()[0]
    assert (now["id"], now["grams"], now["memo"]) == (meal["id"], 7.5, "남김")


def test_same_entry_in_both_apps_counts_twice(foods):
    twin = old("eating", "펠릿", 6, 20, 12)
    foods.old_save([twin])
    foods.add("펠릿", 6, "20:12:00")
    foods.old_save([twin])  # 끼니를 모르는 채 다시 저장
    assert foods.numbers()[0] == 12.0
    foods.old_save(foods.old_open())
    assert foods.numbers()[0] == 12.0


def test_entry_that_comes_back_with_an_id_stays_one_meal(foods):
    """새 앱에 남아 있는 옛 화면은 id를 되돌려 보낸다."""
    foods.old_save([SERVED])
    foods.add("펠릿", 6, "20:12:00")
    foods.old_save(json.loads(foods.daily()["entries_json"]) + [EATEN])
    assert foods.numbers() == (14.0, 10.0, 3)


def test_day_saved_without_entries_keeps_its_total(foods):
    foods.api.post(f"{foods.base}/food-records/", json={"recorded_date": DAY, "total_grams": 9, "target_grams": 12})
    foods.add("펠릿", 6, "20:12:00")
    assert foods.numbers()[:2] == (15.0, 12.0)
    assert foods.all() == [("serving", "", 12.0, None), ("eating", "", 9.0, None), ("eating", "펠릿", 6.0, "20:12:00")]
    foods.old_save(foods.old_open())
    assert foods.numbers()[:2] == (15.0, 12.0)


def test_released_app_delete_empties_the_day(foods):
    foods.old_save([SERVED])
    foods.add("펠릿", 6)
    assert foods.api.delete(f"{foods.base}/food-records/by-date/{DAY}").status_code == 204
    assert foods.all() == [] and foods.daily() is None


# ── 수정과 삭제 ───────────────────────────────────────────────────────

def test_edit_and_delete_meals(foods):
    foods.old_save([SERVED])
    morning, evening = foods.add("펠릿", 6, "08:00:00", memo="남김"), foods.add("이유식", 4, "20:00:00")
    edited = foods.edit(morning["id"], "씨앗", 5.5)
    assert (edited["id"], edited["recorded_time"], edited["memo"]) == (morning["id"], "08:00:00", "남김")
    assert foods.numbers() == (9.5, 10.0, 3)
    foods.remove(evening["id"])
    foods.remove(evening["id"])
    assert foods.numbers() == (5.5, 10.0, 2)
    assert foods.old_open() == [SERVED, old("eating", "씨앗", 5.5, 8, 0, memo="남김")]


def test_nothing_is_left_of_a_day_whose_only_meal_is_deleted(foods):
    foods.remove(foods.add("펠릿", 6)["id"])
    assert foods.all() == [] and foods.daily() is None
    foods.add("펠릿", 3)
    assert foods.numbers() == (3.0, 0.0, 1)


def test_late_save_or_edit_does_not_bring_back_a_deleted_meal(foods):
    meal = foods.add("펠릿", 6)
    foods.remove(meal["id"])
    never_arrived = str(uuid4())
    foods.remove(never_arrived)
    for id in (meal["id"], never_arrived):
        r = foods.api.post(f"{foods.base}/meals/", json={
            "id": id, "recorded_date": DAY, "food_name": "펠릿", "grams": 6})
        assert r.status_code == 410
        foods.edit(id, "펠릿", 7, status=410)
    assert foods.all() == []
    foods.edit(str(uuid4()), "펠릿", 7, status=404)


def test_the_latest_meal_edit_wins_whatever_the_arrival_order(foods):
    written = ago(hours=3)
    meal = foods.add("펠릿", 6, edited_at=written)
    # 첫 저장의 응답을 못 받은 채 고친 끼니가 저장 요청으로 온다.
    foods.add("펠릿", 7, id=meal["id"], edited_at=ago(hours=2))
    assert foods.numbers()[0] == 7.0
    foods.add("펠릿", 6, id=meal["id"], edited_at=written)
    foods.edit(meal["id"], "펠릿", 5, edited_at=ago(hours=2, minutes=30))
    foods.remove(meal["id"], deleted_at=ago(hours=2, minutes=30))
    assert foods.numbers()[0] == 7.0
    foods.remove(meal["id"], deleted_at=ago(hours=1))
    assert foods.all() == []


def test_released_app_entries_can_be_edited_and_deleted(foods):
    twin = old("eating", "씨앗", 2)
    foods.old_save([SERVED, EATEN, twin, twin])
    rows = foods.api.get(f"{foods.base}/meals/").json()
    assert all(m["legacy"] and m["updated_at"] is None for m in rows) and len({m["id"] for m in rows}) == 4
    first, second, served, eaten = rows
    foods.edit(served["id"], "펠릿", 1, status=409)  # 배식은 고치지 않는다.
    edited = foods.edit(eaten["id"], "펠릿", 7)
    assert (edited["id"], edited["legacy"], edited["recorded_time"], edited["memo"]) == (
        eaten["id"], False, "08:30:00", "잘 먹음")
    foods.edit(eaten["id"], "펠릿", 7.5)  # 같은 ID로 또 고친다.
    # 똑같은 항목이 둘이어도, 같은 삭제가 두 번 와도 하나만 지운다.
    foods.remove(first["id"])
    foods.remove(first["id"])
    assert foods.numbers() == (9.5, 10.0, 3)
    assert foods.id("펠릿") == eaten["id"] and second["id"] in [
        m["id"] for m in foods.api.get(f"{foods.base}/meals/").json()]
    foods.remove(served["id"], deleted_at=ago(days=3))
    foods.remove(second["id"])
    assert foods.old_open() == [old("eating", "펠릿", 7.5, 8, 30, memo="잘 먹음")]
    assert foods.numbers() == (7.5, 0.0, 1)


def test_entry_changed_by_the_released_app_is_not_deleted_by_an_older_view(foods):
    foods.old_save([EATEN])
    seen = foods.id("씨앗")
    foods.old_save([{**EATEN, "grams": 3}])
    foods.remove(seen)
    foods.edit(seen, "펠릿", 1, status=410)
    assert foods.numbers()[0] == 3.0


def test_day_with_only_a_total_can_be_corrected(foods):
    foods.api.post(f"{foods.base}/food-records/", json={"recorded_date": DAY, "total_grams": 9, "target_grams": 12})
    eating = next(m["id"] for m in foods.api.get(f"{foods.base}/meals/").json() if m["type"] == "eating")
    foods.edit(eating, "펠릿", 8)
    assert foods.numbers() == (8.0, 12.0, 2)
    assert sorted(foods.all()) == [("eating", "펠릿", 8.0, None), ("serving", "", 12.0, None)]


def test_stale_released_app_does_not_undo_edits_or_deletions(foods):
    foods.old_save([SERVED, EATEN])
    foods.add("펠릿", 6, "20:12:00")
    foods.add("간식", 1, "21:00:00")
    opened = foods.old_open()
    foods.remove(foods.id("펠릿"))
    foods.edit(foods.id("간식"), "간식", 2)
    foods.remove(next(m["id"] for m in foods.api.get(f"{foods.base}/meals/").json() if m["type"] == "serving"))
    for _ in range(2):
        foods.old_save(opened + [old("eating", "과일", 3, 22, 0)])
        assert foods.all() == [
            ("eating", "씨앗", 8.0, "08:30:00"), ("eating", "간식", 2.0, "21:00:00"), ("eating", "과일", 3.0, "22:00:00")]
        assert foods.numbers() == (13.0, 0.0, 3)


def test_other_users_meals_cannot_be_changed(foods, new_user, new_pet):
    mine = foods.add("펠릿", 6, "20:00:00")
    stranger = new_user()
    theirs = Foods(stranger, new_pet(stranger))
    theirs.edit(mine["id"], "x", 1, status=404)
    theirs.remove(mine["id"])
    Foods(stranger, {"id": foods.base.split("/")[-1]}).remove(mine["id"], status=404)
    foods.edit(mine["id"], "펠릿", 7)
    assert foods.numbers()[0] == 7.0


def test_meals_edited_and_deleted_at_once_add_up(foods):
    ids = [foods.add("펠릿", i + 1, f"{8 + i:02}:00:00")["id"] for i in range(6)]
    with ThreadPoolExecutor(6) as pool:
        list(pool.map(lambda i: foods.remove(ids[i]) if i % 2 else foods.edit(ids[i], "펠릿", 10), range(6)))
    assert foods.numbers() == (30.0, 0.0, 3)


# ── 기존 건강 점수와 하루 합계 ────────────────────────────────────────────

def bhi(foods, day=DAY):
    r = foods.api.get(f"{foods.base}/bhi/", params={"target_date": day})
    assert r.status_code == 200, r.text
    return r.json()


def test_health_score_without_a_target_is_as_if_food_is_not_recorded(foods):
    foods.api.post(f"{foods.base}/weights/", json={"recorded_date": "2026-12-08", "weight": 40})
    before = bhi(foods)
    assert before["bhi_score"] == 60.0
    # 오늘 사료만 기록했다고 어제 점수가 0점으로 바뀌지 않는다.
    foods.add("펠릿", 6, "20:12:00")
    assert bhi(foods) == before
    assert foods.api.get(f"{foods.base}/health-summary", params={"target_date": DAY}).status_code == 200


def test_health_score_is_the_same_in_either_order(user, new_pet):
    first, second = Foods(user, new_pet(user)), Foods(user, new_pet(user))
    first.old_save([SERVED, old("eating", "씨앗", 5, 8, 30)])
    first.add("펠릿", 2, "20:12:00")
    second.add("펠릿", 2, "20:12:00")
    second.old_save([SERVED, old("eating", "씨앗", 5, 8, 30)])
    assert first.numbers() == second.numbers() == (7.0, 10.0, 3)
    assert bhi(first) == bhi(second)
    assert bhi(first)["food_score"] == 10.0


def test_eaten_amount_is_unknown_when_only_serving_is_recorded(foods, pet):
    def eaten():
        async def read():
            async with async_session_factory() as db:
                return await food_record_service.eaten_by_day(
                    db, UUID(pet["id"]), date(2026, 12, 1), date(2026, 12, 31))
        return asyncio.run(read())

    foods.old_save([SERVED])
    assert eaten() == {}
    foods.add("펠릿", 0)
    assert eaten() == {date(2026, 12, 9): 0.0}
    foods.old_save([SERVED, EATEN])
    assert eaten() == {date(2026, 12, 9): 8.0}


def test_daily_totals_tell_unknown_zero_and_missing_days_apart(user, new_user, foods, sql):
    foods.old_save([SERVED])                                  # 12/9 준 양만 적었다
    foods.add("펠릿", 0, recorded_date="2026-12-08")          # 정말 0g 먹었다
    foods.add("펠릿", 6, recorded_date="2025-01-02")
    foods.add("이유식", 1.5, recorded_date="2025-01-02")
    gone = foods.add("펠릿", 3, recorded_date="2026-12-07")
    url = f"{foods.base}/food-records/daily-totals"
    assert user.delete(f"{foods.base}/meals/{gone['id']}", params={
        "recorded_date": "2026-12-07", "deleted_at": "2030-01-01T00:00:00Z"}).status_code == 204
    # 출시된 앱에서 다 지운 날은 0인 줄만 남는다.
    user.post(f"{foods.base}/food-records/", json={
        "recorded_date": "2026-12-06", "total_grams": 0, "target_grams": 0, "count": 0, "entries_json": "[]"})
    # 항목 없이 합계만 저장된 날
    user.post(f"{foods.base}/food-records/", json={
        "recorded_date": "2026-12-05", "total_grams": 7, "target_grams": 10})

    assert user.get(url).json() == [
        {"recorded_date": "2025-01-02", "eaten_grams": 7.5},
        {"recorded_date": "2026-12-05", "eaten_grams": 7},
        {"recorded_date": "2026-12-08", "eaten_grams": 0},
        {"recorded_date": "2026-12-09", "eaten_grams": None},
    ]
    assert new_user().get(url).status_code in (403, 404)


def test_ai_context_does_not_invent_a_zero_target(user, foods, pet, fakes):
    today = date.today().isoformat()
    foods.add("펠릿", 6, recorded_date=today)
    r = user.post("/ai/encyclopedia", json={"query": "사료 양이 괜찮은가요?", "pet_id": pet["id"]})
    assert r.status_code == 200, r.text
    prompt = json.dumps(fakes.ai_requests, ensure_ascii=False, default=str)
    assert f"{today}: 6.0g" in prompt and "목표 0" not in prompt
