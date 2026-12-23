"""건강 변화 모델. 최근 체중, 먹이, 기운으로 실제 변화가 있었을 확률을 계산한다.

설명, 시뮬레이션, 한계는 docs/research/health-score-model/README.md에 있고, 그 시뮬레이션도
이 파일을 불러 쓴다. DB를 모르는 순수 계산이다. 앱의 기록을 입력으로 바꾸는 일은
health_state_service가 한다.

두 부분이다. _Track은 첫 기록부터 차례로 따라가며 "줄기 전의 평소"를 기억하고 정해진 선을 넘었는지
본다. _posterior는 최근 기록으로 변화가 있었을 확률을 계산한다. 둘 중 하나라도 걸리면 알린다.

TODO(#47): 기준값은 수의사 검토 전이다. 모두 Params에 있고 여기만 고치면 바뀐다.
[자료]는 읽은 자료에 있는 값, [제품]은 자료에 수치가 없어 제품이 정한 값이다.
"""
from __future__ import annotations

import math
from bisect import bisect_left
from collections.abc import Callable
from copy import copy
from dataclasses import dataclass
from typing import NamedTuple

MOODS = ("great", "good", "normal", "bad", "sick")

# 보호자가 표시하는 것 (Care.kind)
WEANING = "weaning"            # 이유 중
LAYING = "laying"              # 산란기
PLANNED_LOSS = "planned_loss"  # 수의사와 정한 감량
VET_SEEN = "vet_seen"          # 진료받은 날. 그날 하루의 표시다

# 무엇을 말할지 (Result.notice). 앱의 HealthNotice와 같다. 앞에 있을수록 먼저 말한다.
NO_ENERGY = "no_energy"
NO_ENERGY_LAYING = "no_energy_laying"
BIG_DROP = "big_drop"                    # 10% 이상 줄었고 아직 돌아오지 않았다
BIG_DROP_FIRST = "big_drop_first"        # 그런 값이 처음 나왔다
BIG_DROP_RETURNING = "big_drop_returning"  # 돌아온 값이 나왔지만 아직 며칠 되지 않았다
AFTER_WEANING = "after_weaning"
NOT_GAINING = "not_gaining"
LOSING = "losing"                        # 5% 이상 낮은 값이 이어진다
LOSING_WEANING = "losing_weaning"
SLOWLY_LOSING = "slowly_losing"          # 두세 달 전보다 5% 이상 낮다
FAST_GAIN = "fast_gain"
ON_PLANNED_LOSS = "planned_loss"         # 정한 감량 중이라 천천히 주는 것은 알리지 않는다


class Care(NamedTuple):
    """보호자의 표시. start부터 end 전날까지다. end가 None이면 지금도 그렇다."""
    kind: str
    start: int
    end: int | None = None


