"""알림 규칙 하나마다 하나 이상: python3 -m pytest test_rules.py. 크게 줄어든 뒤는 test_drops.py."""
import random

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


def test_the_weight_at_the_moment_of_the_mark_is_the_new_usual():
    """표시한 뒤 같은 날 더 낮게 적으면 알린다. 그 낮은 값이 새 평소가 되지 않는다."""
    r = result(after(88, 79), care=[Care("vet_seen", 102, 102, 88)])
    assert r.big_drop and r.from_usual == pytest.approx(79 / 88 - 1)
    assert not result(after(88, 87), care=[Care("vet_seen", 102, 102, 88)]).big_drop
    heavier = after(88, 90)                                            # 다시 재니 조금 무거웠다. 그것이 평소다
    assert result(heavier + [(103, 81)], care=[Care("vet_seen", 102, 102, 88)]).big_drop


def test_slow_loss_after_the_mark_still_counts_from_the_marked_day():
    care = [Care("vet_seen", 101, 101)]
    weights = after(88, *[88 - 0.2 * i for i in range(1, 60)])
    assert notice(weights, care=care) == "big_drop"


def test_a_visit_while_nothing_is_wrong_changes_nothing():
    """검진만 다녀왔다. 조금 가벼운 날에 눌러도 평소가 내려가지 않는다."""
    weights = after(96) + [(t, 90) for t in range(102, 104)]
    care = [Care("vet_seen", 101, 101)]
    assert not result(after(96)).visit_resets and result(after(88, 88)).visit_resets
    assert result(weights, care=care) == result(weights)
    assert result(weights, care=care).big_drop


def test_a_mark_before_the_drop_does_not_silence_it():
    assert notice(after(88, 88), care=[Care("vet_seen", 90, 90)]) == "big_drop"


# ── 3. 두세 달에 걸쳐 천천히 줄 때 ────────────────────────────────────────

def slowly(total, days=70, every=1):
    end = 100 + days
    return FLAT[:100:every] + [(t, 100 * (1 - total * (t - 100) / days)) for t in range(101, end + 1, every)]


def test_slow_loss_is_noticed_and_ten_percent_stays_open():
    assert result(slowly(0.09)).notice in ("losing", "slowly_losing")
    assert notice(slowly(0.13)) == "big_drop"
    held = slowly(0.13) + [(t, 87) for t in range(171, 291)]
    assert notice(held[:-60]) == "big_drop" and notice(held) == "big_drop_held"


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
    assert r.from_before is None and r.notice not in ("slowly_losing", "lighter_than_before")



@pytest.mark.parametrize("every", (1, 3, 7, 14))
@pytest.mark.parametrize("monthly, days", ((0.02, 365), (0.03, 270), (0.05, 150)))
def test_a_loss_too_slow_for_the_usual_is_told(every, monthly, days):
    """평소가 함께 내려가도 몇 달 전과 비교하면 보인다. 꼭 7일, 14일마다 재도 그렇다."""
    weights = [(t, 100) for t in range(0, 401, every)]
    weights += [(t, round(100 * (1 - monthly) ** ((t - 400) / 30), 1))
                for t in range(weights[-1][0] + every, 401 + days, every)]
    r = result(weights)
    assert r.status == "changed" and r.notice in ("slowly_losing", "lighter_than_before", "big_drop")


def test_a_weekly_bird_losing_a_third_in_half_a_year_gets_the_urgent_alert():
    weekly = [(t, 100) for t in range(0, 99, 7)]
    weekly += [(98 + 7 * i, round(100 * 0.985 ** i, 1)) for i in range(1, 27)]
    said = [notice(weekly[:i]) for i in range(15, len(weekly) + 1)]
    assert "big_drop" in said[:15] and set(said[said.index("big_drop"):]) == {"big_drop"}


def loses(total, days, held=0, every=1, before=400):
    end = before + days
    return [(t, 100) for t in range(0, before, every)] + [
        (t, round(100 * (1 - total * min(t - before, days) / days), 1)) for t in range(before, end + held, every)]


