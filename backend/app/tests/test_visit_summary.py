"""병원 방문 요약: 앱 화면(JSON)과 공유 링크(HTML)에 무엇이 보이고 무엇이 보이지 않는지."""
import re
from datetime import date, datetime, timedelta, timezone
from uuid import uuid4

import jwt
import pytest

from app.config import get_settings
from app.services import visit_summary_service

TODAY = datetime.now(timezone.utc).date()


def ago(days: int) -> date:
    return TODAY - timedelta(days=days)


@pytest.fixture
def weigh(user, pet):
    def run(day, weight, at=None):
        r = user.post(f"/pets/{pet['id']}/weight-measurements/", json={
            "id": str(uuid4()), "recorded_date": str(day), "measured_time": at, "weight": weight,
            "entered_at": f"{day}T12:00:00+00:00", "utc_offset_minutes": 0})
        assert r.status_code == 201, r.text
    return run


@pytest.fixture
def note(user, pet):
    def run(day, **fields):
        r = user.post(f"/pets/{pet['id']}/daily-records/", json={"recorded_date": str(day), **fields})
        assert r.status_code == 201, r.text
    return run


@pytest.fixture
def photo_check(user, pet):
    def run(check_type="droppings", at=None, status="normal", **result):
        r = user.post(f"/pets/{pet['id']}/health-checks/", json={
            "check_type": check_type, "status": status, "result": result, "confidence_score": 77,
            "checked_at": at or f"{ago(1)}T12:00:00+00:00"})
        assert r.status_code == 201, r.text
    return run


def summary(api, pet, language="ko", **params):
    r = api.get(f"/reports/vet-summary/{pet['id']}", params=params, headers={"Accept-Language": language})
    assert r.status_code == 200, r.text
    return r.json()


def share(api, pet, language="ko", **params) -> str:
    r = api.post(f"/reports/share/vet-summary/{pet['id']}", params=params, headers={"Accept-Language": language})
    assert r.status_code == 200, r.text
    return "/reports/view/" + r.json()["share_url"].rsplit("/", 1)[-1]


def page(client, path) -> str:
    r = client.get(path)
    assert r.status_code == 200, r.text
    return r.text


def test_opens_without_any_record_today(user, pet, client):
    s = summary(user, pet)
    assert (s["start"], s["end"]) == (str(ago(29)), str(TODAY))
    assert s["weights"] == s["photo_checks"] == s["memos"] == []
    assert s["bird_facts"] == ["앵무새", "나이 모름", "성별 모름"]
    html = page(client, share(user, pet))
    assert "이 기간에 잰 체중이 없어요" in html and "<svg" not in html


def test_every_measurement_is_shown_with_the_daily_value(user, pet, client, weigh):
    weigh(ago(30), 99.9)  # 기간 밖
    weigh(ago(3), 40.4)
    weigh(TODAY, 39.2, "08:10:00")
    weigh(TODAY, 38.6, "19:30:00")
    s = summary(user, pet)
    assert [(d["date"], d["weight"]) for d in s["weights"]] == [(str(ago(3)), 40.4), (str(TODAY), 38.6)]
    assert [(m["time"], m["weight"]) for m in s["weights"][1]["measurements"]] == [("08:10", 39.2), ("19:30", 38.6)]

    html = page(client, share(user, pet, until=str(TODAY)))
    assert "−1.8g" in html and "<strong>38.6g</strong>" in html
    assert "08:10 39.2g" in html and "19:30 38.6g" in html and "시각 모름" in html
    assert "보호자가 직접 잰 값 중 마지막 값" in html
    assert "99.9" not in html


def test_a_weight_of_zero_is_not_a_measured_weight(user, pet, client, weigh):
    """출시된 앱은 새를 등록할 때 0g도 보낸다. 받아 두되 잰 체중으로 보지 않는다."""
    def old_app(day, weight):
        r = user.post(f"/pets/{pet['id']}/weights/", json={"recorded_date": str(day), "weight": weight})
        assert r.status_code == 201, r.text

    for days in (8, 7, 6):
        old_app(ago(days), 0)
    assert summary(user, pet)["weights"] == []
    assert "이 기간에 잰 체중이 없어요" in page(client, share(user, pet))

    weigh(ago(6), 41, "09:00:00")
    old_app(ago(6), 0)
    weigh(TODAY, 40.8)
    assert [(d["date"], d["weight"], len(d["measurements"])) for d in summary(user, pet)["weights"]] == [
        (str(ago(6)), 41, 1), (str(TODAY), 40.8, 1)]
    html = page(client, share(user, pet))
    assert "−0.2g" in html and "+40.8g" not in html
    assert user.get(f"/pets/{pet['id']}/weights/").json()  # 보낸 앱에는 그대로 보인다