@dataclass(frozen=True)
class Params:
    # ── 어떤 기록을 볼지 ──
    history_days: int = 90          # 확률을 계산할 때 체중을 보는 기간
    usual_days: int = 7             # 급감을 볼 때 비교하는 "평소" 기간
    # 크게 줄어든 상태 (_Track)
    hard_drop: float = 0.10         # 이만큼 줄면 확률과 관계없이 알린다. [자료] World Parrot Trust: 빠른 10%
                                    # 감소는 즉시 병원. 천천히 줄 때도 같은 선을 쓰는 것은 [제품]
    baseline_days: int = 30         # 줄기 전의 평소를 정하는 기간 [제품]
    baseline_min: int = 3           # 그 안에 이보다 적게 쟀으면 마지막 이만큼으로 정한다 [제품]
    recovered_within: float = 0.05  # 줄기 전 평소의 이만큼 안이면 돌아온 값이다 [제품]
    recovered_times: int = 3        # 돌아온 값이 서로 다른 날 이만큼 이어지고 [제품]
    recovered_span: int = 5         # 첫날과 마지막 날이 이만큼 떨어져야 돌아온 것이다 [제품]
    # 두세 달에 걸쳐 천천히 줄 때 [모두 제품]
    slow_recent_days: int = 7       # 최근 이만큼의 가운데값을
    slow_from: int = 60             # 이만큼 전부터
    slow_to: int = 90               # 이만큼 전까지의 가운데값과 비교한다
    slow_recent_min: int = 2
    slow_base_min: int = 3
    slow_low: float = 0.08          # 이만큼 낮으면 약한 안내, hard_drop만큼 낮으면 크게 줄어든 상태
    slow_noise: float = 4.0         # 단, 이 새의 평소 오르내림(_noise)의 이 배수보다 커야 한다
    # 조금 낮은 값이 이어질 때 [모두 제품]
    low_by: float = 0.05
    low_noise: float = 3.0          # 단, 이 새의 평소 오르내림의 이 배수보다 커야 한다
    low_times: int = 2
    low_hold: int = 60              # 이 뒤에는 "천천히 줄 때"의 비교가 이어받는다
    # 약한 안내가 건강한 새에게 자주 나오지 않게, 그 새의 기록에서 하루하루의 오르내림을 잰다 [모두 제품]
    noise_records: int = 30         # 마지막 이만큼으로
    noise_min: int = 5              # 이보다 적으면 아래 값으로 본다
    noise_guess: float = 0.02
    # 빠르게 늘 때
    gain_by: float = 0.10           # [자료] World Parrot Trust: 위로든 아래로든 10% 이상은 경고
    gain_days: int = 30             # [제품]
    gain_shown: int = 7             # 알린 뒤 이만큼만 보여 준다 [제품]
    # 자랄 때와 이유한 뒤
    grow_days: int = 3              # 급성장기에 이만큼에 걸쳐 늘지 않으면 알린다 [제품]
    grow_noise: float = 0.01        # 그동안 이보다 작은 오르내림은 늘어난 것으로 보지 않는다 [제품]
    weaned_days: int = 7            # [자료] Unusual Pet Vets: 이유 뒤 1주일은 5%까지
    weaned_low: float = 0.05
    # 먹이와 기운
    food_recent_days: int = 3       # 최근 먹이
    food_base_days: int = 14        # 그 앞의 평소 먹이
    food_base_min: int = 4          # 평소 먹이 기록이 이보다 적으면 먹이는 빼고 본다
    food_same: float = -0.10        # 로그 비가 이보다 크면 먹이는 그대로거나 늘었다 [제품]
    mood_days: int = 3              # 이 안에 남긴 마지막 기운만 본다
    # 최근 이 기간에 잰 날이 이보다 적으면 "평소와 비슷하다"고 말하지 않는다 [제품]
    recent_days: int = 14
    records_wanted: int = 4
    # ── 모델 ──
    windows: tuple[int, ...] = (3, 7, 14, 30)  # 변화가 시작됐을 수 있는 시점(일 전)
    # 먹이·배변·측정 시각에 따른 체중 변동(로그). 새마다 달라서 값 하나로 고정하지
    # 않고, 후보마다 계산해 그 새의 기록에 맞는 쪽에 무게를 싣는다: (변동, 사전확률)
    sd_bio: tuple[tuple[float, float], ...] = ((0.012, 0.2), (0.02, 0.4), (0.03, 0.3), (0.045, 0.1))
    sd_walk: float = 0.004          # 건강해도 서서히 변하는 정도, 하루당
    p_outlier: float = 0.03         # 오타·잘못 잰 값의 비율
    sd_outlier: float = 0.15
    delta_mean: float = 0.10        # "변화"의 전형적 크기
    delta_sd: float = 0.04
    growth_mean: float = 0.30       # 자라는 새의 정상적인 체중 증가
    growth_sd: float = 0.30
    prior_loss: float = 0.05
    prior_gain: float = 0.02
    prior_behavior: float = 0.03    # 체중은 그대로인데 먹이·기운이 나빠진 경우
    food_ok: tuple[float, float] = (0.0, 0.25)
    food_bad: tuple[float, float] = (-0.35, 0.35)
    mood_ok: tuple[float, ...] = (0.25, 0.40, 0.28, 0.06, 0.01)
    mood_bad: tuple[float, ...] = (0.10, 0.22, 0.33, 0.25, 0.10)
    threshold: float = 0.50


@dataclass
class Result:
    status: str                     # stable | changed | tracking
    score: float | None             # 100 x P(변화 없음)
    p_loss: float = 0.0
    p_gain: float = 0.0
    p_behavior: float = 0.0
    change_7d: float | None = None  # 추정 7일 변화율
    change_7d_sd: float | None = None
    accuracy: float = 0.0           # 0~1, 기록이 줄여 준 불확실성
    reweigh: bool = False           # 한 번 더 재서 확인하도록 권할지
    hard_rule: bool = False
    weight_now: float | None = None
    big_drop: bool = False          # hard_drop 이상 줄었고 아직 돌아오지 않았는지
    notice: str | None = None       # 무엇을 말할지. None이면 status만큼만 말한다
    eating_but_losing: bool = False  # 먹이는 그대로거나 늘었는데 체중이 줄었는지
    from_usual: float | None = None  # 마지막 체중이 평소에서 얼마나 달라졌는지 (−0.07 = −7%)
    from_months_ago: float | None = None  # 최근 7일의 가운데값이 두세 달 전보다 얼마나 달라졌는지
    records_needed: int = 0         # "평소와 비슷하다"고 말하려면 더 재야 하는 날 수