def test_lighter_than_half_a_year_ago_says_which_months():
    r = result(loses(0.13, 180))
    assert r.notice == "lighter_than_before" and r.months_before in (6, 12)
    assert -0.13 <= r.from_before <= -0.10 and r.from_usual is None and r.visit_resets
    assert notice(loses(0.04, 180)) is None and not result(loses(0.04, 180)).unsure


def test_ten_percent_below_last_year_is_never_called_similar():
    """날마다 재는 새. 한 달 1%씩 1년이면 어떤 다른 규칙에도 걸리지 않는다."""
    rng = random.Random(3)
    weights = [(t, round(100 * 0.99 ** (max(t - 400, 0) / 30) * (1 + rng.gauss(0, 0.02)))) for t in range(765)]
    for t in range(716, 765, 6):                                       # 316일부터 10% 넘게 가볍다
        r = result(weights[:t + 1])
        assert r.status == "changed" or r.unsure


def test_a_bird_almost_ten_percent_lighter_is_not_called_similar():
    r = result(loses(0.093, 180))
    assert r.status == "stable" and r.notice is None and r.unsure
    assert r.from_usual is None and -0.10 < r.from_before <= -0.07


def test_one_or_two_higher_weights_do_not_make_it_similar_again():
    weekly = [(7 * i, 100) for i in range(30)] + [(210 + 7 * i, 92) for i in range(20)]
    last = weekly[-1][0]
    higher = weekly + [(last + 7, 94.5), (last + 14, 94.5)]
    r = result(higher)
    assert r.notice is None and r.unsure and r.from_before == pytest.approx(-0.055)
    back = higher + [(last + 14 + 7 * i, 97) for i in range(1, 8)]
    assert not result(back).unsure


MONTHS = [0, 31, 61, 92, 122, 153, 184, 214, 245, 275, 306, 337, 365]   # 달마다 같은 날