def test_the_link_shows_facts_and_never_ai_text_or_the_owner(new_user, new_pet, client, sql):
    owner = new_user("owner-name@example.com")
    pet = new_pet(owner, name="콩이", gender="male")
    checks = {
        "observed": {"check_type": "droppings", "status": "warning", "result": {
            "target": "droppings", "wording": "observed", "language": "ko", "overall_status": "warning",
            "findings": [{"code": "feces_red", "observation": "저장된 글"}], "recommendations": ["병원에 가세요"]}},
        "old": {"check_type": "part_specific", "status": "critical", "result": {
            "part": "eye", "overall_status": "critical", "vet_reason": "감염 의심",
            "findings": [{"observation": "결막염으로 보입니다", "possible_causes": ["세균 감염"]}]}},
        "nothing": {"check_type": "part_specific", "status": "normal", "result": {
            "target": "foot", "wording": "observed", "findings": [{"code": None}]}},
        "retired code": {"check_type": "part_specific", "status": "caution", "result": {
            "target": "beak", "wording": "observed", "findings": [{"code": "removed_sign"}]}},
        # 출시된 앱으로 확인했는데 부위가 보이지 않았다.
        "not seen": {"check_type": "part_specific", "status": "not_visible", "result": {
            "part": "feather", "wording": "observed", "findings": [{"code": None, "observation": "저장된 글"}]}},
        "food": {"check_type": "food", "status": "toxic", "result": {"identified_items": [{"name": "아보카도"}]}},
        "failed": {"check_type": "full_body", "status": "error", "result": {"overall_status": "error"}},
    }
    for i, body in enumerate(checks.values()):
        r = owner.post(f"/pets/{pet['id']}/health-checks/", json={
            **body, "confidence_score": 77, "image_url": "/uploads/secret.jpg",
            "checked_at": f"{ago(1)}T12:0{i}:00+00:00"})
        assert r.status_code == 201, r.text

    not_included = ["AI가 쓴 글이라 내용은 넣지 않았어요"]
    assert [(c["target"], c["lines"]) for c in summary(owner, pet)["photo_checks"]] == [
        ("깃털", ["이 사진에서는 고른 부분이 잘 보이지 않아요"]),
        ("부리", not_included),
        ("발", ["이 사진에서 눈에 띄는 점은 찾지 못했어요"]),
        ("눈", not_included),
        ("배설물", ["변에 붉은 부분이 보여요"]),
    ]
    html = page(client, share(owner, pet))
    assert "콩이" in html and "수컷" in html and "변에 붉은 부분이 보여요" in html
    user_id = str(sql("SELECT user_id FROM pets")[0]["user_id"])
    for hidden in ("결막염", "세균", "감염", "저장된 글", "병원에 가세요", "warning", "critical", "caution", "toxic",
                   "아보카도", "77", "건강지수", "uploads", "owner-name", "보호자1", user_id):
        assert hidden not in html, hidden


@pytest.mark.parametrize("language, notice", [
    ("ko", "AI가 사진 한 장만 보고"), ("en", "AI chose these sentences"), ("zh", "由 AI 仅根据一张照片"),
])
def test_the_link_says_ai_looked_at_the_photos(user, pet, client, photo_check, language, notice):
    photo_check(target="droppings", wording="observed", findings=[{"code": "feces_red"}])
    assert notice in page(client, share(user, pet, language))


def test_health_state_and_food_stay_out(user, pet, client, weigh):
    """앱이 계산한 상태와 사료 기록은 보호자가 링크로 보내기로 한 것이 아니다."""
    for days, weight in ((3, 95), (2, 95), (1, 95), (0, 80)):
        weigh(ago(days), weight)
    r = user.post(f"/pets/{pet['id']}/meals/", json={
        "id": str(uuid4()), "recorded_date": str(TODAY), "food_name": "비밀 펠릿", "grams": 6})
    assert r.status_code == 201, r.text
    assert user.get(f"/pets/{pet['id']}/health-state/").json()["status"] == "changed"

    assert set(summary(user, pet)) == {
        "bird_name", "bird_facts", "start", "end", "weights", "photo_checks", "memos"}
    html = page(client, share(user, pet))
    assert "80" in html and "비밀 펠릿" not in html
    assert not re.search("평소와|변화 있음|다시 재|changed", html)


def test_owner_text_is_escaped(user, new_pet, client, sql):
    attack = "<script>alert('x')</script>"
    pet = new_pet(user, name=f"{attack}콩이", species="<b>새</b>")
    r = user.post(f"/pets/{pet['id']}/daily-records/", json={
        "recorded_date": str(TODAY), "notes": f"{attack}\n둘째 줄", "mood": "sick"})
    assert r.status_code == 201
    r = client.get(share(user, pet))
    assert "<script" not in r.text and "<b>" not in r.text
    assert r.text.count("&lt;script&gt;") == 2
    assert "script-src" not in r.headers["Content-Security-Policy"]
    assert "default-src 'none'" in r.headers["Content-Security-Policy"]
    assert r.headers["X-Robots-Tag"].startswith("noindex")
    assert r.headers["Referrer-Policy"] == "no-referrer"
    assert r.headers["Cache-Control"] == "no-store"