def _npdf(x, var):
    return math.exp(-0.5 * x * x / var) / math.sqrt(2 * math.pi * var)


def _log_npdf(x, var):              # log(_npdf)와 같고, 먹이 단위가 뒤바뀐 큰 값에도 0이 되지 않는다
    return -0.5 * x * x / var - 0.5 * math.log(2 * math.pi * var)


def _ncdf(z):
    return 0.5 * (1 + math.erf(z / math.sqrt(2)))


def _filter(obs, ramp, d_mean, d_var, p: Params, sd_bio, resolution):
    """상태 [평소 체중, 변화량]의 칼만 필터. (로그우도, 평균, 공분산) 반환."""
    m0, m1 = obs[0][1], d_mean
    p00, p01, p11 = 1.0, 0.0, d_var
    ll, prev = 0.0, obs[0][0]
    for t, y in obs:
        p00 += p.sd_walk ** 2 * (t - prev)
        prev = t
        h = ramp(t)
        grid = resolution / math.sqrt(12) / math.exp(y)
        r_ok = sd_bio ** 2 + grid ** 2
        r_out = r_ok + p.sd_outlier ** 2
        ph0, ph1 = p00 + h * p01, p01 + h * p11
        s = ph0 + h * ph1
        e = y - m0 - h * m1
        l_ok = (1 - p.p_outlier) * _npdf(e, s + r_ok)
        l_out = p.p_outlier * _npdf(e, s + r_out)
        like = max(l_ok + l_out, 1e-300)
        ll += math.log(like)
        w = l_ok / like
        # 정상/이상값 두 갱신을 평균과 분산이 같은 정규분포 하나로 합친다
        g = w / (s + r_ok) + (1 - w) / (s + r_out)
        g2 = w / (s + r_ok) ** 2 + (1 - w) / (s + r_out) ** 2
        shrink = g - e * e * (g2 - g * g)
        m0 += ph0 * g * e
        m1 += ph1 * g * e
        p00 -= ph0 * ph0 * shrink
        p01 -= ph0 * ph1 * shrink
        p11 -= ph1 * ph1 * shrink
    return ll, (m0, m1), (p00, p01, p11)


def _ramp(today, window):
    if window is None:
        return lambda t: 0.0
    return lambda t: min(max((t - (today - window)) / window, 0.0), 1.0)


