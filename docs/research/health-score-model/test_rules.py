"""알림 규칙 하나마다 하나 이상: python3 -m pytest test_rules.py. 크게 줄어든 뒤는 test_drops.py."""
import pytest

from model import Care, Params, alert_limits, evaluate

FLAT = [(t, 100 + (t % 3 - 1) * 0.5) for t in range(1, 101)]       # 100일째까지 100g


def after(*grams, start=101):
    return FLAT + [(start + i, w) for i, w in enumerate(grams)]


def result(weights, **kw):
    return evaluate(weights, kw.pop("today", weights[-1][0]), **kw)


def notice(weights, **kw):
    return result(weights, **kw).notice


# ── 1. 표시하면 끝나고, 그 뒤 다시 줄면 새로 알린다 ──────────────────────────────

@pytest.mark.parametrize("kind", ("vet_seen", "planned_loss"))
def test_a_mark_ends_a_drop_and_a_new_drop_alerts_again(kind):
    low = after(*[88] * 10)                                         # 101~110일
    assert notice(low) == "big_drop"
    care = [Care(kind, 110, 110 if kind == "vet_seen" else None)]
    quiet = low + [(t, 88) for t in range(111, 131)]
    assert not result(low, care=care).big_drop and not result(quiet, care=care).big_drop
    assert result(quiet + [(131, 79), (132, 79)], care=care).notice == "big_drop"


def test_the_weight_of_the_marked_day_is_the_new_usual():
    care = [Care("vet_seen", 102, 102)]
    weights = after(88, 86)
    assert not result(weights + [(103, 78)], care=care).big_drop     # 86의 9%
    assert result(weights + [(103, 77.4)], care=care).big_drop       # 86의 10%
    assert result(after(88, 86, 77.4), care=[Care("vet_seen", 101, 101)]).big_drop


def test_slow_loss_after_the_mark_still_counts_from_the_marked_day():
    care = [Care("vet_seen", 101, 101)]
    weights = after(88, *[88 - 0.2 * i for i in range(1, 60)])
    assert notice(weights, care=care) == "big_drop"


def test_a_mark_before_the_drop_does_not_silence_it():
    assert notice(after(88, 88), care=[Care("vet_seen", 90, 90)]) == "big_drop"


# ── 3. 두세 달에 걸쳐 천천히 줄 때 ────────────────────────────────────────

def slowly(total, days=70, every=1):
    end = 100 + days
    return FLAT[:100:every] + [(t, 100 * (1 - total * (t - 100) / days)) for t in range(101, end + 1, every)]


def test_slow_loss_is_noticed_and_ten_percent_stays_open():
    assert notice(slowly(0.09)) in ("losing", "slowly_losing")
    assert notice(slowly(0.13)) == "big_drop"
    held = slowly(0.13) + [(t, 87) for t in range(171, 291)]
    assert notice(held) == "big_drop"


def test_slow_loss_alone_is_named():
    """하루하루의 평소도 함께 내려가 다른 규칙에는 걸리지 않는 느린 감소."""
    params = Params(low_times=99)
    assert notice(slowly(0.10, days=90), params=params) == "slowly_losing"
    assert notice(slowly(0.03), params=params) is None


@pytest.mark.parametrize("weights", (
    [(1, 100), (2, 100), *[(t, 91) for t in range(66, 74)]],           # 앞쪽이 두 번뿐이다
    [(1, 100), (2, 100), (3, 100), (74, 91)],                          # 최근이 한 번뿐이다
))
def test_nothing_is_said_about_months_when_either_side_lacks_records(weights):
    r = result(weights)
    assert r.from_months_ago is None and r.notice != "slowly_losing"


# ── 4. 조금 낮은 값이 이어질 때 ────────────────────────────────────────────

def test_two_lower_values_in_a_row_are_a_gentle_notice():
    assert notice(after(94)) is None
    r = result(after(94, 94))
    assert r.notice == "losing" and r.status == "changed" and not r.big_drop
    assert notice(after(94, 100, 94)) is None
    assert notice(after(94, 94, 89)) == "big_drop_first"              # 10% 규칙을 대신하지 않는다


def test_a_bird_whose_weight_swings_needs_more_than_five_percent():
    swing = [(t, 100 + (-4, 3, 0, 4, -3)[t % 5]) for t in range(1, 101)]
    assert notice(swing + [(101, 94.5), (102, 94.5)]) != "losing"


# ── 5. 기록이 모자라면 비슷하다고 하지 않는다 ─────────────────────────────────

