"""기록 내보내기: 파일에 무엇이 어떻게 들어가고, 무엇이 들어가지 않는지."""
import csv
import io
import json
import time
import zipfile
from concurrent.futures import ThreadPoolExecutor
from datetime import date, datetime, timedelta, timezone
from uuid import uuid4
from xml.etree import ElementTree

import pytest

from app.tests.test_shelter_readings import second, send  # noqa: F401  fixture도 함께 쓴다
from app.tests.test_shelters import device, new_device, owned_for, switch  # noqa: F401

TODAY = datetime.now(timezone.utc).date()
HEADERS = ["날짜", "새 이름", "체중(g)", "사료(g)", "기운", "메모", "사진 확인 결과"]
ALL = ["weight", "food", "memo", "photo"]


def ago(days: int) -> date:
    return TODAY - timedelta(days=days)


def export(api, *pets, language="ko", items=ALL, format="csv", **period):
    return api.post("/exports/records", headers={"Accept-Language": language}, json={
        "pet_ids": [p["id"] for p in pets], "items": items, "format": format,
        **{k: str(v) for k, v in period.items()}})


def rows(response) -> list[list[str]]:
    assert response.status_code == 200, response.text
    return list(csv.reader(io.StringIO(response.content.decode("utf-8-sig"), newline="")))


_NS = {"x": "http://schemas.openxmlformats.org/spreadsheetml/2006/main"}


def sheet(response, number=1) -> list[list]:
    """엑셀 파일의 칸. 글은 str, 숫자와 날짜는 float, 빈칸은 None."""
    assert response.status_code == 200, response.text
    book = zipfile.ZipFile(io.BytesIO(response.content))
    texts = ["".join(t.text or "" for t in si.iter(f"{{{_NS['x']}}}t"))
             for si in ElementTree.fromstring(book.read("xl/sharedStrings.xml")).findall("x:si", _NS)]
    xml = ElementTree.fromstring(book.read(f"xl/worksheets/sheet{number}.xml"))
    assert not list(xml.iter(f"{{{_NS['x']}}}f")), "수식 칸이 있다"
    table = []
    for row in xml.iter(f"{{{_NS['x']}}}row"):
        cells = {}
        for cell in row:
            value = cell.find("x:v", _NS).text
            cells[ord(cell.get("r")[0]) - ord("A")] = texts[int(value)] if cell.get("t") == "s" else float(value)
        table.append([cells.get(i) for i in range(max(cells) + 1)])
    return table


@pytest.fixture
def record(user, pet):
    """앱의 API로 기록 하나를 남긴다: record.weight(day, 38.6)"""
    class Record:
        def __init__(self, api, bird):
            self.api, self.bird = api, bird

        def _post(self, path, **body):
            r = self.api.post(f"/pets/{self.bird['id']}/{path}/", json=body)
            assert r.status_code == 201, r.text
            return r.json()

        def of(self, api, bird):
            return Record(api, bird)

        def weight(self, day, grams, at=None):
            return self._post("weight-measurements", id=str(uuid4()), recorded_date=str(day), measured_time=at,
                              weight=grams, entered_at=f"{day}T12:00:00+00:00", utc_offset_minutes=0)

        def meal(self, day, grams, name="펠릿"):
            return self._post("meals", id=str(uuid4()), recorded_date=str(day), food_name=name, grams=grams)

        def note(self, day, **fields):
            return self._post("daily-records", recorded_date=str(day), **fields)

        def photo(self, at, target, *codes, check_type="part_specific", status="normal", **result):
            return self._post("health-checks", check_type=check_type, status=status, confidence_score=77, checked_at=at,
                              result={"target": target, "findings": [{"code": c} for c in codes], **result})

    return Record(user, pet)


