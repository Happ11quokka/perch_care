"""크게 줄어든 뒤의 판정, 다시 재기, 늘어난 먹이: python3 -m pytest test_drops.py"""
import pytest

from model import Params, evaluate

STEP = {"daily": (1, 1, 1), "3x-week": (2, 2, 3), "weekly": (7, 7, 7)}
WORDS = {"stable": ".", "changed": "C", "tracking": "."}


def days(every, start, count):
    """start 다음부터 every 간격으로 count번 재는 날들."""
    out, t = [], start
    for i in range(count):
        t += STEP[every][i % 3]
        out.append(t)
    return out


def usual(every, grams=95.0, count=None):
    count = count or {"daily": 30, "3x-week": 14, "weekly": 8}[every]
    return [(t, round(grams * f)) for t, f in zip(days(every, 0, count), (1, 1.01, 0.99) * count)]


def follow(before, after, **kw):
    """after를 하나씩 더하며 그날의 판정: C 변화 있음, c 다시 재기, . 안정."""
    seen, out = list(before), ""
    for t, w in after:
        seen.append((t, w))
        r = evaluate(seen, t, **kw)
        out += "c" if r.reweigh else WORDS[r.status]
    return out


def daily_after(*grams):
    return [(30 + i, w) for i, w in enumerate(grams, 1)]


# ── 줄어든 체중이 유지되는 동안 ─────────────────────────────────────────

@pytest.mark.parametrize("every", STEP)
@pytest.mark.parametrize("drop", (12, 15, 18, 20, 21, 25, 30))
def test_bird_staying_low_is_never_called_stable_within_30_days(every, drop):
    before = usual(every)
    last = before[-1][0]
    low = 95 * (1 - drop / 100)
    after = [(t, round(low * f)) for t, f in zip(days(every, last, 30), (1, 0.99, 1.01) * 10) if t <= last + 30]
    assert "." not in follow(before, after)


@pytest.mark.parametrize("every", STEP)
def test_ten_percent_drop_stays_reported_once_noticed(every):
    before = usual(every)
    last = before[-1][0]
    after = [(t, 85) for t in days(every, last, 30) if t <= last + 30]
    assert "." not in follow(before, after).lstrip(".")


@pytest.mark.parametrize("stage", ("post_growth", "rapid_growth"))
def test_young_birds_too(stage):
    before = [(t, 60 + t) for t in range(1, 31)]
    assert "." not in follow(before, daily_after(*[70] * 20), stage=stage)


def test_time_alone_never_ends_a_drop():
    """넉 달을 그대로여도 돌아온 것이 아니다. 재지 않고 1년이 지나도 마찬가지다."""
    states = follow(usual("daily"), daily_after(*[85, 84, 86] * 40))
    assert len(states) == 120 and "." not in states
    assert evaluate(usual("daily") + [(31, 85), (32, 85)], 400).notice == "big_drop"


def test_missing_days_do_not_count_as_steady_time():
    """75g을 이틀 재고 40일 만에 다시 쟀다. 그동안 어땠는지 모른다."""
    seen = usual("daily") + [(t, 75) for t in (31, 32, *range(72, 80))]
    assert evaluate(seen, 79).big_drop


def test_first_weight_after_a_gap_is_compared_with_the_usual():
    assert follow(usual("daily"), [(50, 75), (51, 75), (52, 76), (53, 75), (54, 75), (55, 75)]) == "cCCCCC"


def test_falling_again_restarts_the_wait():
    states = follow(usual("daily"), daily_after(*[80] * 25, *[70] * 25))
    assert "." not in states


# ── 돌아올 때 ──────────────────────────────────────────────────────────

def test_partial_regain_is_not_recovery():
    assert "." not in follow(usual("daily"), daily_after(75, 75, 76, 78, 80, 82, 84, 85, 87, 88, 88, 89))


def test_full_regain_is_stable_again():
    states = follow(usual("daily"), daily_after(75, 75, 75, 80, 86, 92, 94, 95, 95, 94, 95, 96, 95, 95))
    assert "." not in states[:6] and states.endswith("...")