def test_sparse_records_are_not_enough_to_say_similar():
    weekly = [(t, 100) for t in range(0, 101, 7)]
    assert result(weekly).records_needed == 2                         # 최근 14일에 두 번
    assert result(FLAT).records_needed == 0
    assert result(FLAT, today=130).records_needed == 4                # 그만 잰 지 한 달
    assert result(FLAT, today=110).records_needed == 0
    assert result(FLAT, today=111).records_needed == 1


def test_changes_are_reported_even_with_few_records():
    weekly = [(t, 100) for t in range(0, 101, 7)]
    r = result(weekly + [(105, 88), (112, 88)])
    assert r.records_needed > 0 and r.notice == "big_drop"


# ── 6. 잘 먹어도 체중 감소를 가리지 않는다 ─────────────────────────────────────

def test_eating_well_never_lowers_the_chance_of_loss():
    thin = after(95, 94, 93)
    base = [(t, 10) for t in range(87, 101)]
    alone = result(thin).p_loss
    for grams in (10, 15, 40):
        assert result(thin, food=base + [(t, grams) for t in (101, 102, 103)]).p_loss >= alone - 1e-9


def test_eating_as_usual_while_losing_is_said():
    thin = after(88, 88, 88)
    base = [(t, 10) for t in range(87, 101)]

    def says(grams, weights=thin):
        return result(weights, food=base + [(t, grams) for t in (101, 102, 103)]).eating_but_losing

    assert says(10) and says(20) and not says(5)
    assert not says(10, after(100, 100, 100)) and not result(thin).eating_but_losing


# ── 7. 빠르게 늘 때 ──────────────────────────────────────────────────────

def test_a_fast_gain_is_told_once_for_a_week():
    weights = after(*[111] * 40)
    said = [notice(weights[:101 + i]) for i in range(40)]
    assert said[0] is None and said[1:8] == ["fast_gain"] * 7
    assert "fast_gain" not in said[8:]
    assert notice(after(108, 108)) != "fast_gain"


def test_regaining_what_was_lost_is_not_a_fast_gain():
    care = [Care("vet_seen", 105, 105)]
    assert notice(after(*[85] * 5, 92, 98, 100, 100), care=care) != "fast_gain"


# ── 8, 9. 기운과 보호자가 표시한 상태 ─────────────────────────────────────────

def test_no_energy_always_comes_first():
    for care, said in ((), "no_energy"), ([Care("planned_loss", 90)], "no_energy"), ([Care("laying", 90)], "no_energy_laying"):
        r = result(after(88, 88), mood="sick", care=care)
        assert r.notice == said and r.status == "changed" and not r.reweigh


def test_planned_loss_silences_slow_loss_only():
    care = [Care("planned_loss", 100)]
    slow = slowly(0.13)
    assert notice(slow) == "big_drop"
    r = result(slow, care=care)
    assert r.notice == "planned_loss" and r.status == "stable" and not r.big_drop
    fast = slow + [(171, 78), (172, 77)]                              # 87g이던 새가 이틀 만에 10%
    assert notice(fast, care=care) == "big_drop"


def test_planned_loss_never_hides_ten_percent_within_seven_days():
    care = [Care("planned_loss", 100)]
    week = after(*[100 - 1.6 * i for i in range(1, 8)])               # 7일 동안 11%
    assert result(week, care=care).big_drop


def test_after_a_planned_loss_the_reached_weight_is_usual():
    care = [Care("planned_loss", 100, 171)]
    assert notice(slowly(0.13) + [(t, 87) for t in range(171, 190)], care=care) is None


def test_weaning_changes_only_the_words_of_the_gentle_notice():
    care = [Care("weaning", 95)]
    for grams, stage in ((94, 94), "post_growth"), ((94, 94), "adult"):
        assert notice(after(*grams), stage=stage) == "losing"
        assert notice(after(*grams), stage=stage, care=care) == "losing_weaning"
    assert notice(after(88, 88), stage="post_growth", care=care) == "big_drop"


def test_a_week_after_weaning_five_percent_is_enough():
    care = [Care("weaning", 80, 101)]
    assert notice(after(94.5), stage="post_growth", care=care) == "after_weaning"
    assert notice(after(94.5), stage="post_growth") is None
    assert notice(after(96), stage="post_growth", care=care) is None
    late = after(*[100] * 9, 94.5)                                    # 끝나고 9일 뒤
    assert notice(late, stage="post_growth", care=care) is None