def test_memos_and_mood_newest_first(user, pet, note):
    note(ago(4), notes="이유식을 조금 남겼어요")
    note(ago(3), mood="sick")
    note(ago(2), activity_level=3)  # 보여 줄 것이 없는 날
    note(ago(1), mood="good", notes="  씨앗에 관심을 보여요 ")
    assert summary(user, pet)["memos"] == [
        {"date": str(ago(1)), "mood": "좋아요", "memo": "씨앗에 관심을 보여요"},
        {"date": str(ago(3)), "mood": "없어요", "memo": None},
        {"date": str(ago(4)), "mood": None, "memo": "이유식을 조금 남겼어요"},
    ]


@pytest.mark.parametrize("language, title, target, line, mood", [
    ("ko-KR,ko;q=0.9", "병원 방문 요약", "배설물", "변이 초록색으로 보여요", "좋아요"),
    ("en", "Vet visit summary", "Droppings", "The solid part looks green", "Good"),
    ("zh-Hans-CN", "就诊摘要", "粪便", "粪便看起来是绿色", "不错"),
    ("ja", "Vet visit summary", "Droppings", "The solid part looks green", "Good"),
])
def test_written_in_the_language_of_the_app(user, pet, client, note, photo_check, language, title, target, line, mood):
    """사진을 다른 언어로 확인했어도 요약은 지금 고른 언어로 나온다."""
    note(TODAY, mood="good")
    photo_check(target="droppings", wording="observed", language="ko",
                findings=[{"code": "feces_green", "observation": "변이 초록색으로 보여요"}])
    s = summary(user, pet, language)
    assert (s["photo_checks"][0]["target"], s["photo_checks"][0]["lines"], s["memos"][0]["mood"]) == (target, [line], mood)
    html = page(client, share(user, pet, language))
    assert f"<title>{title}</title>" in html and line in html
    if not language.startswith("ko"):
        assert not re.search("[가-힣]", html.replace("코코", "").replace("앵무새", ""))


def test_uses_the_date_of_the_phone(user, pet, client, weigh, photo_check):
    """한국의 아침처럼 기기가 서버보다 하루 앞서 있어도 오늘 기록이 들어간다."""
    tomorrow = ago(-1)
    user.put("/users/me/notification-settings", json={"timezone": "Asia/Seoul", "language": "ko"})
    weigh(tomorrow, 38.6)
    photo_check(at=f"{TODAY}T20:00:00+00:00", target="eye", wording="observed", findings=[])
    s = summary(user, pet, until=str(tomorrow))
    assert s["end"] == s["weights"][0]["date"] == s["photo_checks"][0]["date"] == str(tomorrow)
    assert "38.6g" in page(client, share(user, pet, until=str(tomorrow)))
    assert summary(user, pet)["weights"] == []
    # 기기 날짜가 크게 틀리면 서버 날짜를 쓴다.
    assert summary(user, pet, until="0001-01-01")["end"] == str(TODAY)


@pytest.mark.parametrize("birth, expected", [
    ({"birth_date": str(ago(52)), "birth_precision": "day"}, f"{ago(52)}생 (생후 52일)"),
    ({"birth_date": str(ago(800))}, f"{ago(800)}생 (2살)"),
    ({"birth_precision": "approximate", "birth_date_earliest": str(ago(3 * 366)),
      "birth_date_latest": str(ago(366))}, "약 1~3살"),
    ({"birth_precision": "approximate", "birth_date_latest": str(ago(3 * 366))}, "3살 이상"),
])
def test_age_says_only_what_is_known(user, new_pet, birth, expected):
    assert summary(user, new_pet(user, **birth))["bird_facts"][1] == expected


