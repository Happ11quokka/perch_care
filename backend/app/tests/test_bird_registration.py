"""새 등록: 가족이 된 날, 생일을 아는 정도, 나이로 계산하는 성장 단계."""
from concurrent.futures import ThreadPoolExecutor
from datetime import date, timedelta
from uuid import uuid4

import pytest

from app.services.growth_stage import STAGE_AGES

TODAY = date.today()
YEAR = 365


def ago(days: int) -> str:
    return (TODAY - timedelta(days=days)).isoformat()


@pytest.fixture
def breeds(user) -> dict[str, dict]:
    rows = user.get("/breed-standards/", headers={"Accept-Language": "en"}).json()
    return {row["display_name"]: row for row in rows}


@pytest.fixture
def register(user, breeds):
    def make(breed: str | None = None, **fields) -> dict:
        body = {"name": "망고", "species": "bird", **fields}
        if breed:
            body |= {"breed": breed, "breed_id": breeds[breed]["id"]}
        r = user.post("/pets/", json=body)
        assert r.status_code == 201, r.text
        return r.json()

    return make


def approximate(earliest: int | None, latest: int) -> dict:
    return {"birth_precision": "approximate", "birth_date_latest": ago(latest),
            **({} if earliest is None else {"birth_date_earliest": ago(earliest)})}


UNDER_1, ONE_TO_3, OVER_3 = approximate(YEAR, 0), approximate(3 * YEAR, YEAR), approximate(None, 3 * YEAR)


# ── 저장 ─────────────────────────────────────────────────────────────

def test_minimum_registration(register):
    """종·성별·가족이 된 날을 몰라도 등록된다."""
    bird = register(**ONE_TO_3)
    assert (bird["breed"], bird["breed_id"], bird["gender"], bird["adoption_date"]) == (None, None, None, None)


def test_approximate_age_is_kept_as_a_period(user, register):
    bird = register("Cockatiel", adoption_date=ago(100), gender="female", **ONE_TO_3)
    saved = user.get(f"/pets/{bird['id']}").json()
    assert saved["birth_date"] is None  # 지어낸 생일을 출시된 앱과 보고서에 보여 주지 않는다
    assert (saved["birth_precision"], saved["birth_date_earliest"], saved["birth_date_latest"]) == \
        ("approximate", ago(3 * YEAR), ago(YEAR))
    assert (saved["adoption_date"], saved["gender"]) == (ago(100), "female")


def test_month_only_birthday(register):
    bird = register(birth_precision="month", birth_date="2025-08-17")
    assert (bird["birth_date"], bird["birth_precision"]) == ("2025-08-01", "month")
    assert bird["birth_date_earliest"] is None


@pytest.mark.parametrize("birth", [
    {"birth_precision": "approximate"},
    {"birth_precision": "approximate", "birth_date_latest": "2025-01-01", "birth_date": "2024-01-01"},
    {"birth_precision": "approximate", "birth_date_earliest": "2025-02-01", "birth_date_latest": "2025-01-01"},
    {"birth_precision": "approximate", "birth_date_latest": ago(-2)},
    {"birth_precision": "day", "birth_date": ago(-2)},
    {"birth_precision": "month"},
    {"birth_precision": "week", "birth_date": "2025-01-01"},
    {"birth_date_latest": "2025-01-01"},
])
def test_contradictory_birth_is_rejected(user, birth):
    assert user.post("/pets/", json={"name": "망고", "species": "bird", **birth}).status_code == 422


# ── 출시된 앱에서 고칠 때 ─────────────────────────────────────────────

def test_released_app_edit_keeps_birth_details(user, register):
    """출시된 앱은 받은 생일을 그대로 다시 보낸다."""
    month = register(birth_precision="month", birth_date="2025-08-01")
    r = user.put(f"/pets/{month['id']}", json={"name": "망고2", "birth_date": "2025-08-01"}).json()
    assert (r["name"], r["birth_precision"]) == ("망고2", "month")

    rough = register(**ONE_TO_3)
    r = user.put(f"/pets/{rough['id']}", json={"name": "망고3"}).json()
    assert (r["birth_precision"], r["birth_date_latest"]) == ("approximate", ago(YEAR))


def test_released_app_birthday_replaces_rough_age(user, register):
    bird = register("Cockatiel", **ONE_TO_3)
    r = user.put(f"/pets/{bird['id']}", json={"birth_date": ago(30)}).json()
    assert (r["birth_date"], r["birth_precision"]) == (ago(30), "day")
    assert (r["birth_date_earliest"], r["birth_date_latest"]) == (None, None)
    assert r["current_growth_stage"] == "rapid_growth"