def test_laying_compares_with_the_weight_before_it():
    """알을 품어 무거워진 체중에서 원래로 돌아온 것은 줄어든 것이 아니고, 원래보다 줄면 알린다."""
    care = [Care("laying", 101)]
    heavy = after(*[112] * 20)
    back = heavy + [(121, 100), (122, 100)]
    assert result(back).big_drop and not result(back, care=care).big_drop
    assert result(heavy + [(121, 90), (122, 90)], care=care).notice == "big_drop"


# ── 자라는 새 ──────────────────────────────────────────────────────────

def test_a_chick_that_stops_gaining_for_three_days_is_reported():
    up = [(t, 30 + 3 * t) for t in range(10)]                          # 9일째 57g
    chick = {"stage": "rapid_growth"}
    assert notice(up, **chick) is None
    assert notice(up + [(10, 55)], **chick) is None                   # 하루 줄어든 것
    assert notice(up + [(10, 55), (11, 59)], **chick) is None
    assert notice(up + [(10, 57), (11, 57), (12, 57)], **chick) == "not_gaining"
    assert notice(up + [(10, 57), (11, 57), (12, 57)], stage="post_growth") is None


def test_the_stage_of_each_day_is_used():
    """다 자란 뒤에 어릴 때의 체중을 성체의 규칙으로 보지 않는다."""
    weights = [(t, 40 + t) for t in range(60)] + [(t, 100) for t in range(60, 80)]
    assert notice(weights, stage=lambda t: "adult" if t >= 60 else "post_growth") is None


# ── 앱이 연결 없이 알릴 기준 ───────────────────────────────────────────────

def agrees(weights, today, **kw):
    limit = alert_limits(weights, today, **kw)
    for grams in (limit.weight, limit.weight + 0.1):
        r = evaluate([x for x in weights if x[0] < today] + [(today, grams)], today, **kw)
        assert r.big_drop == (grams <= limit.weight), grams
    return limit


def test_the_limit_agrees_with_the_ten_percent_rule():
    limit = agrees(FLAT, 101)
    assert (limit.weight, limit.recovered_weight, limit.usual_weight, limit.low_days) == (90, 95, 100, 0)
    planned = [Care("planned_loss", 100)]
    assert 78 < agrees(slowly(0.13), 171, care=planned).weight < 80
    assert agrees(after(*[112] * 20), 121, care=[Care("laying", 101)]).weight == 90


def test_the_limit_says_how_many_low_days_there_were():
    once = agrees(after(88), 102)
    assert once.low_days == 1 and once.weight == 94                    # 이보다 무거우면 88이 잘못이었다
    held = alert_limits(after(*[88] * 120), 221)
    assert held.low_days == 2 and held.weight > 150                    # 무엇을 재도 아직 끝나지 않는다
    assert alert_limits(after(88, 88), 400).low_days == 2


@pytest.mark.parametrize("before, new, said", [
    # 앱의 test/models/health_alert_limits_test.dart와 같은 표다. 한쪽을 고치면 함께 고친다.
    ((), {1: 91}, None),
    ((), {1: 90}, "big_drop_first"),
    ((), {1: 88, 2: 96}, None),
    ((), {1: 88, 2: 93}, "big_drop"),
    ((), {1: 88, 2: 88}, "big_drop"),
    ((), {1: 88, 2: 88, 60: 88}, "big_drop"),
    ((), {1: 88, 2: 88, 3: 96}, "big_drop_returning"),
    ((), {1: 88, 2: 88, 3: 96, 4: 96, 5: 96, 6: 96}, "big_drop_returning"),
    ((), {1: 88, 2: 88, 3: 96, 5: 96, 8: 96}, None),
    ((), {1: 88, 2: 88, 3: 96, 5: 90, 8: 96}, "big_drop_returning"),
    ((), {1: 88, 2: 88, 3: 100, 5: 100, 8: 100, 9: 88}, "big_drop_first"),
    ((88, 88), {}, "big_drop"),
    ((88, 88), {1: 88}, "big_drop"),
    ((88, 88), {1: 96}, "big_drop_returning"),
    ((88, 88), {1: 96, 3: 96, 6: 96}, None),
    ((88, 88), {120: 88}, "big_drop"),
])
def test_the_app_can_follow_the_same_drop(before, new, said):
    weights = after(*before)
    last = weights[-1][0]
    r = result(weights + [(last + t, w) for t, w in new.items()])
    assert (r.notice if r.big_drop else None) == said


def test_a_mark_moves_the_limit():
    limit = agrees(after(88, 88), 103, care=[Care("vet_seen", 102, 102)])
    assert limit.low_days == 0 and 79 <= limit.weight <= 79.2
