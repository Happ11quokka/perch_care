"""건강 상태 API. 앞부분은 docs/research/health-score-model의 사례와 같은 기록을 API로 넣는다.

체형 단계는 test_body_shape.py.
"""
import json
from datetime import date, datetime, timedelta, timezone
from uuid import uuid4

import pytest

from app.services import health_state_service

TODAY = date(2026, 12, 9)
FLAT = [95 + t % 3 - 1 for t in range(30)]


@pytest.fixture(autouse=True)
def clock(monkeypatch):
    """서버의 지금. clock(2026, 12, 9, 16)처럼 UTC로 바꾼다."""
    def set_to(*when):
        monkeypatch.setattr(health_state_service, "_now", lambda: datetime(*when, tzinfo=timezone.utc))
    set_to(2026, 12, 9, 12)
    return set_to


class Bird:
    """한 새의 기록을 저장하고 상태를 읽는다. ago는 며칠 전인지다."""

    def __init__(self, api, new_pet, stage="adult", breed=True, **fields):
        if breed is True:
            breeds = api.get("/breed-standards/").json()
            breed = next(b["id"] for b in breeds if b["weight_min_g"] == 70)  # 왕관앵무 70/80/110/125
        if breed:
            fields["breed_id"] = breed
        self.api = api
        self.base = f"/pets/{new_pet(api, growth_stage=stage, **fields)['id']}"

    def _save(self, path, ago, **body):
        r = self.api.post(f"{self.base}/{path}/", json={"recorded_date": str(TODAY - timedelta(days=ago)), **body})
        assert r.status_code == 201, r.text

    def weigh(self, *grams, last_ago=0):
        """마지막 값이 last_ago일 전이 되도록 하루에 하나씩."""
        for i, weight in enumerate(reversed(grams)):
            self._save("weights", last_ago + i, weight=weight)
        return self

    def eat(self, *grams, last_ago=0, target=0, count=1):
        for i, total in enumerate(reversed(grams)):
            self._save("food-records", last_ago + i, total_grams=total, target_grams=target, count=count)
        return self

    def eat_nothing(self, ago, served=0):
        """출시된 앱에서 먹은 양을 0g으로 적은 날. served는 함께 적은 준 양이다."""
        entries = [{"foodName": "펠릿", "type": "eating", "grams": 0}]
        if served:
            entries.append({"foodName": "펠릿", "type": "serving", "grams": served})
        self._save("food-records", ago, total_grams=0, target_grams=served, count=len(entries),
                   entries_json=json.dumps(entries))
        return self

    def feel(self, mood, ago=0):
        self._save("daily-records", ago, mood=mood)
        return self

    def state(self):
        r = self.api.get(f"{self.base}/health-state/")
        assert r.status_code == 200, r.text
        return r.json()


@pytest.fixture
def bird(user, new_pet):
    return lambda **fields: Bird(user, new_pet, **fields)


# ── 기준 구현의 사례 ───────────────────────────────────────────────

def test_one_record_is_stable_with_low_accuracy(bird):
    s = bird().weigh(95).state()
    assert s["status"] == "stable" and s["accuracy"] < 0.05


def test_no_record(bird):
    s = bird().state()
    assert s["probabilities"] is None and s["accuracy"] is None and s["last_weight"] is None


def test_flat_weight(bird):
    s = bird().weigh(*FLAT).state()
    assert s["status"] == "stable" and s["probabilities"]["stable"] > 0.9 and s["accuracy"] > 0.8


def test_single_low_value_asks_to_reweigh_then_clears(bird):
    low = bird().weigh(*FLAT, 75).state()
    assert low["status"] == "changed" and low["reweigh"] and low["message"] == "reweigh"
    assert bird().weigh(*FLAT, 75, 95).state()["status"] == "stable"


def test_confirmed_loss(bird):
    s = bird().weigh(*FLAT, 86, 85, 85).state()
    assert s["status"] == "changed" and not s["reweigh"] and s["message"] == "changed"
    assert s["probabilities"]["weight_loss"] > 0.9 and s["change_7d"] < -0.07


def test_confirmed_gain(bird):
    s = bird().weigh(*FLAT, 105, 106, 107).state()
    assert s["status"] == "changed" and s["probabilities"]["weight_gain"] > s["probabilities"]["weight_loss"]