def test_one_row_for_each_bird_and_day(user, pet, new_pet, record):
    other = new_pet(user, name="보리")
    record.weight(ago(2), 40.4)
    record.weight(ago(1), 39.2, "08:10:00")
    record.weight(ago(1), 38.6, "19:30:00")
    record.meal(ago(1), 0.1)
    record.meal(ago(1), 0.2)
    record.note(ago(1), mood="good", notes="씨앗에 관심을 보여요, \"많이\"\n둘째 줄")
    record.photo(f"{ago(1)}T09:00:00+00:00", "droppings", "feces_green", check_type="droppings", wording="observed")
    record.photo(f"{ago(1)}T12:00:00+00:00", "foot", wording="observed")
    record.of(user, other).weight(ago(1), 68)

    assert rows(export(user, other, pet)) == [
        HEADERS,
        [str(ago(2)), "코코", "40.4", "", "", "", ""],
        [str(ago(1)), "보리", "68.0", "", "", "", ""],  # 같은 날은 고른 순서
        [str(ago(1)), "코코", "38.6", "0.3", "좋아요", "씨앗에 관심을 보여요, \"많이\"\n둘째 줄",
         "배설물: 변이 초록색으로 보여요\n발: 이 사진에서 눈에 띄는 점은 찾지 못했어요"],
    ]


def test_period_and_items(user, pet, record):
    for days in (400, 29, 0):
        record.weight(ago(days), 40 + days / 100)
        record.note(ago(days), notes=f"메모 {days}")
    assert len(rows(export(user, pet))) == 4
    recent = rows(export(user, pet, items=["weight"], start=ago(29), end=TODAY))
    assert recent == [["날짜", "새 이름", "체중(g)"], [str(ago(29)), "코코", "40.29"], [str(TODAY), "코코", "40.0"]]
    assert rows(export(user, pet, items=["memo"], start=ago(400), end=ago(400))) == [
        ["날짜", "새 이름", "기운", "메모"], [str(ago(400)), "코코", "", "메모 400"]]
    assert export(user, pet, start=TODAY, end=ago(1)).status_code == 422
    assert export(user, pet, items=[]).status_code == 422
    assert export(user, items=ALL).status_code == 422


def test_unknown_amounts_are_blank_and_not_zero(user, pet, record):
    record.weight(ago(1), 38.6)
    for day, grams, entries in ((ago(1), 0, [{"foodName": "펠릿", "type": "serving", "grams": 10}]),
                                (ago(2), 0, [{"foodName": "펠릿", "type": "serving", "grams": 10}])):
        r = user.post(f"/pets/{pet['id']}/food-records/", json={
            "recorded_date": str(day), "total_grams": grams, "target_grams": 10, "count": 1,
            "entries_json": json.dumps(entries)})
        assert r.status_code == 201, r.text
    record.meal(TODAY, 0)  # 0g은 보호자가 적은 값이다
    assert rows(export(user, pet))[1:] == [
        [str(ago(1)), "코코", "38.6", "", "", "", ""],
        [str(TODAY), "코코", "", "0.0", "", "", ""],
    ]
    table = sheet(export(user, pet, format="xlsx"))
    assert table[1][2:] == [38.6] and table[2][2:] == [None, 0]


def test_a_weight_of_zero_is_left_blank(user, pet, record):
    for day, weight in ((ago(2), 0), (ago(1), 38.6)):
        r = user.post(f"/pets/{pet['id']}/weights/", json={"recorded_date": str(day), "weight": weight})
        assert r.status_code == 201, r.text
    assert rows(export(user, pet, items=["weight"]))[1:] == [[str(ago(1)), "코코", "38.6"]]


def test_excluded_measurements_stay_out(user, pet, record, sql):
    record.weight(ago(1), 38.6)
    shelter = record.weight(TODAY, 99.9)
    sql("UPDATE weight_measurements SET source = 'shelter' WHERE id = :id", id=shelter["id"])
    r = user.delete(f"/pets/{pet['id']}/weight-measurements/{shelter['id']}",
                    params={"deleted_at": f"{datetime.now(timezone.utc).isoformat()}"})
    assert r.status_code == 204, r.text
    assert [row[2] for row in rows(export(user, pet))[1:]] == ["38.6"]


def test_undecided_shelter_readings_stay_out(user, pet, second, device):
    """어느 새인지 아직 모르는 측정은 누구의 기록도 아니다."""
    assert send(device, 38.6, 900.0) == ["saved", "waiting"]
    weights = [(row[1], row[2]) for row in rows(export(user, pet, second))[1:]]
    assert ("코코", "38.6") in weights and "900.0" not in {weight for _, weight in weights}


