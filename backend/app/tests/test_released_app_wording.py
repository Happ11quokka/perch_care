"""출시된 앱에 보내는 AI의 글과 공유 리포트. 판정, 병 이름, 약은 빠지고 병원에 가라는 말은 남는다."""
import json
from datetime import date

import pytest

from app.services.answer_wording import ASK_VET_ABOUT_MEDICINE, VET_NOW
from app.tests.test_deepseek_off import photo

META = "<!-- META:category=disease|severity={}|vet={} -->\n\n"
QUESTIONS = {"ko": "콩이가 재채기를 해요", "en": "My bird sneezes", "zh": "鹦鹉打喷嚏怎么办"}
CANNOT_JUDGE = {"ko": "판단할 수 없어요", "en": "cannot tell how healthy", "zh": "无法判断健康状况"}


def answers(user, text, fakes, query=QUESTIONS["ko"], severity="caution", vet="false"):
    """앱이 스트림에서 이어 붙인 글과, 스트림이 안 될 때 쓰는 답. 둘은 같아야 한다."""
    fakes.ai_reply = (META.format(severity, vet) if severity else "") + text
    stream = user.post("/ai/encyclopedia/stream", json={"query": query})
    events = [json.loads(line.removeprefix("data: ")) for line in stream.text.splitlines() if line]
    assert events[-1]["done"] is True
    streamed = "".join(event.get("token", "") for event in events)
    whole = user.post("/ai/encyclopedia", json={"query": query}).json()["answer"]
    assert streamed.strip() == whole.strip()
    assert "META" not in whole
    return whole


# ── 백과사전 ─────────────────────────────────────────────────────────

@pytest.mark.parametrize("language, line", [
    ("ko", "콩이는 건강해요."), ("ko", "정상 범위에 있어요."), ("ko", "호흡기 감염이에요."), ("ko", "**걱정하지 않으셔도 돼요.**"),
    ("ko", "병원에 가지 않아도 돼요."), ("ko", "32g은 일반적인 범위 내에 있습니다."), ("ko", "평균 체중 범위에 속해요."),
    ("en", "32g is within the typical weight range."), ("zh", "32克在一般范围内。"), ("en", "Your bird is fine."), ("en", "It has a respiratory infection."),
    ("en", "You don't need to take her to the vet."), ("zh", "它很健康。"), ("zh", "没有问题，不用担心。"), ("zh", "不用去医院。"),
])
def test_a_verdict_is_withheld_and_the_rest_stays(user, fakes, language, line):
    keep = {"ko": "- 외풍을 막아 주세요.", "en": "- Keep the cage warm.", "zh": "- 请注意保暖。"}[language]
    text = answers(user, f"🏠 A\n- {line}\n{keep}", fakes, QUESTIONS[language])
    assert line.strip("*") not in text
    assert text.startswith(f"🏠 A\n{keep}")
    assert CANNOT_JUDGE[language] in text


@pytest.mark.parametrize("language, line, said", [
    ("ko", "- 항생제를 하루 두 번 5 mg씩 먹이세요.", "수의사와 정해 주세요"),
    ("en", "- Give meloxicam once a day.", "Let a vet who treats birds"),
    ("zh", "- 可以喂抗生素。", "请由诊治鸟类的兽医决定"),
])
def test_medicine_is_left_to_the_vet(user, fakes, language, line, said):
    text = answers(user, f"{line}\n{line}", fakes, QUESTIONS[language])
    assert line not in text
    assert text.count(said) == 1


@pytest.mark.parametrize("language, question", [
    ("ko", "감기약 먹여도 되나요? 사람 약이요"), ("ko", "타이레놀 조금 줘도 돼요?"), ("ko", "약 먹여도 되나요?"), ("ko", "다리에 약 발라도 돼요?"), ("en", "Can I give my parrot ibuprofen?"),
    ("en", "Is human medicine okay for birds?"), ("zh", "可以给鹦鹉喂人用的感冒药吗？"),
])
@pytest.mark.parametrize("severity", ["critical", "caution", None])
def test_a_question_about_medicine_is_answered_first(user, fakes, language, question, severity):
    text = answers(user, "🏠 A\n- B", fakes, question, severity)
    urgent = f"{VET_NOW[language]}\n\n" if severity == "critical" else ""
    assert text == f"{urgent}{ASK_VET_ABOUT_MEDICINE[language]}\n\n🏠 A\n- B"