def test_owner_reports_no_energy(bird):
    s = bird().weigh(*FLAT).feel("sick").state()
    assert s["status"] == "changed" and not s["reweigh"] and s["no_energy"]


def test_meals_of_the_new_app_count_as_food(bird):
    b = bird().weigh(*FLAT)
    for ago, grams in enumerate([6, 5, 6] + [12] * 14):
        b._save("meals", ago, id=str(uuid4()), food_name="펠릿", grams=grams)
    assert b.state()["food_change"] == pytest.approx(bird().weigh(*FLAT).eat(*[12] * 14, 6, 5, 6).state()["food_change"])
    assert b.state()["food_change"] < -0.4


def test_food_drop_and_low_mood_add_up(bird):
    food = [12] * 14 + [6, 5, 6]
    low_mood = bird().weigh(*FLAT).feel("bad").state()
    less_food = bird().weigh(*FLAT).eat(*food).state()
    both = bird().weigh(*FLAT).eat(*food).feel("bad").state()
    assert both["status"] == "changed"
    assert both["probabilities"]["stable"] < min(s["probabilities"]["stable"] for s in (low_mood, less_food))


def test_growing_bird_is_not_flagged_but_losing_one_is(bird):
    up = [60 + 1.5 * t for t in range(20)]
    assert bird(stage="post_growth").weigh(*up).state()["status"] == "stable"
    assert bird(stage="post_growth").weigh(*up, 82, 79, 78).state()["status"] == "changed"


def test_rapid_growth_only_tracks(bird):
    s = bird(stage="rapid_growth").weigh(*[30 + 3 * t for t in range(10)]).state()
    assert s["status"] == s["message"] == "tracking"
    assert s["probabilities"] is None and s["change_7d"] is None


# ── 언제나 지키는 것 ────────────────────────────────────────────────────

def test_no_energy_is_always_reported(bird):
    """모델이 기운을 보지 않는 급성장기와 체중 기록이 없는 새도 마찬가지다."""
    for b in (bird(), bird(stage="rapid_growth").weigh(30, 33, 36)):
        assert b.feel("sick").state()["message"] == "changed"


def test_ten_percent_drop_is_always_reported(bird):
    for stage in ("adult", "post_growth", "rapid_growth"):
        s = bird(stage=stage).weigh(*[100] * 7, 90).state()
        assert s["status"] == "changed" and s["big_weight_drop"], stage
    assert not bird().weigh(*[100] * 7, 97).state()["big_weight_drop"]


# ── 크게 줄어든 뒤 (자세한 경우는 docs/research/health-score-model/test_drops.py) ──────

def test_bird_that_stays_light_is_not_called_stable(bird):
    """며칠 지나 최근 체중이 모두 낮아져도, 줄기 전의 평소와 비교한다."""
    b = bird().weigh(*[95] * 14, last_ago=6).weigh(75, last_ago=5)
    assert b.state()["message"] == "reweigh"
    b.weigh(75, last_ago=4)
    for ago in (4, 3, 2, 1, 0):
        s = b.weigh(75, last_ago=ago).state()
        assert s["message"] == "changed" and s["big_weight_drop"] and not s["reweigh"], ago


def test_drop_ends_when_the_weight_comes_back(bird):
    b = bird().weigh(*[95] * 14, 75, 75, 95, 95, 95, 95, 95, last_ago=1)
    s = b.state()
    assert (s["message"], s["notice"]) == ("reweigh", "big_drop_returning")  # 돌아온 지 아직 나흘째다
    assert not b.weigh(95).state()["big_weight_drop"]


def test_a_ten_percent_loss_held_for_120_days_is_still_shown(bird):
    b = bird().weigh(*[95] * 14, last_ago=120)
    for ago in range(119, -1, -7):
        b.weigh(84, last_ago=ago)
    s = b.state()
    assert (s["message"], s["notice"], s["big_weight_drop"]) == ("changed", "big_drop_held", True)
    assert s["change_from_usual"] == pytest.approx(-11 / 95)


def test_a_drop_is_still_shown_after_the_owner_stopped_weighing(bird):
    s = bird().weigh(*[95] * 14, 84, 84, last_ago=200).state()
    assert (s["message"], s["notice"]) == ("changed", "big_drop")
    assert (s["last_weight"], s["last_weight_date"]) == (84, str(TODAY - timedelta(days=200)))
    assert s["immediate_alert"]["low_days"] == 2


