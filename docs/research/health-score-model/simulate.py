"""가상 기록으로 새 모델과 단순 배점식을 비교한다: python3 simulate.py [반복수]"""
import math, os, random, sys, time
from multiprocessing import Pool
from model import evaluate

N = int(sys.argv[1]) if len(sys.argv) > 1 else 100
BREED = (70, 80, 110, 125)                  # 왕관앵무
FREQ = {"매일": 1.0, "주 3회쯤": 0.43, "주 1회쯤": 0.15}
START = 45                                  # 이 날부터 변화가 시작된다
LONG = 90                                   # 두세 달 전과 견줄 수 있게, 앞에 이만큼 더 잰 새
HEALTHY = (("변동 2%", .02, {}), ("변동 3%", .03, {}), ("변동 2%+튀는 값 5%", .02, {"heavy": True}),
           ("변동 2%+오타 1번", .02, {"typo": True}))
CHANGE = (("7일간 -10%", -.10, 7), ("30일간 -10%", -.10, 30), ("7일간 -15%", -.15, 7), ("7일간 -5%", -.05, 7))
SLOW = (("60일간 -12%", -.12, 60), ("60일간 -8%", -.08, 60))

HELD = tuple((f"{l} -{d}%", -d / 100, days) for l, days in (("하룻밤", 1), ("7일간", 7)) for d in (10, 15, 20, 25, 30))