def _median(v):
    s = sorted(v)
    n = len(s)
    return s[n // 2] if n % 2 else (s[n // 2 - 1] + s[n // 2]) / 2


def food_signal(food, today, p: Params = Params()):
    """최근 며칠 섭취량의 평균 / 그 앞 기간 중앙값의 로그. 기록이 모자라면 None."""
    split = today - p.food_recent_days
    recent = [g for t, g in food if split < t <= today and g >= 0]
    base = [g for t, g in food if split - p.food_base_days < t <= split and g > 0]
    if not recent or len(base) < p.food_base_min:
        return None
    return math.log(max(sum(recent) / len(recent), 0.05 * _median(base)) / _median(base))


def _posterior(obs, today, p, stage, resolution, food_x, mood):
    """(종류, 기간, 확률, 평균, 공분산) 목록. 측정 변동의 크기는 적분해 없앤다."""
    p_ok = 1 - p.prior_loss - p.prior_gain - p.prior_behavior
    # (종류, 기간, 사전확률, 변화 평균, 변화 표준편차, 변화 방향)
    hyps = [("stable", None, p_ok, 0.0, 1e-6, 0), ("behavior", None, p.prior_behavior, 0.0, 1e-6, 0)]
    if stage != "adult":            # 자라는 새는 "안정"의 절반을 정상 증가로 둔다
        hyps[0] = ("stable", None, p_ok / 2, 0.0, 1e-6, 0)
    for w in p.windows:
        hyps.append(("loss", w, p.prior_loss / len(p.windows), -p.delta_mean, p.delta_sd, -1))
        if stage == "adult":
            hyps.append(("gain", w, p.prior_gain / len(p.windows), p.delta_mean, p.delta_sd, 1))
        else:
            hyps.append(("stable", w, p_ok / 2 / len(p.windows), p.growth_mean, p.growth_sd, 1))
    out = []
    for kind, w, prior, mean, sd, sign in hyps:
        bad = kind in ("loss", "behavior")
        extra = math.log(prior)
        if food_x is not None:
            mu, fsd = p.food_bad if bad else p.food_ok
            # 평소보다 많이 먹은 것은 평소만큼 먹은 것으로 본다. 나빠진 증거가 아니고, 그렇다고
            # 줄어든 체중을 괜찮아 보이게 할 만큼 좋은 증거도 아니다.
            food = _log_npdf(min(food_x, 0.0) - mu, fsd * fsd)
            if kind == "loss":      # 잘 먹는다고 체중이 줄었을 확률을 낮추지 않는다. 잘 먹으면서 마르는 병이 있다
                food = max(food, _log_npdf(min(food_x, 0.0) - p.food_ok[0], p.food_ok[1] ** 2))
            extra += food
        if mood is not None:
            extra += math.log((p.mood_bad if bad else p.mood_ok)[MOODS.index(mood)])
        for sd_bio, p_sd in p.sd_bio:
            ll, m, c = _filter(obs, _ramp(today, w), mean, sd * sd, p, sd_bio, resolution)
            lp = extra + math.log(p_sd) + ll
            if sign:                # "감소" 가설은 감소만, "증가" 가설은 증가만 인정
                lp += math.log(max(_ncdf(sign * m[1] / math.sqrt(max(c[2], 1e-12))), 1e-300))
                lp -= math.log(_ncdf(sign * mean / sd))
            out.append((kind, w, lp, m, c, sd_bio))
    top = max(o[2] for o in out)
    ws = [math.exp(o[2] - top) for o in out]
    total = sum(ws)
    return [(k, w, x / total, m, c, sb) for (k, w, _, m, c, sb), x in zip(out, ws)]


def _p(post, kind):
    return sum(x[2] for x in post if x[0] == kind)


def _typical(grams, stage):
    """평소 체중. 기록이 둘은 있어야 하고, 잘못 친 높은 값 하나에는 끌려가지 않는다."""
    if len(grams) < 2:
        return None
    if len(grams) == 2:
        return min(grams)
    if stage != "adult":            # 자라는 새는 최근 고점과 비교한다. 세 번씩 묶은 가운데 값의 최고
        grams = grams[-7:]
        return max(_median(grams[i:i + 3]) for i in range(len(grams) - 2))
    return _median(grams)


def _noise(past, p: Params):
    """이 새의 체중이 잴 때마다 오르내리는 정도(비율). 몇 번의 큰 변화에는 끌려가지 않는다."""
    logs = [math.log(w) for _, w in past[-p.noise_records:]]
    steps = [b - a for a, b in zip(logs, logs[1:])]
    if len(steps) < p.noise_min:
        return p.noise_guess
    middle = _median(steps)         # 이어진 두 값의 차이라 √2로 나눈다
    return 1.4826 * _median([abs(x - middle) for x in steps]) / math.sqrt(2)


@dataclass
class _Drop:
    usual: float                    # 줄기 전의 평소
    first: float                    # 처음 줄어든 값
    lows: int = 1                   # 줄어든 값의 수
    backs: tuple = ()               # 이어서 돌아온 값


class _Track:
    """첫 기록부터 하루씩 따라가며 평소와 줄어든 상태를 기억한다.

    평소를 최근 기록으로만 정하면 줄어든 체중이 며칠 만에 평소가 된다. 그래서 줄기 전의 평소를 기억해
    두고, 돌아오거나 보호자가 표시할 때만 끝낸다. 시간이 지나는 것으로는 끝나지 않는다.
    """

    def __init__(self, p: Params):
        self.p = p
        self.past = []              # 평소를 정할 기록. 줄어든 동안의 값은 들어가지 않는다
        self.last = None            # 마지막 기록
        self.start = None           # 표시한 뒤로 새로 시작한 날. 그 앞의 기록과는 비교하지 않는다
        self.anchor = None          # 표시한 날의 체중. 새 평소다
        self.before_mark = None     # 표시로 끝낸 감소의 줄기 전 평소
        self.laying = None          # 산란기를 시작한 날과 그 전의 평소
        self.drop = None
        self.sudden = False         # 마지막 값이 최근 며칠보다 크게 낮지만 기록이 적어 이어서 볼 수는 없는지
        self.dip = None             # 조금 낮은 값이 이어지는 상태: (평소, 시작한 날, 횟수)
        self.highs = 0
        self.gain = None            # 빠르게 늘었다고 본 날과 그 체중

    def _between(self, start, end):
        """start일부터 end 전날까지의 체중."""
        return [w for _, w in self.past[bisect_left(self.past, (start,)):bisect_left(self.past, (end,))]]

    def usual(self, t, stage, planned=False):
        """t일 전의 평소 체중. 견줄 기록이 없으면 None."""
        p = self.p
        if self.laying:
            return self.laying[1]
        if planned:                 # 천천히 주는 것은 정한 일이라, 7일 안에 얼마나 줄었는지만 본다
            return self._recent_high(t)
        recent = len(self._between(t - p.baseline_days, t))
        usual = _typical([w for _, w in self.past[-max(recent, p.baseline_min):]], stage)
        if self.anchor and t - self.anchor[0] <= p.slow_to:
            usual = max(usual or 0, self.anchor[1])
        return usual

    def _recent_high(self, t):
        """7일 안의 가장 높은 값. 앞뒤보다 뚝 떨어져 높은 값은 잘못 친 것으로 본다."""
        past = self.past
        first = min(bisect_left(past, (t - self.p.usual_days,)), len(past) - 1)
        spike = 1 + self.p.recovered_within
        return max((w for i, (_, w) in enumerate(past) if i >= first and not (
            0 < i < len(past) - 1 and w > spike * past[i - 1][1] and w > spike * past[i + 1][1])), default=None)

    def weigh(self, t, w, stage, planned=False):
        p = self.p
        self.last, self.sudden = (t, w), False
        if self.drop:
            self._follow_drop(t, w)
            return
        low = 1 - p.hard_drop
        usual = self.usual(t, stage, planned)
        week = [] if planned or self.laying else self._between(t - p.usual_days, t)
        reference = max((x for x in (usual, _typical(week, stage)) if x), default=None)
        if reference and w <= low * reference:
            self.drop = _Drop(reference, w)
        elif not planned and (slow := self.slow(t, w)) and slow[0] <= low * slow[1]:
            self.drop = _Drop(slow[1], w, lows=2)  # 가운데값끼리 비교한 것이라 다시 재 볼 필요가 없다
        if self.drop:
            self.dip, self.highs = None, 0
            return
        if week:
            self.sudden = w <= low * (_median(week) if stage == "adult" or len(week) < 2 else sorted(week)[-2])
        self.past.append((t, w))
        self._follow_dip(t, w, usual, planned)
        self._follow_gain(t, w, usual if stage == "adult" and not planned else None)

    def _follow_drop(self, t, w):
        p, drop = self.p, self.drop
        # 낮은 값 하나 뒤에 평소에 더 가까운 값: 낮은 값을 잘못 쟀다
        mistake = drop.lows == 1 and w > max((1 - p.hard_drop) * drop.usual, (drop.usual + drop.first) / 2)
        if not mistake and w < (1 - p.recovered_within) * drop.usual:
            self.drop = _Drop(drop.usual, drop.first, drop.lows + 1)
            return
        backs = (*drop.backs, (t, w))
        if mistake:
            self.drop = None
        elif len(backs) >= p.recovered_times and t - backs[0][0] >= p.recovered_span:
            self.drop = None
        else:
            self.drop = _Drop(drop.usual, drop.first, drop.lows, backs)
        if self.drop is None:
            self.past.extend(backs)

    def _follow_dip(self, t, w, usual, planned):
        p = self.p
        if planned and self.dip:    # 정한 감량 중에는 며칠 전과만 비교한다
            self.dip = (usual or self.dip[0], *self.dip[1:])
        low = 1 - max(p.low_by, p.low_noise * _noise(self.past[:-1], p))
        if self.dip and (w > low * self.dip[0] or t - self.dip[1] > p.low_hold):
            self.dip = None
        if self.dip:
            self.dip = (*self.dip[:2], self.dip[2] + 1)
        elif usual and w <= low * usual:
            self.dip = (usual, t, 1)

    def _follow_gain(self, t, w, usual):
        p = self.p
        high = 1 + p.gain_by
        month = self._between(t - p.gain_days, t)
        if not usual or w < high * usual or not month or w < high * min(month) or (
                # 진료받은 새가 줄기 전으로 돌아오는 것은 빠르게 는 것이 아니다
                self.before_mark and w <= (1 + p.recovered_within) * self.before_mark):
            self.highs = 0
            return
        self.highs += 1
        if self.highs == 2 and (not self.gain or t - self.gain[0] > p.gain_days or w >= high * self.gain[1]):
            self.gain = (t, w)

    def slow(self, t, w=None):
        """(최근 가운데값, 두세 달 전 가운데값). 어느 한쪽이라도 기록이 모자라면 None."""
        p = self.p
        recent = self._between(t - p.slow_recent_days + 1, t + 1) + ([] if w is None else [w])
        before = self._between(t - p.slow_to, t - p.slow_from + 1)
        if len(recent) < p.slow_recent_min or len(before) < p.slow_base_min:
            return None
        return _median(recent), _median(before)

    # ── 보호자의 표시 ──

    def restart(self, t):
        """마지막 체중을 새 평소로 삼는다. 줄어든 상태는 끝난다."""
        self.before_mark = self.drop.usual if self.drop else None
        self.past = [self.last] if self.last else []
        self.anchor = self.last
        self.start = self.last[0] if self.last else t
        self.laying = self.drop = self.dip = self.gain = None
        self.sudden, self.highs = False, 0

    def start_laying(self, t, stage):
        usual = self.usual(t, stage)
        if usual:
            self.laying = (t, usual)

    def end_laying(self):
        """알을 품어 무거웠던 동안의 체중은 평소로 치지 않는다."""
        if self.laying:
            self.past = self.past[:bisect_left(self.past, (self.laying[0],))]
            self.laying = None


def _follow(weights, care, stage_on, until, p) -> _Track:
    """until보다 앞선 (날, 순서)의 기록과 표시를 차례로 따라간다."""
    # 같은 날에는 끝난 표시 → 산란기 시작 → 체중 → 진료와 감량 시작. 그래야 표시한 날의 체중이 새 평소가 된다.
    events = [((t, 2), "weigh", w) for t, w in weights]
    for kind, start, end in care:
        if kind == LAYING:
            events.append(((start, 1), "start_laying", None))
        elif kind in (VET_SEEN, PLANNED_LOSS):
            events.append(((start, 3), "restart", None))
        if end is not None and kind in (LAYING, PLANNED_LOSS):
            events.append(((end, 0), f"end_{kind}", None))
    track = _Track(p)
    for when, what, w in sorted((e for e in events if e[0] < until), key=lambda e: e[0]):
        t = when[0]
        if what == "weigh":
            track.weigh(t, w, stage_on(t), _during(care, PLANNED_LOSS, t))
        elif what == "restart":
            track.restart(t)
        elif what == "start_laying":
            track.start_laying(t, stage_on(t))
        elif what == "end_laying":
            track.end_laying()
        elif not track.drop:        # 감량을 마쳤다. 그 전의 체중과 비교하지 않는다. 급감은 끝내지 않는다
            track.restart(t)
    return track


def _during(care, kind, t):
    return any(c.kind == kind and c.start <= t and (c.end is None or t < c.end) for c in care)


def _clean(weights, today):
    return sorted((t, w) for t, w in weights if t <= today and w > 0)


def _stage_on(stage) -> Callable[[int], str]:
    return stage if callable(stage) else lambda t: stage


class AlertLimits(NamedTuple):
    """앱이 연결되지 않았을 때 바로 알릴 기준. evaluate의 big_drop과 같은 규칙으로 찾는다."""
    weight: float | None            # 다음에 잰 체중(g, 0.1 단위)이 이 값과 같거나 작으면 big_drop이다
    recovered_weight: float | None  # 이 값부터는 돌아온 값이다
    usual_weight: float | None      # 줄기 전의 평소. 줄어든 값 하나 뒤에 이쪽에 더 가까운 값이 오면 잘못 잰 것이다
    low_days: int                   # 이미 줄어 있으면 줄어든 값의 수(2까지). 아니면 0


def alert_limits(weights, today, *, stage="adult", care=(), params=Params()) -> AlertLimits:
    """오늘 잰 체중은 기준을 바꾸지 않는다. 오늘 표시를 했으면 오늘 체중이 새 평소이므로 내일의 기준이다."""
    p, stage_on = params, _stage_on(stage)
    raw = _clean(weights, today)
    marked = any(c.kind in (VET_SEEN, PLANNED_LOSS) and c.start == today for c in care)
    day = today + 1 if marked else today
    track = _follow(raw, care, stage_on, (day, 2), p)
    planned = _during(care, PLANNED_LOSS, day)

    def after(tenths):
        trial = copy(track)
        trial.past = track.past[:]
        trial.weigh(day, tenths / 10, stage_on(today), planned)
        return trial

    def drops(tenths):
        trial = after(tenths)
        return trial.drop is not None or trial.sudden

    lows = min(track.drop.lows, 2) if track.drop else 0
    if track.last is None or not drops(1):
        return AlertLimits(None, None, None, lows)
    # 가벼울수록 크게 줄어든 것이므로 반씩 좁혀 가장 무거운 값을 찾는다. 이미 줄어 있으면 돌아온 값
    # 하나로는 끝나지 않아서 나올 수 있는 모든 체중이 기준 아래다.
    low, high = 1, round(max(w for t, w in raw if t < day) * 20)
    while low < high:
        middle = (low + high + 1) // 2
        low, high = (middle, high) if drops(middle) else (low, middle - 1)
    drop = track.drop or after(low).drop
    back = math.ceil((1 - p.recovered_within) * drop.usual * 10 - 1e-6) / 10 if drop else None
    return AlertLimits(low / 10, back, drop.usual if drop else None, lows)


def _not_gaining(raw, p: Params):
    """급성장기에 며칠에 걸쳐 늘지 않았는지. 하루 줄었다가 느는 것은 아니다."""
    last = raw[-1][0]
    before = [x for x in raw if last - 7 <= x[0] <= last - p.grow_days]
    if not before:
        return False
    day, grams = before[-1]
    later = [w for t, w in raw if t > day]
    return len(later) >= 2 and max(later) <= grams and later[-1] <= later[0] * (1 + p.grow_noise)


def _lost_after_weaning(raw, care, today, p: Params):
    """이유가 끝난 뒤 일주일 안에, 끝날 무렵의 체중보다 조금이라도 크게 줄었는지."""
    ends = [c.end for c in care if c.kind == WEANING and c.end is not None and 0 <= today - c.end <= p.weaned_days]
    if not ends or _during(care, WEANING, today):
        return False
    before = [w for t, w in raw if t < ends[-1]][-3:]
    return bool(before) and raw[-1][0] >= ends[-1] and raw[-1][1] <= (1 - p.weaned_low) * _median(before)


def evaluate(weights, today, *, food=(), mood=None, stage="adult",
             resolution=1.0, care=(), params=Params()) -> Result:
    """weights: 첫 기록부터의 [(일, g)], food: [(일, g)], care: 보호자의 표시. 체형 단계는 body_shape가 따로 본다.

    stage는 단계나, 날짜를 받아 그날의 단계를 돌려주는 함수다. 어릴 때의 기록은 그때의 규칙으로 본다.
    """
    p, stage_on = params, _stage_on(stage)
    care = [c._replace(end=None if c.end is None or c.end > today else c.end) for c in care if c.start <= today]
    track = _follow(_clean(weights, today), care, stage_on, (today + 1, 0), p)
    stage = stage_on(today)
    planned = _during(care, PLANNED_LOSS, today)
    # 표시를 하면 그 앞의 기록과는 비교하지 않는다.
    first = max(today - p.history_days, track.start if track.start is not None else today - p.history_days)
    raw = [x for x in _clean(weights, today) if x[0] >= first]

    drop = track.drop
    result = Result("tracking", None, big_drop=drop is not None or track.sudden)
    result.records_needed = max(p.records_wanted - sum(t > today - p.recent_days for t, _ in raw), 0)
    result.weight_now = track.last[1] if track.last else None
    usual = drop.usual if drop else track.last and track.usual(track.last[0], stage, planned)
    if usual:
        result.from_usual = track.last[1] / usual - 1
    if months := track.slow(today):
        result.from_months_ago = months[0] / months[1] - 1
    food_x = food_signal(food, today, p)
    changed_before = False          # 마지막 측정이 없었어도 달라졌다고 했을지

    if raw and stage != "rapid_growth":  # 급성장기는 기준 자료가 없어 추이만 보여준다
        changed_before = _estimate(result, raw, today, p, stage, resolution, food_x, mood, planned, track)

    result.notice, result.reweigh = _notice(result, track, raw, care, today, stage, p, planned, mood, changed_before)
    result.hard_rule = result.big_drop or mood == "sick"
    if result.notice == ON_PLANNED_LOSS:
        return result
    if result.notice:
        result.status = "changed"
    losing = result.notice in (BIG_DROP, BIG_DROP_FIRST, AFTER_WEANING, LOSING, LOSING_WEANING, SLOWLY_LOSING) or (
        result.status == "changed" and not planned and result.p_loss > max(result.p_gain, result.p_behavior))
    result.eating_but_losing = losing and food_x is not None and food_x >= p.food_same
    return result


def _estimate(result, raw, today, p, stage, resolution, food_x, mood, planned, track) -> bool:
    """확률과 추정값을 result에 채운다. 마지막 측정이 없었어도 달라졌다고 했을지를 돌려준다."""
    obs = [(t, math.log(w)) for t, w in raw]
    # 정한 감량은 줄어드는 것이 변화가 아니다. 산란기에는 알을 낳기 전의 평소보다 낮을 때만 줄어든 것이다.
    ignore_loss = planned or bool(
        track.laying and track.last[1] > (1 - p.low_by) * track.laying[1])

    def change(post):
        return 1 - _p(post, "stable") - (_p(post, "loss") if ignore_loss else 0)

    post = _posterior(obs, today, p, stage, resolution, food_x, mood)
    p_change = change(post)

    # 7일 변화와 현재 체중: 가설별 추정을 확률로 평균
    c_mean = c_sq = l_mean = 0.0
    for _, w, q, (m0, m1), (p00, p01, p11), _ in post:
        a = 1 - _ramp(today, w)(today - 7) if w else 0.0
        cm, cv = a * m1, a * a * p11 + 7 * p.sd_walk ** 2
        c_mean += q * cm
        c_sq += q * (cv + cm * cm)
        l_mean += q * (m0 + (m1 if w else 0.0))

    # 정확도: "최근 7일 변화량"의 사전 불확실성을 기록이 얼마나 줄였나
    v0 = 0.10 ** 2
    sd_hat = sum(q * sb for _, _, q, _, _, sb in post)
    _, _, (_, _, v) = _filter(obs, _ramp(today, 7), 0.0, v0, p, sd_hat, resolution)

    result.status = "changed" if p_change >= p.threshold else "stable"
    result.score = round(100 * (1 - p_change), 1)
    result.p_loss, result.p_gain, result.p_behavior = (_p(post, k) for k in ("loss", "gain", "behavior"))
    result.change_7d = math.expm1(c_mean)
    result.change_7d_sd = math.sqrt(max(c_sq - c_mean ** 2, 0))
    result.accuracy = min(max(1 - v / v0, 0.0), 1.0)
    result.weight_now = math.exp(l_mean)
    if len(obs) < 2 or not (result.status == "changed" or result.big_drop):
        return True
    return change(_posterior(obs[:-1], today, p, stage, resolution, food_x, mood)) >= p.threshold


def _notice(result, track, raw, care, today, stage, p, planned, mood, changed_before):
    """(무엇을 말할지, 다시 재기를 권할지). 급한 것부터 본다."""
    drop = track.drop
    if mood == "sick":              # 보호자가 "기운 없어요"라고 하면 안정이라 하지 않는다
        return (NO_ENERGY_LAYING if _during(care, LAYING, today) else NO_ENERGY), False
    if drop:
        if drop.backs:
            return BIG_DROP_RETURNING, True
        return (BIG_DROP, False) if drop.lows > 1 else (BIG_DROP_FIRST, True)
    if track.sudden:
        return (BIG_DROP, False) if changed_before and len(raw) > 1 and stage != "rapid_growth" else (BIG_DROP_FIRST, True)
    if raw and _lost_after_weaning(raw, care, today, p):
        return AFTER_WEANING, False
    if raw and stage == "rapid_growth" and _not_gaining(raw, p):
        return NOT_GAINING, False
    weaning = _during(care, WEANING, today)
    if track.dip and track.dip[2] >= p.low_times:
        return (LOSING_WEANING if weaning else LOSING), False
    if not planned and result.from_months_ago is not None and (
            result.from_months_ago <= -max(p.slow_low, p.slow_noise * _noise(track.past, p))):
        return SLOWLY_LOSING, False
    if track.gain and today - track.gain[0] < p.gain_shown:
        return FAST_GAIN, False
    if result.status == "changed":
        lost = result.p_loss > max(result.p_gain, result.p_behavior)
        return (LOSING_WEANING if weaning and lost else None), not changed_before
    return (ON_PLANNED_LOSS if planned and raw else None), False