def test_recovery_takes_three_days_over_five():
    """줄기 전의 5% 안쪽이 서로 다른 날 세 번, 첫날과 마지막 날이 닷새 이상 떨어져야 한다."""
    def open_after(*back):
        weights = usual("daily") + [(31, 75), (32, 75), *back]
        return evaluate(weights, weights[-1][0]).big_drop

    assert open_after((33, 95), (34, 95), (35, 95), (36, 95), (37, 95))      # 세 번이 넘지만 나흘 차이
    assert open_after((33, 95), (40, 95))                                    # 멀지만 두 번
    assert not open_after((33, 95), (35, 95), (38, 95))
    assert open_after((33, 90), (35, 90), (38, 90))                          # 5%보다 낮다
    assert open_after((33, 95), (35, 88), (36, 95), (38, 95))                # 사이에 다시 낮았다


def test_one_high_value_does_not_end_it_but_asks_to_reweigh():
    assert follow(usual("daily"), daily_after(75, 75, 75, 95, 75, 75, 75)) == "cCCcCCC"


def test_one_low_value_ends_with_the_next_normal_one():
    assert follow(usual("daily"), daily_after(75, 95, 94, 96)) == "c..."


@pytest.mark.parametrize("every", STEP)
def test_one_mistyped_high_value_does_not_make_the_usual_weight_look_low(every):
    before = usual(every)
    after = [(t, w) for t, w in zip(days(every, before[-1][0], 6), (119, 95, 96, 94, 95, 95))]
    assert follow(before, after)[2:] == "...."


def test_after_one_low_value_the_next_one_decides_which_was_wrong():
    before = [(t * 7, 87) for t in range(1, 6)]
    assert follow(before, [(42, 66), (49, 81)]) == "c."     # 평소에 더 가깝다
    assert follow(before, [(42, 66), (49, 77)]) == "cC"     # 더 가깝지만 그것도 10% 넘게 낮다
    assert follow(before, [(42, 66), (49, 74)]) == "cC"     # 낮은 값에 더 가깝다


def test_rarely_weighed_bird_is_compared_with_its_last_three_weights():
    assert follow([(1, 98), (20, 102), (36, 96)], [(72, 74), (75, 73), (85, 74)]) == "cCC"


# ── 다시 재기 ─────────────────────────────────────────────────────────

@pytest.mark.parametrize("low", (85, 80, 75, 66))
@pytest.mark.parametrize("stage", ("adult", "post_growth", "rapid_growth"))
def test_second_low_day_confirms(low, stage):
    assert follow(usual("daily"), daily_after(low, low, low), stage=stage).endswith("CC")


def test_mistyped_high_value_only_asks_to_reweigh():
    """드물게 재면 잘못 친 값이 최근 7일의 전부다. 그 뒤의 정상 체중을 확인된 감소라고 하지 않는다."""
    before = [(t * 6, 97) for t in range(1, 6)] + [(33, 125)]
    assert "C" not in follow(before, [(36, 96), (38, 98), (41, 97), (46, 97)])


# ── 먹이 ──────────────────────────────────────────────────────────────

@pytest.mark.parametrize("times", (1.5, 3, 5, 20))
def test_eating_more_is_never_worse_than_eating_as_usual(times):
    def with_food(recent, weights=usual("daily")):
        return evaluate(weights, 30, food=[(t, 5) for t in range(14, 28)] + [(t, recent) for t in (28, 29, 30)])

    more, same = with_food(5 * times), with_food(5)
    assert more.status == "stable" and more.p_behavior <= same.p_behavior + 1e-9
    # 많이 먹는다고 줄어든 체중이 덜 이상해지지도 않는다.
    thin = usual("daily")[:-3] + [(28, 88), (29, 87), (30, 87)]
    assert with_food(5 * times, thin).score <= with_food(5, thin).score + 1e-9