def series(rng, freq, total, days, noise, typo=False, heavy=False, before=0, after=30):
    lvl, out = math.log(rng.uniform(85, 105)), []
    for t in range(-before, START + after + 1):
        lvl += rng.gauss(0, 0.004)
        if rng.random() > freq:
            continue
        ch = math.log(1 + total) * min(max((t - START) / days, 0), 1) if days else 0
        e = rng.gauss(0, noise) * (3 if heavy and rng.random() < 0.05 else 1)
        out.append((t, round(math.exp(lvl + ch + e))))
    if typo and out:
        i = rng.randrange(len(out) // 2, len(out))
        out[i] = (out[i][0], round(out[i][1] * rng.choice((0.8, 1.25))))
    return out


def simple(ws, today):
    """앞서 제안한 배점식: 체중 40 + 체형 30을 100점으로 환산, 80점 미만 또는 -10%."""
    w = ws[-1][1]
    prev = [(abs(t - (today - 7)), x) for t, x in ws if abs(t - (today - 7)) <= 3 and t < today]
    lo, a, b, hi = BREED
    body = 1 if a <= w <= b else max(0, (w - lo) / (a - lo)) if w < a else max(0, (hi - w) / (hi - b))
    if not prev:
        return "changed" if body < 0.8 else ""
    d = w / min(prev)[1] - 1
    return "changed" if (40 * (1 - min(abs(d) / 0.10, 1)) + 30 * body) / 70 < 0.8 or d <= -0.10 else ""


def model(ws, today):
    r = evaluate(ws, today)
    return "" if r.status == "stable" else "reweigh" if r.reweigh else "changed"


def job(a):
    """한 조건의 결과: 기록당 알림률, 새당 확정/재측정 비율, 발견율, 걸린 날, 10% 알림을 받은 비율."""
    freq, total, days, noise, kw, rule, seed = a
    fire = ev = conf = rew = big = 0
    delay = []
    for i in range(N):
        s = series(random.Random(seed * 100003 + i), freq, total, days, noise, **kw)
        seen, first = set(), None
        for k, (t, _) in enumerate(s):
            if t < 21 or (total and t <= START):
                continue
            f = globals()[rule](s[:k + 1], t)
            ev += 1
            fire += bool(f)
            seen.add(f)
            if f and first is None:
                first = t - START
        conf += "changed" in seen
        rew += "reweigh" in seen
        big += rule == "model" and any(evaluate(s[:k + 1], t).notice == "big_drop" for k, (t, _) in enumerate(s) if t > START)
        if first is not None:
            delay.append(first)
    delay.sort()
    return fire / max(ev, 1), conf / N, rew / N, len(delay) / N, delay[len(delay) // 2] if delay else None, big / N


def held(a):
    """줄어든 체중이 유지되는 30일: (처음 알린 뒤 한 번이라도 안정이라고 한 새, 처음 알린 뒤에 다시 재기를 또 권한 새, 알린 새)."""
    freq, total, days, seed = a
    flip = rew = noticed = 0
    for i in range(N):
        rng = random.Random(seed * 100003 + i)
        s = series(rng, freq, total, days, rng.choice((.01, .02, .03)))
        said = [(t, model(s[:k + 1], t)) for k, (t, _) in enumerate(s) if t > START]
        alerts = [j for j, (_, f) in enumerate(said) if f]
        if alerts:
            noticed += 1
            flip += any(not f for _, f in said[alerts[0]:])
            rew += any(f == "reweigh" for _, f in said[alerts[0] + 1:])
    return flip / max(noticed, 1), rew / max(noticed, 1), noticed / N


if __name__ == "__main__":
    t0 = time.time()
    H = [(l, f, r, (fr, 0, 0, n, kw, r, 1)) for l, n, kw in HEALTHY for f, fr in FREQ.items() for r in ("simple", "model")]
    C = [(l, f, r, (fr, tot, d, .02, {}, r, 2)) for l, tot, d in CHANGE for f, fr in FREQ.items() for r in ("simple", "model")]
    L = [(l, f, "model", (fr, 0, 0, n, {**kw, "before": LONG}, "model", 1)) for l, n, kw in HEALTHY for f, fr in FREQ.items()]
    S = [(l, f, "model", (fr, tot, d, .02, {"before": LONG, "after": d}, "model", 2)) for l, tot, d in SLOW for f, fr in FREQ.items()]
    K = [(l, f, (fr, tot, d, 3)) for l, tot, d in HELD for f, fr in FREQ.items()]
    with Pool(max(1, (os.cpu_count() or 2) - 2)) as pool:
        kept = pool.map_async(held, [x[2] for x in K], chunksize=1)
        res = pool.map(job, [x[3] for x in H + C + L + S], chunksize=1)
        kept = kept.get()
    print("## 건강한 새 (약 8주): 배점식 = 헛알림 받은 새 / 모델 = '변화 있음' 받은 새, '다시 재기' 받은 새, 기록당 알림")
    for (l, f, *_), s, m in zip(H[::2], res[0:len(H):2], res[1:len(H):2]):
        print(f"{l:18}{f:8} 배점식 {s[1]:4.0%}   모델 {m[1]:4.0%}, {m[2]:4.0%}, {m[0]:5.1%}")
    print("\n## 실제 변화 (시작 후 30일): 찾은 비율 / 걸린 날(중앙값)")
    R = res[len(H):len(H) + len(C)]
    for (l, f, *_), s, m in zip(C[::2], R[::2], R[1::2]):
        print(f"{l:14}{f:8} 배점식 {s[3]:4.0%} / {s[4]}일   모델 {m[3]:4.0%} / {m[4]}일")
    print(f"\n## 앞에 {LONG}일을 더 잰 건강한 새 (약 8주): '변화 있음', '다시 재기', 확인된 10% 알림")
    for (l, f, *_), m in zip(L, res[len(H + C):]):
        print(f"{l:18}{f:8} {m[1]:4.0%}, {m[2]:4.0%}, {m[5]:4.0%}")
    print("\n## 앞에 그만큼 더 재고 두 달에 걸쳐 줄 때 (60일 안): 찾은 비율 / 걸린 날(중앙값) / 확인된 10% 알림")
    for (l, f, *_), m in zip(S, res[len(H + C + L):]):
        print(f"{l:14}{f:8} {m[3]:4.0%} / {m[4]}일 / {m[5]:4.0%}")
    print("\n## 줄어든 체중이 유지되는 30일 (변동 1~3%): 알린 뒤 안정이라고 한 새 / 다시 재기를 또 권한 새 / 알린 새")
    for (l, f, _), (flip, rew, noticed) in zip(K, kept):
        print(f"{l:12}{f:8} {flip:4.0%} / {rew:4.0%} / {noticed:4.0%}")
    print(f"\n{time.time() - t0:.0f}초, 조건마다 {N}마리")