@pytest.mark.parametrize("language, line", [
    ("ko", "사랑앵무의 일반적인 체중은 30~40g입니다."), ("ko", "온도는 일반적인 범위인 20~25도로 맞춰 주세요."),
    ("ko", "표준 체중 범위는 30~40g이에요."), ("en", "Budgies typically weigh 30-40g."),
    ("en", "Keep the temperature in the ideal range of 20-25°C."), ("zh", "虎皮鹦鹉一般重30到40克。"),
])
def test_general_numbers_stay(user, fakes, language, line):
    assert answers(user, f"- {line}", fakes, QUESTIONS[language]) == f"- {line}"


@pytest.mark.parametrize("question", ["체중이 약 10g 줄었어요", "약 사흘 전부터 그래요", "목욕은 약 주 1회면 되나요?", "근처 약국이 있나요?", "How much should she eat?", "药店在哪里？"])
def test_other_questions_get_no_advice_about_medicine(user, fakes, question):
    assert answers(user, "- 물을 갈아 주세요.", fakes, question) == "- 물을 갈아 주세요."


def test_only_the_sentences_about_medicine_are_replaced(user, fakes):
    text = answers(user, "따뜻하게 해 주세요. 항생제를 먹이세요. 2방울씩 하루 두 번이면 돼요. 물도 갈아 주세요.", fakes)
    assert text == ("따뜻하게 해 주세요. 물도 갈아 주세요.\n"
                    "약의 종류와 양은 조류를 진료하는 수의사와 정해 주세요. 사람이 먹는 약은 먹이지 마세요.")


@pytest.mark.parametrize("language", VET_NOW)
def test_an_emergency_starts_with_the_vet(user, fakes, language):
    """AI가 쓴 글이 모두 빠지더라도 병원에 연락하라는 말은 맨 앞에 나간다."""
    text = answers(user, "It has an infection.\nGive antibiotics.", fakes, QUESTIONS[language], "critical", "true")
    assert text.startswith(VET_NOW[language])


def test_an_urgent_sentence_is_kept_or_replaced(user, fakes):
    urgent = "정상적으로 숨쉬지 못하면 바로 병원에 가세요."
    assert answers(user, f"건강해요. {urgent}", fakes).startswith(urgent)
    given = "병원에 가기 전에 항생제를 먹이세요."
    text = answers(user, given, fakes)
    assert given not in text and VET_NOW["ko"] in text


def test_a_serious_question_always_mentions_the_vet(user, fakes):
    assert "병원에 연락해 주세요" in answers(user, "따뜻하게 해 주세요.", fakes, severity="warning", vet="true")


@pytest.mark.parametrize("text", [
    "🔍 살펴볼 점\n- **언제부터** 그러는지 적어 두세요\n\n🏥 병원\n1. 숨을 가쁘게 쉬면 바로 병원에 가세요.\n2. 물은 하루 10ml쯤 마셔요.",
    "입을 벌리고 숨 쉬면 위험한 상태이니 바로 병원에 가세요.", "기록만으로는 정상인지 알 수 없어요.",
    "아보카도는 새에게 독이 되니 주지 마세요. 먹었다면 바로 병원에 연락하세요.", "짧은 답",
])
def test_other_answers_are_unchanged(user, fakes, text):
    assert answers(user, text, fakes) == text


def test_a_short_answer_without_a_tag_is_sent(user, fakes):
    assert answers(user, "사과를 줄 수 있어요.", fakes, severity=None) == "사과를 줄 수 있어요."


def test_the_prompt_carries_the_wording_rules(user, fakes):
    answers(user, "네", fakes)
    system = fakes.ai_requests[-1]["messages"][0]["content"]
    assert "WORDING POLICY" in system and "You are not a vet" in system
    assert "가능한 원인" not in system and "응급도" not in system


# ── 사진 ─────────────────────────────────────────────────────────────

@pytest.fixture
def analyze(user, pet, fakes):
    def run(mode, reply, language="ko", **form):
        fakes.ai_reply = reply if isinstance(reply, Exception) else json.dumps(reply)
        r = user.post(f"/pets/{pet['id']}/health-checks/analyze", data={"mode": mode, "language": language, **form},
                      files=photo())
        assert r.status_code == 201, r.text
        assert user.get(f"/pets/{pet['id']}/health-checks/").json()[0]["result"] == r.json()["result"]
        return r.json()
    return run


def seen(*signs, visible=True, urgent=False):
    return {"visible": visible, "signs": list(signs), "needs_vet_now": urgent}


