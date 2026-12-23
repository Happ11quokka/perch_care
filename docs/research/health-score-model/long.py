"""1년 넘게 잰 새: 천천히 줄 때 언제 말하는지, 건강할 때 얼마나 자주 알리는지: python3 long.py [반복수]

simulate.py의 "주 1회쯤"은 날짜가 무작위라 7일 안에 두 번 잰 주가 있다. 여기서는 꼭 1, 3, 7, 14일마다 잰다.
"""
import math, os, random, sys
from multiprocessing import Pool
from model import evaluate

N = int(sys.argv[1]) if len(sys.argv) > 1 else 100
EVERY = (1, 3, 7, 14)
BEFORE, YEAR = 400, 365                     # 앞에 400일을 재고, 그 뒤 1년을 본다
KINDS = ("고정", "흔들림", "떠돎")           # 평소 체중이 그대로 / 3% 안팎에서 오르내림 / 하루 0.4%씩 떠돎


def level(rng, kind, monthly):
    """날마다의 진짜 체중(로그)."""
    x, out = rng.gauss(0, .03) if kind == "흔들림" else 0.0, {}
    for t in range(-BEFORE, YEAR + 1):
        if kind != "고정":
            x += rng.gauss(0, .004) - (x * .004 ** 2 / (2 * .03 ** 2) if kind == "흔들림" else 0)
        out[t] = math.log(95) + x + math.log(1 - monthly) * max(t, 0) / 30
    return out


def follow(a):
    """첫 (급한 안내, 약한 안내, 다시 재기, 무엇이든)의 날, 1년 전보다 정말 10% 넘게 가벼운 때의 (기록 수, "비슷해요", status만 stable)."""
    every, kind, noise, monthly, seed = a
    rng = random.Random(seed * 7919 + 1)
    true = level(rng, kind, monthly)
    weights = [(t, round(math.exp(true[t] + rng.gauss(0, noise)))) for t in range(-BEFORE, YEAR + 1) if t % every == 0]
    first, low, similar, quiet, lighter = {}, 0, 0, 0, False
    for i, (t, _) in enumerate(weights):
        if t <= 0:
            continue
        r = evaluate(weights[:i + 1], t)
        said = "urgent" if r.notice == "big_drop" else "reweigh" if r.reweigh else "gentle" if r.status != "stable" else None
        if said or r.unsure:
            first.setdefault("any", t)
        if said:
            first.setdefault(said, t)
        lighter |= true[t] - max(true[t - 180], true[t - 365]) <= math.log(.9)
        if true[t] - true[t - 365] <= math.log(.9):
            low += 1
            quiet += not (said or r.unsure)
            similar += not (said or r.unsure or r.records_needed)
    return [first.get(k) for k in ("urgent", "gentle", "reweigh", "any")], low, similar, quiet, lighter


def share(rows, i, until=YEAR):
    return sum(r[0][i] is not None and r[0][i] <= until for r in rows) / N


def median(rows, i):
    days = sorted(r[0][i] for r in rows if r[0][i] is not None)
    return f"{days[len(days) // 2]}일" if len(days) > N / 2 else "-"


if __name__ == "__main__":
    with Pool(max(1, (os.cpu_count() or 2) - 2)) as pool:
        print("## 1년 동안 줄 때 (변동 2%): 무엇이든 말한 새, 걸린 날 / 급한 안내, 걸린 날 / 1년 전보다 10% 넘게 가벼운데 \"비슷해요\"인 기록 (기록 부족까지)")
        for monthly in (.01, .02, .03, .05):
            for every in EVERY:
                rows = pool.map(follow, [(every, "고정", .02, monthly, s) for s in range(N)], chunksize=2)
                low, similar, quiet = (sum(r[i] for r in rows) for i in (1, 2, 3))
                print(f"한 달 {monthly:.0%} {every:2}일마다 {share(rows, 3):5.0%} {median(rows, 3):>5} / {share(rows, 0):4.0%} "
                      f"{median(rows, 0):>5} / {similar}/{low} ({quiet})", flush=True)
        print("\n## 건강한 새가 한 번이라도 받은 비율: 8주 급한, 약한, 다시 재기 / 1년 급한, 약한, 다시 재기 / 정말 10% 넘게 가벼워진 적이 있는 새")
        for kind in KINDS:
            for noise in (.02, .03):
                for every in EVERY:
                    rows = pool.map(follow, [(every, kind, noise, 0, s) for s in range(N)], chunksize=2)
                    print(f"{kind:4} {noise:.0%} {every:2}일마다", *(f"{share(rows, i, 56):4.0%}" for i in range(3)), "/",
                          *(f"{share(rows, i):4.0%}" for i in range(3)), "/", f"{sum(r[4] for r in rows) / N:4.0%}", flush=True)
