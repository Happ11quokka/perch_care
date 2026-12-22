"""건강 변화 모델. 최근 체중, 먹이, 기운으로 실제 변화가 있었을 확률을 계산한다.

설명, 시뮬레이션, 한계는 docs/research/health-score-model/README.md에 있고, 그 시뮬레이션도
이 파일을 불러 쓴다. DB를 모르는 순수 계산이다. 앱의 기록을 입력으로 바꾸는 일은
health_state_service가 한다.

TODO(#47): 기준값은 수의사 검토 전이다. 모두 Params에 있고 여기만 고치면 바뀐다.
"""
from __future__ import annotations

import math
from dataclasses import dataclass, field

MOODS = ("great", "good", "normal", "bad", "sick")


@dataclass(frozen=True)
class Params:
    # ── 어떤 기록을 볼지 ──
    history_days: int = 90          # 체중을 보는 기간
    usual_days: int = 7             # 급감을 볼 때 비교하는 "평소" 기간
    food_recent_days: int = 3       # 최근 먹이
    food_base_days: int = 14        # 그 앞의 평소 먹이
    food_base_min: int = 4          # 평소 먹이 기록이 이보다 적으면 먹이는 빼고 본다
    mood_days: int = 3              # 이 안에 남긴 마지막 기운만 본다
    records_wanted: int = 4         # 체중이 이만큼 쌓이기 전에는 "평소와 비슷하다"고 말하지 않는다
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
    hard_drop: float = 0.10         # 이만큼 줄면 확률과 관계없이 알림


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
    body_step: int | None = None
    body_probs: list[float] = field(default_factory=list)
    big_drop: bool = False          # hard_drop 이상 줄었는지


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
            extra += _log_npdf(food_x - mu, fsd * fsd)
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


def evaluate(weights, today, *, food=(), mood=None, stage="adult",
             breed=None, resolution=1.0, params=Params()) -> Result:
    """weights: [(일, g)], food: [(일, g)], breed: (최소, 적정최소, 적정최대, 최대)."""
    p = params
    raw = sorted((t, w) for t, w in weights if today - p.history_days <= t <= today and w > 0)
    if not raw:
        return Result("tracking", None)
    obs = [(t, math.log(w)) for t, w in raw]

    past = [w for t, w in raw[:-1] if raw[-1][0] - p.usual_days <= t < raw[-1][0]]
    if stage == "adult" or len(past) < 2:
        usual = _median(past) if past else None
    else:                           # 자라는 새는 최근 고점과 비교. 오타 하나는 건너뛴다
        usual = sorted(past)[-2]
    hard = usual is not None and raw[-1][1] <= (1 - p.hard_drop) * usual

    if stage == "rapid_growth":     # 급성장기는 기준 자료가 없어 추이만 보여준다
        return Result("changed" if hard else "tracking", None, hard_rule=hard,
                      reweigh=hard, weight_now=raw[-1][1], big_drop=hard)

    food_x = food_signal(food, today, p)
    post = _posterior(obs, today, p, stage, resolution, food_x, mood)
    p_change = 1 - _p(post, "stable")

    # 7일 변화와 현재 체중: 가설별 추정을 확률로 평균
    c_mean = c_sq = l_mean = l_sq = 0.0
    for _, w, q, (m0, m1), (p00, p01, p11), _ in post:
        a = 1 - _ramp(today, w)(today - 7) if w else 0.0
        cm, cv = a * m1, a * a * p11 + 7 * p.sd_walk ** 2
        h = 1.0 if w else 0.0
        lm, lv = m0 + h * m1, p00 + 2 * h * p01 + h * p11
        c_mean += q * cm
        c_sq += q * (cv + cm * cm)
        l_mean += q * lm
        l_sq += q * (lv + lm * lm)
    c_sd = math.sqrt(max(c_sq - c_mean ** 2, 0))
    l_sd = math.sqrt(max(l_sq - l_mean ** 2, 1e-10))

    # 정확도: "최근 7일 변화량"의 사전 불확실성을 기록이 얼마나 줄였나
    v0 = 0.10 ** 2
    sd_hat = sum(q * sb for _, _, q, _, _, sb in post)
    _, _, (_, _, v) = _filter(obs, _ramp(today, 7), 0.0, v0, p, sd_hat, resolution)
    accuracy = min(max(1 - v / v0, 0.0), 1.0)

    sick = mood == "sick"           # 보호자가 "기운 없어요"라고 하면 안정이라 하지 않는다
    changed = p_change >= p.threshold or hard or sick
    reweigh = False
    if changed and not sick and len(obs) > 1:    # 마지막 한 번 때문에 바뀐 판정이면 다시 재도록 권한다
        before = _posterior(obs[:-1], today, p, stage, resolution, food_x, mood)
        reweigh = 1 - _p(before, "stable") < p.threshold

    step, probs = None, []
    if breed and stage == "adult":
        cdf = [_ncdf((math.log(b) - l_mean) / l_sd) for b in breed]
        probs = [cdf[0], cdf[1] - cdf[0], cdf[2] - cdf[1], cdf[3] - cdf[2], 1 - cdf[3]]
        step = probs.index(max(probs)) + 1

    return Result("changed" if changed else "stable", round(100 * (1 - p_change), 1),
                  _p(post, "loss"), _p(post, "gain"), _p(post, "behavior"),
                  math.expm1(c_mean), c_sd, accuracy, reweigh, hard or sick,
                  math.exp(l_mean), step, probs, hard)