def test_eating_more_than_usual_is_not_worse(bird):
    usual, more = (bird().weigh(*FLAT).eat(*[5] * 14, grams, grams, grams).state() for grams in (5, 25))
    assert more["food_change"] > 3.9 and more["status"] == "stable"
    assert more["probabilities"] == usual["probabilities"]


# ── 없는 기록은 나쁜 기록이 아니다 ─────────────────────────────────────────

def test_days_without_eaten_amount_are_not_zero_grams(bird):
    """출시된 앱은 준 양만 적은 날과 모두 지운 날도 먹은 양 0으로 보낸다."""
    alone = bird().weigh(*FLAT).state()
    for unknown in ({"target": 12, "count": 1}, {"target": 0, "count": 0}):
        s = bird().weigh(*FLAT).eat(*[12] * 14, last_ago=3).eat(0, 0, 0, **unknown).state()
        assert s["food_change"] is None and s["probabilities"] == alone["probabilities"]


@pytest.mark.parametrize("served", [0, 12])
def test_bird_that_ate_nothing_is_reported(bird, served):
    b = bird().weigh(*FLAT).eat(*[12] * 14, last_ago=3)
    for ago in range(3):
        b.eat_nothing(ago, served)
    s = b.state()
    assert s["food_change"] < -0.9 and s["status"] == "changed"


def test_first_meal_of_today_is_not_a_drop(bird):
    """하루 세 번 적는 사람이 오늘 한 번만 적었다."""
    b = bird().weigh(*FLAT).eat(*[12] * 14, last_ago=3, count=3).eat(3, count=1)
    assert b.state()["status"] == "stable"
    assert b.eat(3, count=3).state()["status"] == "changed"


def test_old_or_unknown_mood_is_ignored(bird):
    s = bird().weigh(*FLAT).feel("sick", ago=3).feel("sleepy").state()
    assert s["recent_mood"] is None and s["status"] == "stable"


def test_latest_mood_counts(bird):
    assert bird().weigh(*FLAT).feel("sick", ago=1).feel("good").state()["status"] == "stable"


def test_few_records_ask_for_more_instead_of_saying_stable(bird):
    b = bird()
    assert (b.state()["message"], b.state()["records_needed"]) == ("need_records", 4)
    s = b.weigh(95, 96, 95).state()
    assert (s["message"], s["records_needed"]) == ("need_records", 1)
    assert b.weigh(95, 96, 95, 95).state()["message"] == "stable"


def test_records_of_the_last_two_weeks_decide_whether_it_can_be_compared(bird):
    """오래 잰 새도 요즘 거의 재지 않았으면 비슷하다고 하지 않는다. 달라진 것은 그래도 알린다."""
    b = bird().weigh(*[95] * 30, last_ago=20)
    assert (b.state()["message"], b.state()["records_needed"]) == ("need_records", 4)
    b.weigh(95, last_ago=5)
    assert (b.state()["message"], b.state()["records_needed"]) == ("need_records", 3)
    b.weigh(80, 80)
    assert b.state()["message"] == "changed"


# ── 새 정보 ────────────────────────────────────────────────────────────

def test_unknown_stage_still_gets_a_state(bird):
    s = bird(stage=None).weigh(*FLAT, 86, 85, 85).state()
    assert s["growth_stage"] is None and s["status"] == "changed"


def test_young_bird_of_unknown_species_only_gets_a_trend(bird):
    """이유하는 나이도 다 자라는 나이도 모른다. 느는 것은 알리지 않고 크게 줄면 알린다."""
    def young():
        return bird(stage=None, breed=False, birth_precision="day", birth_date=str(TODAY - timedelta(days=100)))

    s = young().weigh(*[60 + 1.5 * t for t in range(20)]).state()
    assert (s["growth_stage"], s["message"]) == (None, "tracking")
    assert young().weigh(*[60 + 1.5 * t for t in range(20)], 75, 75).state()["notice"] == "big_drop"
    grown = bird(stage=None, breed=False, birth_precision="day", birth_date=str(TODAY - timedelta(days=800)))
    assert grown.weigh(*FLAT).state()["message"] == "stable"


