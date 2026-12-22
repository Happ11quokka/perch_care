"""python3 -m pytest test_model.py"""
from model import evaluate

B = (70, 80, 110, 125)
FLAT = [(t, 95 + t % 3 - 1) for t in range(30)]


def test_one_record_is_stable_with_low_accuracy():
    r = evaluate([(0, 95)], 0, breed=B)
    assert r.status == "stable" and r.accuracy < 0.05 and r.body_step == 3


def test_no_record():
    assert evaluate([], 0).score is None


def test_flat_weight():
    r = evaluate(FLAT, 29, breed=B)
    assert r.status == "stable" and r.score > 90 and r.accuracy > 0.8


def test_single_low_value_asks_to_reweigh_then_clears():
    r = evaluate(FLAT + [(30, 75)], 30)
    assert r.status == "changed" and r.reweigh
    assert evaluate(FLAT + [(30, 75), (31, 95)], 31).status == "stable"


def test_confirmed_loss():
    r = evaluate(FLAT + [(30, 86), (31, 85), (32, 85)], 32)
    assert r.status == "changed" and not r.reweigh and r.p_loss > 0.9 and r.change_7d < -0.07


def test_confirmed_gain():
    r = evaluate(FLAT + [(30, 105), (31, 106), (32, 107)], 32)
    assert r.status == "changed" and r.p_gain > r.p_loss


def test_owner_reports_no_energy():
    r = evaluate(FLAT, 29, mood="sick")
    assert r.status == "changed" and not r.reweigh


def test_food_drop_and_low_mood_add_up():
    food = [(t, 12) for t in range(27)] + [(27, 6), (28, 5), (29, 6)]
    a = evaluate(FLAT, 29, mood="bad").score
    b = evaluate(FLAT, 29, food=food).score
    c = evaluate(FLAT, 29, food=food, mood="bad")
    assert c.status == "changed" and c.score < min(a, b)


def test_growing_bird_is_not_flagged_but_losing_one_is():
    up = [(t, 60 + 1.5 * t) for t in range(20)]
    assert evaluate(up, 19, stage="post_growth").status == "stable"
    down = up + [(20, 82), (21, 79), (22, 78)]
    assert evaluate(down, 22, stage="post_growth").status == "changed"


def test_rapid_growth_only_tracks():
    r = evaluate([(t, 30 + 3 * t) for t in range(10)], 9, stage="rapid_growth", breed=B)
    assert r.status == "tracking" and r.score is None and r.body_step is None


def test_body_steps():
    got = [evaluate([(t, w) for t in range(10)], 9, breed=B).body_step for w in (66, 75, 95, 117, 135)]
    assert got == [1, 2, 3, 4, 5]


def test_steadily_overweight_bird_is_stable_but_step_5():
    r = evaluate([(t, 135) for t in range(20)], 19, breed=B)
    assert r.status == "stable" and r.body_step == 5
