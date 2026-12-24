"""병원 초안을 공공 자료와 맞춰 app/data/hospitals/의 coordinates.csv(좌표)와 phones.csv(전화)를 만든다.

실행 (backend 폴더에서, 받은 파일을 형식별로 지정한다. 여러 개를 함께 줄 수 있다):

    uv run --no-project --python 3.12 --with pyproj python scripts/match_hospital_coordinates.py \
        --permits seoul_open_data=seoul.csv --permits national_permits=national.csv \
        --agents national_agents=agents.csv

자료를 받는 곳과 이용 조건은 docs/research/avian-hospitals/README.md의 "좌표"에 있다.

- 지번이나 도로명 주소가 정확히 같을 때만 좌표를 쓴다. 이름만 같으면 쓰지 않는다.
- 같은 주소인데 자료끼리 100m 넘게 다르면 비워 둔다.
- 전화는 주소가 같고, 이름도 한쪽이 다른 쪽에 들어 있고, 영업 중인 곳의 것만 쓴다. 한 건물에 병원이 여럿일 수 있다.
  번호가 둘 이상으로 갈리면 비워 둔다. 병원에 확인한 번호가 아니므로 서버는 '확인 안 됨'으로 다룬다.
- 지도 서비스(카카오, 네이버, 구글)의 검색 결과는 저장할 수 없으므로 이 파일에 넣지 않는다.
- 다른 지오코더를 쓰려면 같은 열로 coordinates.csv에 줄을 더하면 된다. 서버는 이 파일만 읽는다.
"""
import argparse
import csv
import math
import re
from pathlib import Path

from pyproj import Transformer

DATA = Path(__file__).resolve().parents[1] / "app" / "data" / "hospitals"
MAX_SPREAD_M = 100
# 행정구역 이름이 바뀌어 자료마다 다르게 적힌 것. 동과 번지는 그대로다.
SIDO = {"강원도": "강원특별자치도", "전라북도": "전북특별자치도",
        "광주광역시": "전남광주통합특별시", "전라남도": "전남광주통합특별시"}
SIGUNGU = {("인천광역시", "서구"): "서해구"}

# 인허가 자료의 좌표계. 두 자료에 함께 있는 서초구 39곳에서 WGS84 값과 중앙값 3m 차이로 맞았다.
to_wgs84 = Transformer.from_crs("EPSG:5174", "EPSG:4326", always_xy=True).transform


def read(path: str) -> list[dict]:
    raw = Path(path).read_bytes()
    try:
        text = raw.decode("utf-8-sig")
    except UnicodeDecodeError:
        text = raw.decode("cp949", errors="replace")
    return [{k.strip().upper(): (v or "").strip() for k, v in row.items() if k} for row in csv.DictReader(text.splitlines())]


def phone_number(raw: str, area: str | None = None) -> str | None:
    """02-123-4567 형식으로 맞춘다. 알 수 없는 형식이면 None. area는 지역번호가 빠진 8자리 번호에 붙인다."""
    digits = re.sub(r"\D", "", raw)
    if area and re.fullmatch(r"[2-9]\d{7}", digits):
        digits = area + digits
    m = (re.fullmatch(r"(02)(\d{3,4})(\d{4})", digits) or re.fullmatch(r"(050\d)(\d{3,4})(\d{4})", digits)
         or re.fullmatch(r"(0[3-7]\d)(\d{3,4})(\d{4})", digits))
    return "-".join(m.groups()) if m else None


def permits(path: str) -> list[dict]:
    """지방행정 인허가 '동물병원' CSV. 좌표는 EPSG:5174."""
    out = []
    for r in read(path):
        x, y = r["좌표정보(X)"], r["좌표정보(Y)"]
        addresses = [r.get("지번주소") or r.get("소재지전체주소") or "", r.get("도로명주소") or r.get("도로명전체주소") or ""]
        area = "02" if any(a.startswith("서울") for a in addresses) else None
        out.append({"name": r["사업장명"], "open": r["영업상태명"].startswith("영업"), "addresses": addresses,
                    "point": to_wgs84(float(x), float(y))[::-1] if x and y else None,
                    "phone": phone_number(r.get("전화번호") or r.get("소재지전화번호") or "", area),
                    "as_of": (r.get("최종수정일자") or r["최종수정시점"])[:10]})
    return out


def agents(path: str) -> list[dict]:
    """전국동물등록대행기관표준데이터 CSV. 좌표는 WGS84."""
    return [{"name": r["사업장명"], "open": True, "addresses": [r["소재지지번주소"], r["소재지도로명주소"]],
             "point": (float(r["위도"]), float(r["경도"])) if r["위도"] and r["경도"] else None,
             "phone": phone_number(r["전화번호"]), "as_of": r["데이터기준일자"]}
            for r in read(path)]