def test_chick_that_stops_gaining_is_reported(bird):
    b = bird(stage="rapid_growth").weigh(*[30 + 3 * t for t in range(10)], 57, 57, 57)
    assert (b.state()["message"], b.state()["notice"]) == ("changed", "not_gaining")


@pytest.mark.parametrize("gender, said", [("male", "fast_gain"), ("female", "fast_gain_maybe_egg"), (None, "fast_gain_maybe_egg")])
def test_fast_gain_mentions_an_egg_only_when_it_can_be_one(bird, gender, said):
    fields = {"gender": gender} if gender else {}
    assert bird(**fields).weigh(*FLAT, 107, 107).state()["notice"] == said


def test_eating_as_usual_while_losing_is_said(bird):
    s = bird().weigh(*FLAT, 80, 80).eat(*[12] * 17).state()
    assert s["eating_but_losing"] and s["food_change"] == pytest.approx(0)
    assert not bird().weigh(*FLAT).eat(*[12] * 17).state()["eating_but_losing"]


def test_change_over_months_is_told(bird):
    b = bird().weigh(*[100] * 14, last_ago=60)
    for ago in range(56, 7, -7):
        b.weigh(100 - 9 * (60 - ago) / 53, last_ago=ago)
    s = b.weigh(*[91] * 7).state()
    assert (s["notice"], s["compared_months"], s["change_from_usual"]) == ("slowly_losing", 2, None)
    assert s["change_from_months_ago"] == pytest.approx(-0.09)
    assert bird().weigh(*FLAT).state()["change_from_months_ago"] is None


# ── 오늘 ──────────────────────────────────────────────────────────────

def test_today_follows_the_owners_timezone(user, bird, clock):
    clock(2026, 12, 8, 16)  # 서울은 12월 9일 새벽 1시
    b = bird().weigh(95)
    user.put("/users/me/notification-settings", json={"timezone": "Asia/Seoul"})
    s = b.state()
    assert (s["as_of"], s["last_weight_date"]) == ("2026-12-09", "2026-12-09")
    user.put("/users/me/notification-settings", json={"timezone": "America/New_York"})
    s = b.state()
    assert (s["as_of"], s["last_weight_date"]) == ("2026-12-08", None)


def test_unknown_timezone_still_counts_this_mornings_record(bird, clock):
    clock(2026, 12, 8, 16)
    b = bird().weigh(95, last_ago=1)
    assert b.state()["as_of"] == "2026-12-08"
    s = b.weigh(80).state()
    assert (s["as_of"], s["last_weight"]) == ("2026-12-09", 80)


# ── 그 밖 ─────────────────────────────────────────────────────────────

def test_other_users_bird_is_not_found(bird, new_user):
    assert new_user().get(f"{bird().base}/health-state/").status_code == 404


def test_nonsense_values_from_the_released_app_do_not_break_it(bird):
    b = bird().weigh(0, -5, 1e300, *FLAT[:7]).eat(*[0.005] * 14, last_ago=3).eat(90000)
    assert b.state()["last_weight"] == 94


# ── 연결이 없을 때 앱이 바로 알릴 기준 ──────────────────────────────────

@pytest.mark.parametrize("stage", ["adult", "post_growth", "rapid_growth"])
@pytest.mark.parametrize("before, low, high", [
    ([100] * 7, 90, 90.1),
    ([40.0, 40.3, 39.8, 40.1], 36, 36.3),
    ([95] * 14 + [75] * 3, 190, None),  # 줄어든 채면 무엇을 재도 아직 끝나지 않는다. 가장 무거운 기록의 두 배
])
def test_alert_weight_is_where_the_drop_begins(bird, stage, before, low, high):
    b = bird(stage=stage).weigh(*before, last_ago=1)
    alert = b.state()["immediate_alert"]
    assert alert["moods"] == ["sick"]
    if high:
        assert low <= alert["weight"] < high
    else:
        assert alert["weight"] == low
    assert b.weigh(alert["weight"]).state()["big_weight_drop"]
    if high:
        assert not b.weigh(alert["weight"] + 0.1).state()["big_weight_drop"]
    # 오늘 잰 값은 기준을 바꾸지 않는다.
    assert b.state()["immediate_alert"] == alert


def test_no_alert_weight_without_earlier_records(bird):
    assert bird().state()["immediate_alert"]["weight"] is None
    assert bird().weigh(95).state()["immediate_alert"]["weight"] is None