def test_photo_results_never_carry_ai_text(user, pet, record):
    record.photo(f"{ago(1)}T12:00:00+00:00", None, status="critical", part="eye", overall_status="critical",
                 vet_reason="감염 의심", recommendations=["병원에 가세요"])
    record.photo(f"{ago(2)}T12:00:00+00:00", "beak", "beak_long", status="warning", wording="assertive",
                 recommendations=["부리를 갈아 주세요"])
    record.photo(f"{ago(3)}T12:00:00+00:00", None, check_type="food", status="toxic")
    record.photo(f"{ago(3)}T13:00:00+00:00", None, status="error")
    assert [row[6] for row in rows(export(user, pet))[1:]] == [
        "부리: AI가 쓴 글이라 내용은 넣지 않았어요", "눈: AI가 쓴 글이라 내용은 넣지 않았어요"]


def test_photo_is_on_the_day_of_the_phone(user, pet, record):
    user.put("/users/me/notification-settings", json={"timezone": "Asia/Seoul", "language": "ko"})
    record.photo(f"{ago(2)}T20:00:00+00:00", "eye", wording="observed")
    assert rows(export(user, pet, start=ago(1), end=ago(1)))[1][0] == str(ago(1))
    assert export(user, pet, start=ago(2), end=ago(2)).status_code == 204


FORMULAS = ["=1+1", '=HYPERLINK("https://example.com","눌러요")', "+1+cmd|' /C calc'!A0", "-1+cmd|' /C calc'!A0",
            "@SUM(1+1)", "＝1+1", "＋1+1", "－1+1", "＠SUM(1)", "- 잘 먹음", "-3*2", "-A1", "-3g (아침)"]
HARMLESS = ["-", "-3g", "-3g 빠졌어요!", "+2g 늘었어요, 다행", "-2.5g", "3-4번 먹음", "a=b", "me@example.com"]


LEADS = ["", "\t", "\r", "\r\n", " ", "\u3000", "\x01"]


def names_and_memos(user, new_pet, record, texts):
    """글마다 새 한 마리의 이름과 메모로 저장하고, CSV와 엑셀에서 읽은 (이름, 메모)를 돌려준다."""
    birds = [new_pet(user, name=text) for text in texts]
    for bird, text in zip(birds, texts):
        record.of(user, bird).note(TODAY, notes=text)
    return ([(row[1], row[5]) for row in rows(export(user, *birds))[1:]],
            [(row[1], row[5]) for row in sheet(export(user, *birds, format="xlsx"))[1:]])


def test_owner_text_does_not_become_a_formula(user, new_pet, record):
    """새 이름과 메모는 엑셀에서는 적은 그대로이고, CSV에서는 작은따옴표가 앞에 붙는다."""
    in_csv, in_excel = names_and_memos(
        user, new_pet, record, FORMULAS + [lead + text for lead in LEADS for text in ("=1+1", "-1+1")])
    clean = FORMULAS + ["=1+1", "-1+1"] * len(LEADS)
    assert in_csv == [("'" + text, "'" + text) for text in clean]
    assert in_excel == [(text, text) for text in clean]


def test_ordinary_text_is_left_alone(user, new_pet, record):
    same = [(text, text) for text in HARMLESS]
    assert names_and_memos(user, new_pet, record, HARMLESS) == (same, same)


def test_a_cell_stays_text_when_edited_in_excel(user, pet, record):
    record.note(ago(1), notes="=1+1")
    record.note(TODAY, notes="평범한 메모")
    book = zipfile.ZipFile(io.BytesIO(export(user, pet, format="xlsx").content))
    styles = ElementTree.fromstring(book.read("xl/styles.xml")).find("x:cellXfs", _NS)
    cells = {c.get("r"): c for c in ElementTree.fromstring(book.read("xl/worksheets/sheet1.xml")).iter(
        f"{{{_NS['x']}}}c")}
    assert [styles[int(cells[ref].get("s"))].get("quotePrefix") for ref in ("F2", "F3")] == ["1", None]


