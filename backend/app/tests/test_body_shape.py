"""체형 단계: 품종 참고 범위의 어디인지, 언제 보여 주는지, 측정 한 번에 흔들리지 않는지."""
from app.services import body_shape
from app.tests.test_health_state import FLAT, bird, clock  # noqa: F401 (픽스처)


def shape(b):
    return b.state()["body_shape"]


def under_review(breed):
    return (breed["search_names"][1], breed["breed_variant"]) in body_shape.UNDER_REVIEW  # [1]은 영어 이름


# ── 다섯 단계 ──────────────────────────────────────────────────────────

def test_five_steps_and_the_range_they_come_from(bird):
    """왕관앵무 70/80/110/125. 경계값은 3단계에 가까운 쪽이고, 범위를 아무리 벗어나도 1과 5다."""
    steps = {w: shape(bird().weigh(w))["step"] for w in (20, 69, 70, 79, 80, 110, 111, 125, 126, 400)}
    assert steps == {20: 1, 69: 1, 70: 2, 79: 2, 80: 3, 110: 3, 111: 4, 125: 4, 126: 5, 400: 5}
    assert shape(bird().weigh(95)) == {
        "step": 3, "unavailable": None, "weight": 95, "weights_used": 1,
        "reference": {"min": 70, "ideal_min": 80, "ideal_max": 110, "max": 125},
    }


def test_steadily_plump_bird_is_stable_but_step_5(bird):
    s = bird().weigh(*[135] * 20).state()
    assert s["message"] == "stable" and s["body_shape"]["step"] == 5


def test_every_breed_in_the_table_has_all_five_steps(user, bird):
    for breed in user.get("/breed-standards/").json():
        if under_review(breed):
            continue
        low, ideal_low, ideal_high, high = (
            breed[f"weight_{k}_g"] for k in ("min", "ideal_min", "ideal_max", "max"))
        weights = (low - 1, (low + ideal_low) / 2, (ideal_low + ideal_high) / 2, (ideal_high + high) / 2, high + 1)
        steps = [shape(bird(breed=breed["id"]).weigh(w))["step"] for w in weights]
        assert steps == [1, 2, 3, 4, 5], breed["display_name"]


# ── 언제 보여 주는지 ─────────────────────────────────────────────────────

def test_no_step_without_a_known_adult_breed_and_weight(bird):
    for b, why in (
        (bird(stage="rapid_growth").weigh(*FLAT), "growing"),
        (bird(stage="post_growth").weigh(*FLAT), "growing"),
        (bird(breed=False).weigh(*FLAT), "no_reference"),
        (bird(stage=None).weigh(*FLAT), "age_unknown"),
        (bird(), "no_recent_weight"),
        (bird().weigh(95, last_ago=91), "no_recent_weight"),
    ):
        s = shape(b)
        assert (s["step"], s["weight"], s["unavailable"]) == (None, None, why)
    assert shape(bird().weigh(95, last_ago=90))["step"] == 3


def test_age_decides_not_an_old_answer(bird):
    """생일을 알면 나이로 본다. 왕관앵무는 6개월부터 성체다."""
    def born(day):
        return shape(bird(stage=None, birth_date=day, birth_precision="day").weigh(95))
    assert born("2026-06-10")["unavailable"] == "growing"
    assert born("2026-06-09")["step"] == 3


def test_breeds_under_review_get_a_trend_not_a_step(user, bird, monkeypatch):
    """표가 의심스러운 품종의 정상인 새에게 말랐거나 통통하다고 하지 않는다. 목록에서 지우면 단계가 나온다."""
    breeds = [b for b in user.get("/breed-standards/").json() if under_review(b)]
    assert len(breeds) == len(body_shape.UNDER_REVIEW)  # 표에 없는 이름이 섞이지 않았다
    hidden = {b["search_names"][1] for b in breeds}
    assert {"Eclectus", "African Grey", "Monk Parakeet", "Indian Ringneck", "Alexandrine Parakeet", "Caique",
            "Lineolated Parakeet"} <= hidden
    assert not hidden & {"Cockatiel", "Lovebird", "Green-cheeked Conure", "Sun Conure", "Senegal Parrot"}
    assert {b["breed_variant"] for b in breeds if b["search_names"][1] == "Budgerigar"} == {"standard", "exhibition"}
    for breed in breeds:
        for stage in ("adult", None):
            s = bird(breed=breed["id"], stage=stage).weigh(*[breed["weight_max_g"] + 20] * 5).state()
            assert s["message"] == "stable"
            assert s["body_shape"] == {"step": None, "unavailable": "reference_under_review", "weight": None,
                                       "weights_used": 0, "reference": None}
    monkeypatch.setattr(body_shape, "UNDER_REVIEW", {})
    assert shape(bird(breed=breeds[0]["id"]).weigh(breeds[0]["weight_max_g"] + 20))["step"] == 5


def test_broken_breed_row_gives_no_step(bird, sql):
    sql("UPDATE breed_standards SET weight_ideal_min_g = 130 WHERE breed_name_en = 'Cockatiel'")
    assert shape(bird().weigh(95))["unavailable"] == "no_reference"


# ── 한 번의 측정에 흔들리지 않는다 ───────────────────────────────────────────

def test_one_mistyped_weight_does_not_move_the_step(bird):
    for typo in (9.5, 60, 140, 950):
        assert shape(bird().weigh(*[95] * 5, typo))["step"] == 3
        assert shape(bird().weigh(*[95] * 5, typo, 95))["step"] == 3


def test_real_change_moves_the_step(bird):
    s = shape(bird().weigh(*[95] * 10, 118, 118, 119))
    assert (s["step"], s["weight"], s["weights_used"]) == (4, 118, 5)


def test_rarely_weighed_bird_uses_older_weights(bird):
    b = bird()
    for ago, grams in ((80, 95), (50, 96), (20, 140)):
        b.weigh(grams, last_ago=ago)
    assert shape(b)["step"] == 3


def test_step_holds_near_a_boundary(bird):
    """평소 109~111g으로 경계(110)를 오가는 새. 어느 쪽에서 왔는지에 따라 그 단계에 머문다."""
    near = [109, 111, 112, 109, 111, 111, 109, 112]
    for days in range(1, len(near) + 1):
        assert shape(bird().weigh(*[105] * 5, *near[:days]))["step"] == 3
        assert shape(bird().weigh(*[116] * 5, *near[:days]))["step"] == 4


# ── 기존 값과의 구분 ─────────────────────────────────────────────────────

def test_released_level_is_untouched(bird):
    """기존 점수의 5는 가장 좋음, 새 단계의 5는 과체중이다."""
    b = bird().weigh(*[95] * 10)
    assert 0 <= b.api.get(f"{b.base}/bhi/", params={"target_date": "2026-12-09"}).json()["wci_level"] <= 5
    assert b.state()["body_shape"]["step"] == 3 and "wci_level" not in b.state()


def test_pet_response_has_a_language_free_breed_key(bird):
    assert bird().api.get("/pets/active").json()["breed_key"] == "Cockatiel"
    assert bird(breed=False).api.get("/pets/active").json()["breed_key"] is None