def address_key(address: str | None):
    """(시도, 시군구들, 동·리 또는 도로, 번호). 번호까지 없으면 None."""
    m = re.match(r"(\S+)\s+((?:\S+[시군구]\s+)*)(?:\S+[읍면]\s+)?(\S+?(?:동\d*가?|가|리|로|길))\s*(\d+(?:-\d+)?)(?![\d가-힣])", address or "")
    if not m:
        return None
    sido, sigungu, place, number = m.groups()
    place = re.sub(r"\d+동$", "동", place)  # 행정동(용현5동)을 법정동(용현동)으로. 번지는 법정동 기준이다
    return (SIDO.get(sido, sido), frozenset(SIGUNGU.get((sido, g), g) for g in sigungu.split()), place,
            re.sub(r"-0+$", "", number))


def same_place(a, b) -> bool:
    # 구가 새로 생기거나 빠진 자료가 있어 시군구는 한쪽이 다른 쪽에 포함되면 같다고 본다.
    return bool(a and b) and a[0] == b[0] and a[2:] == b[2:] and (a[1] <= b[1] or b[1] <= a[1])


def meters(a, b) -> float:
    return math.hypot((a[0] - b[0]) * 111_000, (a[1] - b[1]) * 111_000 * math.cos(math.radians(a[0])))


def plain(name: str) -> str:
    return re.sub(r"[\s().·]|24시|동물|병원|의료|센터|메디컬", "", name)


def same_business(a: str, b: str) -> bool:
    a, b = plain(a), plain(b)
    return a == b != "" or min(len(a), len(b)) >= 2 and (a in b or b in a)


def match_phone(hospital: dict, at_address: list[dict]) -> tuple[dict | None, str]:
    """(쓸 줄, 못 쓴 이유)"""
    same = [r for r in at_address if r["open"] and same_business(hospital["name"], r["name"])]
    if not same:
        return None, "같은 주소에 이름이 맞는 영업 중인 병원이 없음"
    listed = [r for r in same if r["phone"]]
    if not listed:
        return None, "자료에 전화번호가 없거나 형식을 알 수 없음"
    if len({r["phone"] for r in listed}) > 1:
        return None, "번호가 둘 이상: " + ", ".join(sorted({r["phone"] for r in listed}))
    return max(listed, key=lambda r: r["as_of"]), ""


def write(name: str, rows: list[dict]) -> None:
    with (DATA / name).open("w", encoding="utf-8", newline="") as f:
        writer = csv.DictWriter(f, rows[0].keys(), lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--permits", action="append", default=[], metavar="출처=파일")
    parser.add_argument("--agents", action="append", default=[], metavar="출처=파일")
    args = parser.parse_args()

    rows = []
    for option, load in ((args.permits, permits), (args.agents, agents)):
        for item in option:
            source, path = item.split("=", 1)
            for row in load(path):
                keys = [k for k in map(address_key, row["addresses"]) if k]
                rows.append({**row, "source": source, "keys": keys})

    found, skipped, phones, no_phone = [], [], [], []
    with (DATA / "hospitals-draft.csv").open(encoding="utf-8-sig") as f:
        hospitals = list(csv.DictReader(f))
    for h in hospitals:
        key = address_key(h["address"])
        everyone = [r for r in rows if any(same_place(key, k) for k in r["keys"])]
        if everyone:
            row, why = match_phone(h, everyone)
            if row:
                phones.append({"id": h["id"], "address": h["address"], "phone": row["phone"], "source": row["source"],
                               "as_of": row["as_of"], "matched_name": row["name"]})
                if h["phone"] and h["phone"] != row["phone"]:
                    print(f"전화 다름 {h['id']} {h['name']}: 공식 채널 {h['phone']}, 자료 {row['phone']}")
            else:
                no_phone.append((h, why))
        at_address = [r for r in everyone if r["point"]]
        if not at_address:
            skipped.append((h, "주소에 번지가 없음" if key is None else "같은 주소가 자료에 없음"))
            continue
        spread = max(meters(a["point"], b["point"]) for a in at_address for b in at_address)
        if spread > MAX_SPREAD_M:
            skipped.append((h, f"같은 주소의 좌표가 서로 {spread:.0f}m 다름"))
            continue
        best = max(at_address, key=lambda r: (plain(r["name"]) == plain(h["name"]), r["open"]))
        if not any(r["open"] for r in at_address):
            print(f"확인 필요 {h['id']} {h['name']}: 이 주소에 영업 중인 동물병원이 자료에 없음 ({best['name']})")
        found.append({"id": h["id"], "address": h["address"], "latitude": f"{best['point'][0]:.6f}",
                      "longitude": f"{best['point'][1]:.6f}", "source": best["source"], "matched_name": best["name"]})

    write("coordinates.csv", found)
    write("phones.csv", phones)
    print(f"좌표 {len(found)}곳, 못 찾음 {len(skipped)}곳")
    for h, why in skipped:
        print(f"  {h['id']} {h['name']}: {why}")
    print(f"전화 {len(phones)}곳. 주소는 맞지만 전화를 못 쓴 곳 {len(no_phone)}곳")
    for h, why in no_phone:
        print(f"  {h['id']} {h['name']}: {why}")


if __name__ == "__main__":
    main()