def test_csv_opens_in_excel_on_windows(user, new_pet, record):
    """BOM으로 UTF-8임을 알리고, 줄은 CRLF, 날짜는 어디서나 같은 뜻인 연-월-일이다."""
    bird = new_pet(user, name="小绿")
    record.of(user, bird).weight(date(2026, 3, 4), 38.6)
    r = export(user, bird)
    assert r.headers["content-type"] == "text/csv; charset=utf-8"
    assert r.content.startswith(b"\xef\xbb\xbf")
    assert r.content.decode("utf-8-sig").split("\r\n")[1] == "2026-03-04,小绿,38.6,,,,"


def test_excel_keeps_dates_and_numbers_and_explains_itself(user, pet, record):
    record.weight(date(2026, 3, 4), 38.6)
    r = export(user, pet, format="xlsx")
    assert r.headers["content-type"] == "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
    assert r.headers["cache-control"] == "no-store"
    table = sheet(r)
    assert table[0] == HEADERS
    assert table[1] == [float((date(2026, 3, 4) - date(1899, 12, 30)).days), "코코", 38.6]
    notes = [row[0] for row in sheet(r, 2)]
    assert "한 줄" in notes[0] and "마지막 값" in notes[1] and "AI가" in notes[3] and "진단이 아니에요" in notes[3]
    # 넣지 않은 항목은 설명도 없다.
    assert len(sheet(export(user, pet, format="xlsx", items=["weight"]), 2)) == 2


@pytest.mark.parametrize("language, headers, mood", [
    ("en-US,en;q=0.9", ["Date", "Bird", "Weight (g)", "Food (g)", "Energy", "Note", "Photo check"], "Good"),
    ("zh-Hans-CN", ["日期", "鸟的名字", "体重(g)", "食物(g)", "精神", "备注", "照片查看结果"], "不错"),
])
def test_written_in_the_language_of_the_app(user, pet, record, language, headers, mood):
    record.note(TODAY, mood="good")
    table = rows(export(user, pet, language=language))
    assert table[0] == headers and table[1][4] == mood


def test_no_records_gives_no_file(user, pet, record):
    record.note(TODAY, activity_level=3)  # 파일에 넣을 것이 없는 날
    for format in ("csv", "xlsx"):
        r = export(user, pet, format=format)
        assert r.status_code == 204 and r.content == b""


def test_only_my_birds(user, pet, new_user, new_pet, record, client):
    record.weight(TODAY, 38.6)
    other = new_user()
    theirs = new_pet(other)
    for pets in ([pet], [theirs, pet]):
        r = export(other, *pets)
        assert r.status_code == 404 and b"38.6" not in r.content
    assert export(client, pet).status_code in (401, 403)


def test_too_many_records_are_refused(user, pet, record, monkeypatch):
    from app.services import record_export_service
    monkeypatch.setattr(record_export_service, "MAX_ROWS", 2)
    for days in range(3):
        record.weight(ago(days), 38)
    assert export(user, pet).status_code == 413
    assert export(user, pet, start=ago(1)).status_code == 200


def test_exports_are_limited_for_each_user(user, pet, new_user, new_pet, record):
    record.weight(TODAY, 38)
    assert [export(user, pet).status_code for _ in range(7)] == [200] * 6 + [429]
    other = new_user()
    assert export(other, new_pet(other)).status_code == 204


def test_one_export_at_a_time(user, pet, record, monkeypatch):
    from app.services import record_export_service
    record.weight(TODAY, 38)
    write = record_export_service._csv
    monkeypatch.setattr(record_export_service, "_csv", lambda *args: time.sleep(1) or write(*args))
    with ThreadPoolExecutor(3) as pool:
        statuses = [r.status_code for r in pool.map(lambda _: export(user, pet), range(3))]
    assert sorted(statuses) == [200, 429, 429]
    assert export(user, pet).status_code == 200  # 끝나면 다시 만들 수 있다


def test_nothing_is_left_on_the_server(user, pet, record, monkeypatch):
    """파일은 메모리에서만 만든다."""
    import tempfile
    record.weight(TODAY, 38)
    used = []
    for name in ("mkstemp", "mkdtemp", "TemporaryFile", "NamedTemporaryFile"):
        monkeypatch.setattr(tempfile, name, lambda *a, **k: used.append(a))
    assert export(user, pet, format="xlsx").status_code == 200
    assert used == []