@pytest.mark.parametrize("history", (0, 730))
def test_a_bird_weighed_once_a_month_is_told_too(history):
    days = [t - history + 365 * y for y in range(history // 365 + 1) for t in MONTHS[:-1]] + [365]
    weights = [(t, round(100 * 0.97 ** (max(t, 0) / 30), 1)) for t in days]
    said = [result(weights[:i + 1]) for i in range(len(weights))]
    late = {r.notice for r, t in zip(said, days) if t >= 184}
    assert late == {"losing", "lighter_than_before"}                   # 말이 없는 달이 없다
    assert not any(r.big_drop for r in said)                           # 급한 안내는 이것으로 열지 않는다


def test_a_monthly_bird_that_stays_is_not_told():
    assert all(result([(t, 100) for t in range(0, end, 30)]).status == "stable" for end in (120, 400, 800))


def test_the_urgent_slow_rule_waits_for_the_noise_too():
    """급한 안내가 약한 안내보다 먼저 나오지 않는다."""
    opened = {0: 0, 4: 0}
    for seed in range(30):
        rng = random.Random(seed)
        swing = [(t, w * (1 + rng.gauss(0, 0.03))) for t, w in slowly(0.10, days=80, every=3)]
        for gate in opened:
            opened[gate] += any(evaluate(swing[:i], swing[i - 1][0], params=Params(slow_noise=gate)).big_drop
                                for i in range(20, len(swing) + 1))
    assert opened[4] < opened[0]
    assert result(slowly(0.11)).big_drop                               # 오르내리지 않는 새는 그대로 10%다


def test_a_mark_also_ends_the_comparison_with_months_ago():
    weights = loses(0.13, 180)
    last = weights[-1][0]
    held = weights + [(t, 87) for t in range(last + 1, last + 60)]
    assert notice(held) == "lighter_than_before"
    assert notice(held, care=[Care("vet_seen", last, last)]) is None
    slow = weights + [(last + i, round(87 * 0.97 ** (i / 30), 1)) for i in range(1, 200)]
    assert notice(slow, care=[Care("vet_seen", last, last)]) in ("lighter_than_before", "big_drop")


def test_a_bird_weighed_for_less_than_a_year_is_compared_with_its_first_month():
    r = result(loses(0.12, 240, before=30))
    assert r.notice in ("lighter_than_before", "slowly_losing") and r.from_before <= -0.08


def test_gentle_notices_end_after_a_month_without_a_weight():
    for weights in after(94, 94), loses(0.13, 180):
        last = weights[-1][0]
        assert result(weights, today=last + 30).status == "changed"
        r = result(weights, today=last + 31)
        assert r.notice is None and r.status == "stable" and r.records_needed == 4
    assert notice(after(88, 88), today=140) == "big_drop"


# ── 오래된 감소와 잘못 적은 값 ───────────────────────────────────────────

def test_an_old_drop_that_stayed_is_no_longer_urgent_but_stays():
    weights = after(*[88] * 300)
    said = [notice(weights[:100 + i]) for i in (30, 90, 92, 300)]
    assert said == ["big_drop", "big_drop", "big_drop_held", "big_drop_held"]
    r = result(weights)
    assert r.status == "changed" and r.big_drop and r.dropped_on == 101 and not r.reweigh and r.visit_resets
    assert notice(weights + [(401, 79)]) == "big_drop"                 # 88g에서 다시 10%
    assert notice(weights, care=[Care("vet_seen", 400, 400)]) is None


def test_an_old_drop_that_goes_on_falling_stays_urgent():
    falling = after(88, 88) + [(t, round(88 * 0.98 ** ((t - 102) / 30), 1)) for t in range(103, 402)]
    assert notice(falling) == "big_drop"
    assert notice(after(88, 88), today=400) == "big_drop"              # 그 뒤로 재지 않아 그대로인지 모른다


@pytest.mark.parametrize("monthly, first", ((0.02, 96), (0.025, 92), (0.03, 92), (0.035, 92)))
def test_a_bird_still_falling_is_never_told_it_stayed(monthly, first):
    """한 달에 꼭 2%면 처음 나흘은 줄어든 뒤 첫 한 달과의 차이가 아직 5%가 되지 않는다."""
    weights = after(*[round(88 * (1 - monthly) ** (i / 30), 1) for i in range(150)])
    assert [n for n in range(first, 151) if notice(weights[:100 + n]) != "big_drop"] == []


@pytest.mark.parametrize("wrong", (1000, 9.5, 160))
@pytest.mark.parametrize("times", (1, 2, 3))
@pytest.mark.parametrize("at", (0, 200))
def test_a_few_impossible_weights_are_left_out(wrong, times, at):
    if (wrong, at) == (160, 0):
        pytest.skip("처음부터 160g이었다가 100g이면 정말 줄었을 수도 있다. 큰 감소로 알린다")
    weights = [(t, 100) for t in range(0, 400, 2)]
    weights[at // 2:at // 2 + times] = [(at + 2 * i, wrong) for i in range(times)]
    r = result(weights)
    assert (r.status, r.notice, r.big_drop) == ("stable", None, False)


def test_an_impossible_last_weight_asks_to_check_it():
    r = result(after(9.5))
    assert (r.notice, r.reweigh, r.odd, r.big_drop, r.from_usual) == ("check_weight", True, (101, 9.5), False, None)
    r = result(after(9.5, 100, 100))                                   # 그 뒤 며칠은 고칠 수 있게 알린다
    assert (r.status, r.notice, r.odd) == ("stable", "check_weight", (101, 9.5))
    assert notice(after(9.5, *[100] * 20)) is None
    assert result(after(*[45] * 4)).big_drop                           # 네 번 이어지면 정말 그 체중이다
    assert result(after(88, 88, 9.5)).notice == "big_drop"             # 줄어든 상태를 가리지 않는다


def test_a_last_weight_far_below_stays_to_be_checked():
    """정말 그 체중이면 바로 병원에 가야 한다. 다시 재지 않았으면 며칠이 지나도 묻는다."""
    for days in (1, 13, 14, 60):
        r = result(after(49), today=101 + days)
        assert (r.status, r.notice, r.reweigh) == ("changed", "check_weight", True)
    assert notice(after(1000), today=116) is None                      # 무겁게 잘못 적은 것은 전처럼 끝난다


def test_a_chick_may_double_quickly():
    weights = [(0, 8), (2, 13), (4, 20), (6, 31), (8, 40)]
    assert notice(weights, stage="rapid_growth") is None and result(weights, stage="rapid_growth").odd is None


def test_the_second_low_weight_of_a_new_bird_opens_the_drop():
    first = [(0, 100)]
    assert notice(first + [(14, 85)]) == "big_drop_first"
    assert notice(first + [(14, 85), (21, 85)]) == "big_drop"
    assert notice(first + [(14 + 7 * i, 85) for i in range(9)]) == "big_drop"
    assert notice(first + [(14, 85), (21, 99)]) is None


# ── 화면의 말이 서로 맞는지 ──────────────────────────────────────────────

def test_the_percent_shown_is_the_one_the_notice_is_about():
    dip = result(after(94, 94, 94.4))
    assert dip.notice == "losing" and dip.from_usual == pytest.approx(-0.056) and dip.from_before is None
    slow = result(slowly(0.10, days=90), params=Params(low_times=99))
    assert slow.notice == "slowly_losing" and slow.from_usual is None and slow.from_before < -0.05
    drop = result(after(88, 88))
    assert drop.from_usual == pytest.approx(-0.12) and drop.from_before is None
    once = result(after(94))                                           # 아직 비슷하다고 하는 동안
    assert once.status == "stable" and once.from_usual is None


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
    heavy = after(*[108] * 20)
    assert notice(heavy + [(121, 99), (122, 99)], care=care) is None
    assert notice(heavy + [(121, 90), (122, 90)], care=care) == "big_drop"


def test_laying_never_hides_ten_percent_within_seven_days():
    """산란 전보다는 무거워도 며칠 만에 크게 줄면 알리고, 산란 전 체중으로 며칠 이어지면 끝난다."""
    care = [Care("laying", 101)]
    heavy = after(*[112] * 20)
    first = result(heavy + [(121, 100)], care=care)
    assert first.big_drop and first.notice == "big_drop_first"
    back = heavy + [(t, 100) for t in range(121, 131)]
    assert notice(back[:-7], care=care) == "big_drop_returning" and not result(back, care=care).big_drop


def test_a_forgotten_laying_mark_does_not_keep_the_old_usual():
    """켜 둔 채 60일이 지나면 그 뒤의 평소와도 비교한다."""
    care = [Care("laying", 101)]
    weekly = FLAT + [(t, 115) for t in range(107, 300, 9)]             # 7일 안의 비교는 없다
    last = weekly[-1][0]
    assert result(weekly + [(last + 9, 96), (last + 18, 96)], care=care).notice == "big_drop"
    early = [x for x in weekly if x[0] <= 141]
    assert not result(early + [(151, 96), (160, 96)], care=care).big_drop


def test_a_forgotten_weaning_mark_stops_softening_the_words():
    for start, said in (60, "losing_weaning"), (30, "losing"):
        assert notice(after(94, 94), stage="post_growth", care=[Care("weaning", start)]) == said


def test_a_vet_visit_while_laying_keeps_the_weight_before_it():
    """알을 품어 무거운 체중이 평소가 되면 낳은 뒤에 큰 감소라고 한다."""
    laying = Care("laying", 98)
    heavy = after(*[112] * 10)
    after_egg = heavy + [(111, 100), (112, 100)]
    care = [laying, Care("vet_seen", 111, 111)]                       # 낳은 날 알림을 보고 다녀왔다
    assert result(after_egg[:-1], care=[laying]).big_drop
    assert notice(after_egg, care=care) is None
    assert result(after_egg + [(113, 89.9)], care=care).big_drop
    done = [laying._replace(end=113), care[1]]
    assert notice(after_egg + [(113, 100), (114, 100)], care=done) is None


# ── 자라는 새 ──────────────────────────────────────────────────────────

def test_a_chick_that_stops_gaining_for_three_days_is_reported():
    up = [(t, 30 + 3 * t) for t in range(10)]                          # 9일째 57g
    chick = {"stage": "rapid_growth"}
    assert notice(up, **chick) is None
    assert notice(up + [(10, 55)], **chick) is None                   # 하루 줄어든 것
    assert notice(up + [(10, 55), (11, 59)], **chick) is None
    assert notice(up + [(10, 57), (11, 57), (12, 57)], **chick) == "not_gaining"
    assert notice(up + [(10, 57), (11, 57), (12, 57)], stage="post_growth") is None


@pytest.mark.parametrize("every", (2, 3, 4, 7))
def test_a_chick_weighed_every_few_days_is_seen_too(every):
    chick = {"stage": "rapid_growth"}
    assert notice([(t, 40) for t in range(0, 30, every)], **chick) == "not_gaining"
    assert notice([(t, 40 - 0.1 * t) for t in range(0, 30, every)], **chick) == "not_gaining"
    assert notice([(t, 40 + t) for t in range(0, 30, every)], **chick) is None


def fledgling(every, end=700):
    """날기 전 110g까지 늘었다가 95g에서 멈춘다."""
    return [(d, round(110 / (1 + 2.718 ** (-(d - 18) / 5)) if d < 38 else max(95, 110 - (d - 38))))
            for d in range(10, end, every)]


def growing(t):
    return "rapid_growth" if t < 70 else "post_growth" if t < 180 else "adult"


def test_age_alone_does_not_end_a_recent_drop_of_a_chick():
    """아픈 새끼가 20% 줄고 며칠 뒤 나이가 단계를 넘었다."""
    sick = [(t, 60 + 40 * min(t, 50) / 50) for t in range(30, 65)] + [(t, 80) for t in range(65, 120)]
    stage = lambda t: "rapid_growth" if t < 70 else "post_growth" if t < 180 else "adult"  # noqa: E731
    said = {t: notice(sick[:i + 1], stage=stage) for i, (t, _) in enumerate(sick)}
    assert {t: n for t, n in said.items() if 66 <= t <= 95 and n != "big_drop"} == {}
    assert said[100] is None                                           # 오래된 고점과는 끝까지 비교하지 않는다
    back = [x for x in sick if x[0] < 75] + [(75 + i, 97) for i in range(6)]
    assert notice(back, stage=stage) is None
    assert notice([x for x in sick if x[0] < 75], stage=stage, care=[Care("vet_seen", 74, 74)]) is None


@pytest.mark.parametrize("a_day", (0.2, 0.3, 0.4))
def test_a_chick_that_goes_on_falling_stays_urgent(a_day):
    """며칠만 보면 그대로인 것 같아도 날마다 조금씩 더 준다."""
    sick = [(t, 60 + 40 * min(t, 50) / 50) for t in range(30, 65)] + [(65 + i, 80 - a_day * i) for i in range(86)]
    said = {t: notice(sick[:i + 1], stage=growing) for i, (t, _) in enumerate(sick)}
    assert {t: n for t, n in said.items() if t >= 66 and n != "big_drop"} == {}


@pytest.mark.parametrize("every", (1, 2, 3, 7))
def test_the_peak_before_fledging_is_never_the_usual(every):
    weights = fledgling(every)
    if every in (2, 3):
        assert result([x for x in weights if x[0] < 60], stage=growing).big_drop
    assert all(not result([x for x in weights if x[0] <= t], stage=growing).big_drop for t in (100, 250, 699))
    low = weights + [(700, 84), (701, 84)]
    assert notice(low, stage=growing) == "big_drop"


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
    laying = agrees(after(*[112] * 20), 121, care=[Care("laying", 101)])
    assert (laying.weight, laying.recovered_weight, laying.usual_weight) == (100.8, 95, 112)
    assert agrees([(100, 100)], 107).weight == 90                      # 막 재기 시작한 새


def test_the_limit_of_an_old_drop_tells_when_it_is_urgent_again():
    weights = after(*[88] * 300)
    assert alert_limits(weights, 401).held_weight == 79.2
    assert notice(weights + [(401, 79.2)]) == "big_drop" and notice(weights + [(401, 79.3)]) == "big_drop_held"
    assert alert_limits(after(88, 88), 104).held_weight is None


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