def test_a_photo_shows_only_what_is_visible(analyze):
    check = analyze("part_specific", seen("eye_swollen", "eye_wet", "made_up"), part="eye")
    result = check["result"]
    assert (check["status"], check["confidence_score"], result["confidence_score"]) == ("warning", None, None)
    assert (result["mode"], result["part"], result["vet_visit_needed"], result["vet_reason"]) == (
        "part_specific", "eye", True, None)
    assert [(f["area"], f["observation"], f["severity"]) for f in result["findings"]] == [
        ("eye", "눈 주위가 부어 보여요", "warning"), ("eye", "눈 주위가 젖어 있어요", "caution")]
    assert result["recommendations"] == ["조류를 진료하는 병원에 이 사진을 보여 주고 물어보세요."]


@pytest.mark.parametrize("mode", ["full_body", "part_specific", "droppings"])
@pytest.mark.parametrize("language, nothing", [
    ("ko", "눈에 띄는 점은 찾지 못했어요"), ("en", "Nothing stood out"), ("zh", "没有发现明显的地方")])
def test_nothing_seen_is_not_called_normal(analyze, mode, language, nothing):
    check = analyze(mode, seen(), language, part="beak")
    assert check["status"] == "not_visible"
    assert '"normal"' not in json.dumps(check)
    assert check["result"]["vet_visit_needed"] is False
    shown = check["result"]["recommendations"] if mode == "droppings" else [check["result"]["findings"][0]["observation"]]
    assert nothing in shown[0]


def test_droppings_use_the_rows_of_the_released_app(analyze):
    result = analyze("droppings", seen("feces_green", "feces_loose"))["result"]
    assert [(f["component"], f["color"], f["texture"], f["status"]) for f in result["findings"]] == [
        ("feces", "변이 초록색으로 보여요", "-", "not_visible"), ("feces", "-", "변의 모양이 잡혀 있지 않아요", "caution")]
    assert result["possible_conditions"] == []


@pytest.mark.parametrize("language", VET_NOW)
def test_an_urgent_photo_or_note_sends_to_the_vet(analyze, fakes, language):
    """사진에 아무것도 보이지 않아도, 보호자의 메모만으로도."""
    check = analyze("full_body", seen(visible=False, urgent=True), language, notes="피가 나요")
    assert "피가 나요" in str(fakes.ai_requests[-1]["messages"])
    assert (check["status"], check["result"]["vet_visit_needed"], check["result"]["vet_reason"]) == (
        "warning", True, VET_NOW[language])


def test_an_unreadable_reply_is_an_error_and_gives_the_check_back(user, pet, fakes):
    fakes.ai_reply = "I can't help with that"
    r = user.post(f"/pets/{pet['id']}/health-checks/analyze", data={"mode": "full_body"}, files=photo())
    assert r.status_code == 500
    assert user.get("/ai/quota").json()["vision"]["monthly_used"] == 0


FOOD = {
    "identified_items": [
        {"name": "아보카도", "safety": "toxic", "note": "새에게 독이 되니 주지 마세요. 간염이에요."},
        {"name": "사과", "safety": "safe", "note": "씨를 빼고 주세요"}],
    "nutrition_balance": "채소가 적어요. 새는 건강해요.", "overall_diet_assessment": "critical", "confidence_score": 88,
    "recommendations": ["지금 바로 병원에 가서 항생제를 처방받으세요.", "잎채소를 더해 보세요."],
}


@pytest.mark.parametrize("with_pet", [True, False])
def test_a_food_photo_keeps_the_food_and_drops_the_verdict(user, analyze, fakes, with_pet):
    if with_pet:
        result = analyze("food", FOOD)["result"]
    else:
        fakes.ai_reply = json.dumps(FOOD)
        result = user.post("/ai/vision/analyze", data={"mode": "food", "language": "ko"}, files=photo()).json()["result"]
    assert result["identified_items"] == [
        {"name": "아보카도", "safety": "toxic", "note": "새에게 독이 되니 주지 마세요."},
        {"name": "사과", "safety": "safe", "note": "씨를 빼고 주세요"}]
    assert result["nutrition_balance"] == "채소가 적어요."
    assert result["recommendations"] == ["지금 바로 병원에 가서 항생제를 처방받으세요.", "잎채소를 더해 보세요."]
    assert (result["overall_status"], result["confidence_score"]) == ("critical", None)