@pytest.mark.parametrize("precision, earliest, latest, expected", [
    # 앱의 test/screens/bird/bird_age_text_test.dart와 같은 표다.
    ("day", "2026-12-23", "2026-12-23", "생후 0일"),
    ("day", "2026-09-19", "2026-09-19", "생후 95일"),
    ("day", "2026-09-14", "2026-09-14", "3개월"),
    ("day", "2025-12-24", "2025-12-24", "11개월"),
    ("day", "2025-06-23", "2025-06-23", "1살"),
    ("month", "2026-12-01", "2026-12-31", "1개월 미만"),
    ("month", "2026-04-01", "2026-04-30", "7개월"),
    ("approximate", "2025-12-23", "2026-12-23", "1살 이하"),
    ("approximate", "2023-12-23", "2025-12-23", "1~3살"),
    ("approximate", "2023-12-23", "2024-01-02", "2~3살"),
    ("approximate", "2023-12-23", "2023-12-23", "3살"),
    ("approximate", None, "2023-12-23", "3살 이상"),
])
def test_age_is_the_same_as_in_the_app(user, new_pet, monkeypatch, precision, earliest, latest, expected):
    class On(datetime):
        @classmethod
        def now(cls, tz=None):
            return cls(2026, 12, 23, 12, tzinfo=tz)

    monkeypatch.setattr(visit_summary_service, "datetime", On)
    birth = ({"birth_date_earliest": earliest, "birth_date_latest": latest} if precision == "approximate"
             else {"birth_date": earliest})
    age = summary(user, new_pet(user, birth_precision=precision, **birth))["bird_facts"][1]
    # 요약은 태어난 날을 앞에 붙이고, 대략적인 나이에는 "약"을 붙인다.
    assert age.removeprefix("약 ") == expected or age.endswith(f"생 ({expected})")


def test_only_the_owner_can_read_or_share(new_user, pet):
    other = new_user()
    assert other.get(f"/reports/vet-summary/{pet['id']}").status_code == 404
    assert other.post(f"/reports/share/vet-summary/{pet['id']}").status_code == 404


def test_later_edits_and_deletion_reach_the_link(user, pet, client, note):
    link = share(user, pet)
    note(TODAY, notes="나중에 적은 메모")
    assert "나중에 적은 메모" in page(client, link)
    assert user.delete(f"/pets/{pet['id']}").status_code == 204
    r = client.get(link)
    assert r.status_code == 404 and "기록을 찾을 수 없어요" in r.text


def test_link_from_a_released_app_still_opens(user, pet, client, weigh):
    """출시된 앱이 만든 링크: 31일 기간이 토큰에 있고, 더 옛것에는 기간이 없다."""
    weigh(ago(30), 41.5)
    r = user.post(f"/reports/share/vet-summary/{pet['id']}")
    assert list(r.json()) == ["share_url"]
    token = r.json()["share_url"].rsplit("/", 1)[-1]
    settings = get_settings()
    claims = jwt.decode(token, settings.jwt_secret, algorithms=[settings.jwt_algorithm])
    assert (claims["date_from"], claims["date_to"]) == (str(ago(30)), str(TODAY))
    expires = datetime.fromtimestamp(claims["exp"], timezone.utc)
    assert expires.date() in (ago(-7), ago(-8))
    html = page(client, f"/reports/view/{token}")
    assert "41.5g" in html and f"이 링크는 {expires.date()}까지 열려요" in html

    del claims["date_from"], claims["date_to"]
    page(client, f"/reports/view/{jwt.encode(claims, settings.jwt_secret, algorithm=settings.jwt_algorithm)}")


def test_expired_and_broken_links_get_a_plain_page(user, pet, client):
    link = share(user, pet, "zh")
    settings = get_settings()
    token = link.rsplit("/", 1)[-1]
    claims = jwt.decode(token, settings.jwt_secret, algorithms=[settings.jwt_algorithm])
    old = jwt.encode({**claims, "exp": 1}, settings.jwt_secret, algorithm=settings.jwt_algorithm)
    r = client.get(f"/reports/view/{old}")
    assert r.status_code == 410 and "链接已过期" in r.text

    for language, title in {"ko-KR": "열 수 없는 링크예요", "en-US": "This link does not work"}.items():
        r = client.get(link[:-5], headers={"Accept-Language": language})
        assert r.status_code == 400 and title in r.text
        assert r.headers["content-type"].startswith("text/html") and pet["name"] not in r.text


def test_link_is_encrypted_behind_the_proxy(user, pet):
    r = user.post(f"/reports/share/vet-summary/{pet['id']}", headers={"X-Forwarded-Proto": "https"})
    assert r.json()["share_url"].startswith("https://testserver/api/v1/reports/view/")


@pytest.mark.parametrize("variant, language, expected", [
    ("exhibition", "ko", "사랑앵무 (전시형)"),
    ("exhibition", "zh", "虎皮鹦鹉（展示型）"),
    ("exhibition", "en", "Budgerigar (exhibition)"),
    ("standard", "ko", "사랑앵무"),
])
def test_breed_form_is_written_in_the_readers_language(user, new_pet, variant, language, expected):
    breeds = user.get("/breed-standards/", headers={"Accept-Language": "en"}).json()
    breed = next(b for b in breeds if b["breed_variant"] == variant)
    bird = new_pet(user, breed_id=breed["id"])
    assert summary(user, bird, language)["bird_facts"][0] == expected