def test_changing_precision_replaces_birthday(user, register):
    bird = register(birth_precision="day", birth_date=ago(50))
    r = user.put(f"/pets/{bird['id']}", json=OVER_3).json()
    assert (r["birth_date"], r["birth_precision"], r["birth_date_latest"]) == (None, "approximate", ago(3 * YEAR))


# ── 성장 단계 ─────────────────────────────────────────────────────────

@pytest.mark.parametrize("breed, days, stage", [
    ("Lovebird", 52, "rapid_growth"),
    ("Lovebird", 60, "post_growth"),
    ("Lovebird", 170, "post_growth"),
    ("Lovebird", 190, "adult"),
    ("Cockatiel", 65, "rapid_growth"),  # 이유 나이는 70일 그대로다
    ("Cockatiel", 75, "post_growth"),
    ("African Grey", 110, "rapid_growth"),
    ("African Grey", 350, "post_growth"),
    ("African Grey", 370, "adult"),
    (None, 100, None),  # 종을 모르면 이유하는 나이도 다 자라는 나이도 모른다
    (None, 300, None),
    (None, 2 * YEAR, None),
])
def test_stage_from_age(register, breed, days, stage):
    bird = register(breed, birth_precision="day", birth_date=ago(days))
    assert bird["current_growth_stage"] == stage
    assert bird["growth_stage"] is None  # 계산한 값은 저장하지 않는다


@pytest.mark.parametrize("breed, birth, stage", [
    ("Cockatiel", UNDER_1, "post_growth"),  # 이유 전일 수도 성체일 수도 있어 단정하지 않는다
    ("Cockatiel", ONE_TO_3, "adult"),
    ("African Grey", UNDER_1, "post_growth"),
    ("African Grey", ONE_TO_3, "adult"),
    (None, ONE_TO_3, None),
])
def test_stage_from_rough_age(register, breed, birth, stage):
    assert register(breed, **birth)["current_growth_stage"] == stage


def test_stage_moves_on_as_time_passes(user, register):
    """1살 미만으로 등록한 새도 때가 되면 성체가 된다."""
    bird = register("Cockatiel", **approximate(YEAR + 300, 300))
    assert bird["current_growth_stage"] == "adult"
    assert [p["current_growth_stage"] for p in user.get("/pets/").json()] == ["adult"]
    assert user.get("/pets/active").json()["current_growth_stage"] == "adult"


def test_every_breed_has_stage_ages(sql):
    names = {row["breed_name_en"] for row in sql("SELECT breed_name_en FROM breed_standards")}
    assert names == set(STAGE_AGES)
    assert {ages.adult_months for ages in STAGE_AGES.values()} == {6, 12}


@pytest.mark.parametrize("breed, days, stage", [
    ("Cockatiel", 200, "post_growth"), ("Cockatiel", 300, "adult"),
    ("Lovebird", 250, "post_growth"),
    ("African Grey", 2 * YEAR, "post_growth"), ("African Grey", 4 * YEAR, "adult"),
    (None, 100, "rapid_growth"), (None, 300, "post_growth"), (None, 2 * YEAR, "adult"),
])
def test_health_score_keeps_the_old_ages(user, register, breed, days, stage):
    """출시된 앱의 점수와 AI는 성체 나이를 바꾸기 전과 같은 단계를 쓴다."""
    bird = register(breed, birth_precision="day", birth_date=ago(days))
    assert user.get(f"/pets/{bird['id']}/bhi/").json()["growth_stage"] == stage


# ── 이미 있던 새 ──────────────────────────────────────────────────────

def test_existing_bird_keeps_its_values(user, register):
    """출시된 앱이 등록한 새: 저장된 단계도 건강 점수의 단계도 그대로다."""
    def score_stage(bird):
        return user.get(f"/pets/{bird['id']}/bhi/").json()["growth_stage"]

    chosen = register("Cockatiel", birth_date=ago(3 * YEAR), growth_stage="rapid_growth")
    assert (chosen["growth_stage"], score_stage(chosen)) == ("rapid_growth", "rapid_growth")
    assert chosen["current_growth_stage"] == "adult"
    assert chosen["birth_precision"] is None

    unset = register(birth_date=ago(100))
    assert (unset["growth_stage"], score_stage(unset)) == (None, "adult")

    no_birthday = register(growth_stage="post_growth")
    assert no_birthday["current_growth_stage"] == "post_growth"
    assert register()["current_growth_stage"] is None