# 이 규칙이 생기기 전에 저장된 결과. 앱이 보낸 것처럼 넣는다.
OLD = {
    "findings": [{"aspect": "eye", "observation": "눈 주위가 부어 보여요. 결막염이에요.", "severity": "critical",
                  "possible_causes": ["결막염"], "first_aid": ["조용한 곳에 두세요.", "안약을 넣으세요."]},
                 {"aspect": "beak", "observation": "정상이에요.", "severity": "normal", "possible_causes": []}],
    "overall_status": "critical", "confidence_score": 91, "recommendations": ["항생제를 먹이세요."],
    "vet_visit_needed": True, "vet_reason": "결막염이 의심됩니다", "possible_conditions": ["결막염"],
}


def old_check(user, pet, result=OLD, **fields):
    r = user.post(f"/pets/{pet['id']}/health-checks/", json={
        "check_type": "full_body", "result": result, "confidence_score": 91, "status": "critical",
        "checked_at": f"{date.today()}T00:00:00Z", **fields})
    assert r.status_code == 201, r.text
    return r.json()


def test_an_old_result_is_softened_when_it_is_read(user, pet, sql):
    check_id = old_check(user, pet)["id"]
    [check] = user.get(f"/pets/{pet['id']}/health-checks/").json()
    assert check == user.get(f"/pets/{pet['id']}/health-checks/{check_id}").json()
    assert (check["status"], check["confidence_score"]) == ("warning", None)
    result = check["result"]
    assert set(result) == set(OLD)
    text = json.dumps(result, ensure_ascii=False)
    assert not any(word in text for word in ("결막염", "정상", "안약", "항생제", '"normal"', "91"))
    assert result["findings"][0]["observation"] == "눈 주위가 부어 보여요."
    assert result["findings"][0]["first_aid"] == ["조용한 곳에 두세요.", ASK_VET_ABOUT_MEDICINE["ko"]]
    assert (result["vet_visit_needed"], result["vet_reason"]) == (True, VET_NOW["ko"])
    assert result["recommendations"] == [ASK_VET_ABOUT_MEDICINE["ko"]]
    assert sql("SELECT status FROM ai_health_checks") == [{"status": "critical"}]  # 저장된 것은 그대로


@pytest.mark.parametrize("result", [{}, {"findings": None}, {"findings": ["a"], "recommendations": "a"},
                                    {"recommendations": [1], "language": "Korean", "vet_visit_needed": True}])
def test_an_odd_old_result_still_opens(user, pet, result):
    old_check(user, pet, result)
    assert user.get(f"/pets/{pet['id']}/health-checks/").status_code == 200


def test_not_judged_is_not_counted_as_abnormal(user, pet, analyze):
    analyze("full_body", seen())
    old_check(user, pet)
    counted = user.get(f"/pets/{pet['id']}/health-checks/abnormal").json()
    assert [check["status"] for check in counted] == ["warning"]


# ── 공유 리포트 ──────────────────────────────────────────────────────

REPORTS = {"health": f"?date_from={date.today()}&date_to={date.today()}", "vet-summary": ""}


def report(user, client, pet, kind, language):
    r = user.post(f"/reports/share/{kind}/{pet['id']}{REPORTS[kind]}", headers={"Accept-Language": language})
    page = client.get("http://testserver/api/v1/reports/view/" + r.json()["share_url"].rsplit("/", 1)[1])
    assert page.status_code == 200
    return page.text


@pytest.mark.parametrize("kind, language, words", [
    ("health", "ko", ["사진 확인 기록", "전체 외형", "진단이 아니에요"]),
    ("health", "en", ["Photo Checks", "Full Body", "not a diagnosis"]),
    ("health", "zh", ["照片确认记录", "全身外观", "不是诊断"]),
    ("vet-summary", "ko", ["사진에서 보이는 점", "전체 모습", "진단이 아니에요"]),
    ("vet-summary", "en", ["What the photos show", "Whole body", "not a diagnosis"]),
    ("vet-summary", "zh", ["照片中可见的情况", "全身", "不是诊断"]),
])
def test_a_shared_report_has_no_grade_or_score(user, client, pet, kind, language, words):
    user.post(f"/pets/{pet['id']}/weights/", json={"recorded_date": str(date.today()), "weight": 91.5})
    old_check(user, pet)
    page = report(user, client, pet, kind, language)
    assert all(word in page for word in [*words, "91.5"])
    assert not any(word in page for word in ("critical", "91%", "BHI", "/ 100", "/100", "건강지수", "신뢰도", "주의 필요"))


@pytest.mark.parametrize("language, text", [
    ("ko", "남긴 기록이 없어요"), ("en", "No records were kept"), ("zh", "没有记录")])
def test_an_empty_health_report_says_so(user, client, pet, language, text):
    assert text in report(user, client, pet, "health", language)