def test_health_score_follows_age_of_newly_registered_bird(user, register):
    bird = register("Lovebird", birth_precision="day", birth_date=ago(100))
    url = f"/pets/{bird['id']}/bhi/"
    assert user.get(url).json()["growth_stage"] == "post_growth"
    # 지난 날짜의 점수는 그날의 단계로 계산한다.
    assert user.get(url, params={"target_date": ago(60)}).json()["growth_stage"] == "rapid_growth"


def test_registering_does_not_change_other_birds(user, register):
    before = register("Cockatiel", birth_date="2024-05-01", gender="male", growth_stage="adult")
    register("Lovebird", **UNDER_1)
    after = user.get(f"/pets/{before['id']}").json()
    ignored = {"is_active", "updated_at"}  # 새로 등록한 새가 활성 새가 된다
    assert {k: v for k, v in after.items() if k not in ignored} == \
        {k: v for k, v in before.items() if k not in ignored}


# ── 앵박사와 보고서 ───────────────────────────────────────────────────

def test_assistant_knows_age_is_rough(user, register, fakes):
    bird = register("Cockatiel", **approximate(18 * 30, 6 * 30))
    user.post("/ai/encyclopedia", json={"query": "How old is my bird?", "pet_id": bird["id"]})
    assert any("about 6-18 months (owner's estimate)" in str(m["content"]) for r in fakes.ai_requests for m in r["messages"])


def test_report_shows_only_known_month(client, user, register):
    bird = register(birth_precision="month", birth_date="2025-08-01")
    share_url = user.post(f"/reports/share/vet-summary/{bird['id']}").json()["share_url"]
    page = client.get(share_url[share_url.index("/reports/"):]).text
    assert "2025-08생" in page and "2025-08-01" not in page


# ── 종 목록 ───────────────────────────────────────────────────────────

def test_species_list_for_registration(user):
    rows = user.get("/breed-standards/", headers={"Accept-Language": "ko"}).json()
    popular = sorted((r for r in rows if r["popular_rank"]), key=lambda r: r["popular_rank"])
    assert [r["display_name"] for r in popular] == \
        ["모란앵무", "왕관앵무", "퀘이커앵무", "사랑앵무 (standard)", "녹색볼코뉴어", "태양코뉴어"]
    conure = next(r for r in rows if r["display_name"] == "녹색볼코뉴어")
    assert {"그린칙 코뉴어", "Green-cheeked Conure", "绿颊锥尾鹦鹉"} <= set(conure["search_names"])


def test_sending_the_same_bird_again_leaves_one_bird(user, new_user):
    """앱이 만든 id로 다시 보내면 한 마리이고, 그사이 고친 답이 남는다."""
    bird = {"id": str(uuid4()), "name": "콩이", "species": "bird"}
    assert user.post("/pets/", json=bird).status_code == 201
    again = user.post("/pets/", json={**bird, "gender": "female"})
    assert (again.status_code, again.json()["id"], again.json()["gender"]) == (201, bird["id"], "female")
    assert [p["id"] for p in user.get("/pets/").json()] == [bird["id"]]
    other = new_user()
    assert other.post("/pets/", json={**bird, "name": "다른 새"}).status_code == 409
    assert user.get(f"/pets/{bird['id']}").json()["name"] == "콩이"


def test_one_bird_is_active_after_switching_on_two_phones_at_once(user, new_pet):
    birds = [new_pet(user)["id"] for _ in range(4)]
    with ThreadPoolExecutor(4) as pool:
        for _ in range(5):
            done = pool.map(lambda bird: user.put(f"/pets/{bird}/activate").status_code, birds)
            assert set(done) == {200}
    assert sum(p["is_active"] for p in user.get("/pets/").json()) == 1
    assert user.get("/pets/active").status_code == 200


def test_the_latest_of_two_active_birds_is_shown(user, new_pet, sql):
    """전에 둘이 활성으로 남은 사용자."""
    first, second = new_pet(user), new_pet(user)
    sql("UPDATE pets SET is_active = true")
    sql(f"UPDATE pets SET updated_at = now() + interval '1 hour' WHERE id = '{first['id']}'")
    assert user.get("/pets/active").json()["id"] == first["id"]


def test_a_name_longer_than_its_column_is_refused(user, pet):
    """앱은 50자까지 쓰게 하고, 서버는 출시된 앱이 보내는 100자까지 받는다."""
    assert user.post("/pets/", json={"name": "콩" * 100, "species": "bird"}).status_code == 201
    assert user.post("/pets/", json={"name": "콩" * 101, "species": "bird"}).status_code == 422
    assert user.put(f"/pets/{pet['id']}", json={"name": "콩" * 101}).status_code == 422
    assert user.put("/users/me/profile", json={"nickname": "나" * 101}).status_code == 422
