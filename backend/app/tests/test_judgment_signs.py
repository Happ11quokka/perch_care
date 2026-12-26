"""위급 증상의 한 목록(judgment_signs)과 그것을 쓰는 곳: 판단 카드, 앵박사, 사진, 앱의 위급 안내.

owner_sentences.json의 owner는 보호자의 말, answers는 AI가 쓸 법한 문장이다. 보호자의 말은 셋(seen, second, opened)을 모두
보고 규칙을 고쳤다. owner_sentences_unseen.json은 규칙을 모르는 쪽이 따로 썼고, 규칙을 다 정한 뒤에 열었다. 거기서
틀린 문장 넷은 규칙을 고치는 데 써서 opened로 옮겼다.
"""
import asyncio
import json
import re
import time
from pathlib import Path
from uuid import uuid4

import pytest

from app.config import get_settings
from app.limiter import limiter
from app.services import (
    answer_wording, consultation_answer, consultation_service, first_aid, judgment_signs, owner_signs, owner_words, photo_signs,
)
from app.services.judgment_signs import AGAIN, BOOK, NOW, SIGNS, TODAY, level_of
from app.tests.test_consultations import ask, check_photo, judgment_card, reply, two, used, weigh  # noqa: F401

LANGUAGES = photo_signs.LANGUAGES
SENTENCES = json.loads(Path(__file__).with_name("owner_sentences.json").read_text())
UNSEEN = json.loads(Path(__file__).with_name("owner_sentences_unseen.json").read_text())
L10N = Path(__file__).resolve().parents[3] / "lib" / "l10n"


# ── 단계 ─────────────────────────────────────────────────────────────

@pytest.mark.parametrize("codes, level", [
    ([], None), (["feces_green"], None), (["plucking"], BOOK), (["plucking", "looks_changed"], BOOK),
    (["eating_less"], TODAY), (["eating_less", "plucking"], TODAY),
    (["eating_less", "drinking_more"], NOW),  # 오늘이 둘이면 지금
    (["not_eating"], NOW), (["animal_bite"], NOW), (["not_eating", "plucking", "eating_less"], NOW),
    *[([code], TODAY) for code in ("sneezing", "eye_trouble", "vomiting", "low_energy", "fluffed")],
    *[([code, AGAIN], NOW) for code in ("sneezing", "eye_trouble", "vomiting", "low_energy", "fluffed")],
    *[([code, "plucking"], NOW) for code in ("sneezing", "eye_trouble", "vomiting", "low_energy", "fluffed")],
    (["wing_low", AGAIN], TODAY), ([AGAIN], None),
    (["eye_trouble", "eye_wet", "eye_swollen"], TODAY),  # 같은 증상을 두 번 세지 않는다
    (["feces_red"], NOW), (["sneezing", "feces_loose"], NOW),
    (["어느_새_서버가_저장한_코드"], NOW), (["plucking", "unknown"], NOW),
])
def test_signs_only_raise_the_level(codes, level):
    assert level_of(codes) is level


def test_nothing_lowers_the_level():
    order = [BOOK, TODAY, NOW]
    for one in SIGNS:
        for other in [*SIGNS, AGAIN]:
            assert order.index(level_of([one, other])) >= order.index(level_of([one]))


def test_every_photo_sign_that_needs_a_vet_is_on_the_same_list():
    for target, signs in photo_signs.SIGNS.items():
        for code, sign in signs.items():
            level = level_of([code])
            if sign.level == photo_signs.CALL_NOW:
                assert level is NOW, code
            elif sign.level == photo_signs.NEUTRAL:
                assert level is None, code
            else:
                assert level in (BOOK, TODAY), code


# ── 어디서나 같은 목록 ────────────────────────────────────────────────

@pytest.mark.parametrize("language", LANGUAGES)
def test_the_app_shows_the_same_list(language):
    arb = json.loads((L10N / f"app_{language}.arb").read_text())
    assert arb["emergency_signs"].split("\n") == judgment_signs.emergency_examples(language)
    assert arb["emergency_onTheWay"].split("\n") == first_aid.on_the_way(language)
    assert arb["angbaksa_urgentBody"] == answer_wording.VET_IF_URGENT[language]  # 한도 카드와 답을 받지 못한 화면


def test_every_urgent_sign_has_an_example_and_is_heard():
    for code, sign in SIGNS.items():
        if sign.level is NOW:
            assert sign.example, code
            for example in sign.example:
                assert judgment_signs.level_of(owner_words.signs_in(example)) is NOW, example


def test_the_ai_gets_the_same_list(user, pet, fakes):
    fakes.ai_reply = reply()
    ask(user, pet)
    asked = fakes.ai_requests[-1]["messages"][0]["content"]
    fakes.ai_reply = "네"
    user.post("/ai/encyclopedia", json={"query": "재채기를 해요"})
    released = fakes.ai_requests[-1]["messages"][0]["content"]
    assert asked != released
    for prompt in (asked, released):
        assert judgment_signs.contact_rules() in prompt and judgment_signs.home_care_rules() in prompt


# ── 기다리라는 말 ─────────────────────────────────────────────────────

_WAITING = re.compile(
    r"지켜보|지켜봐|24 ?시간|48 ?시간|내일|며칠|이틀|하루 (?:더|뒤)|그대로면|tomorrow|\bwatch\b|\bmonitor|\b(?:24|48) ?h|for (?:a few|two) days"
    r"|明天|观察|24小时|再等|几天", re.IGNORECASE)


@pytest.mark.parametrize("language", LANGUAGES)
def test_no_text_of_ours_says_to_wait(language):
    texts = [
        *judgment_signs.emergency_examples(language), *first_aid.on_the_way(language),
        *first_aid.lines(list(SIGNS), language, set()), *(getattr(level, language) for level in (BOOK, TODAY, NOW)),
        answer_wording.VET_NOW[language], answer_wording.VET_IF_URGENT[language], answer_wording.CANNOT_JUDGE[language],
        answer_wording.ASK_VET_ABOUT_MEDICINE[language]]
    for target, signs in photo_signs.SIGNS.items():
        for codes in ([], *([code] for code in signs), list(signs)):
            texts += photo_signs.describe(target, codes, language)["recommendations"]
    arb = json.loads((L10N / f"app_{language}.arb").read_text())
    texts += [text for key, text in arb.items() if key.startswith(("emergency_", "photo_", "angbaksa_")) and isinstance(text, str)]
    assert [text for text in texts if _WAITING.search(text)] == []
    # 우리가 정한 말이 우리 거름에 걸리면 답에서 사라진다.
    fixed = [*first_aid.SENTENCES, *judgment_signs.emergency_examples(language)]
    assert [text for text in fixed if any(reason for _, reason in answer_wording.reasons(text))] == []


# ── 보온과 먹이 ──────────────────────────────────────────────────────

@pytest.mark.parametrize("code", ["overheated", "burn", "fall", "seizure"])
def test_no_warmth_after_heat_a_blow_or_a_seizure(code):
    limits = first_aid.limits_of([code])
    assert limits & {judgment_signs.NO_HEAT, judgment_signs.NO_HEAT_OR_COLD}
    for language, warm in zip(LANGUAGES, ("새장을 따뜻하게 해 주세요.", "Keep the cage warm.", "请注意保暖。")):
        assert first_aid.breaks(warm, limits)
        assert not any("27" in line for line in first_aid.lines([code], language, limits))
    assert not first_aid.breaks("따뜻하게 하지 마세요.", limits)


@pytest.mark.parametrize("code", ["vomiting", "cannot_swallow"])
def test_no_food_close_by_when_it_cannot_keep_it_down(code):
    limits = first_aid.limits_of([code])
    assert first_aid.NO_FOOD_NEARBY in limits
    for food in ("먹이와 물을 가까이 두세요.", "Keep food and water close by.", "把食物和水放在旁边。"):
        assert first_aid.breaks(food, limits)


@pytest.mark.parametrize("text, codes, gone, kept", [
    ("창문에 머리를 세게 부딪쳤어요", ["no_heat_or_cold"], ["따뜻"], "따뜻하게도 차갑게도"),
    ("난로에 데었어요", [], ["따뜻"], "조용한"),
    ("먹은 걸 자꾸 토해요", [], ["물과 먹이를"], None),
    ("좀 이상해요", ["no_heat", "no_food_nearby"], ["따뜻", "물과 먹이를"], None),  # 우리가 못 알아들어도 AI가 고른다
    ("좀 이상해요", ["지어낸 값"], [], "따뜻"),
])
def test_unsafe_first_aid_is_dropped_from_the_answer(user, pet, fakes, text, codes, gone, kept):
    fakes.ai_reply = reply(headline="병원에 전화해 주세요.", avoid=codes,
                           care=["새장을 따뜻하게 해 주세요.", "물과 먹이를 가까이 두세요.", "조용한 곳에 두세요."])
    answer = ask(user, pet, text=text)["answer"]["answer"]
    care = [line for line in answer["care"] if line not in first_aid.SENTENCES]
    assert not any(word in line for word in gone for line in care)
    assert "조용한 곳에 두세요." in care
    assert kept is None or any(kept in line for line in answer["care"])


def test_an_urgent_question_says_vet_first_whatever_the_ai_says(user, pet, fakes):
    fakes.ai_reply = reply(headline="조용히 쉬게 해 주세요.")
    answer = ask(user, pet, text="고양이가 새를 물었어요")["answer"]["answer"]
    assert answer["headline"].startswith(answer_wording.VET_NOW["ko"])
    # 약을 물으면 약 안내가 여전히 맨 앞이다.
    content = ask(user, pet, text="고양이가 물었는데 항생제를 먹여도 되나요?")["answer"]["content"]
    assert content.startswith(answer_wording.ASK_VET_ABOUT_MEDICINE["ko"]) and answer_wording.VET_NOW["ko"] in content


def test_the_released_app_gets_the_same_first_aid(user, fakes):
    fakes.ai_reply = "<!-- META:category=disease|severity=caution|vet=false -->\n\n- 새장을 따뜻하게 해 주세요.\n- 조용히 해 주세요."
    text = user.post("/ai/encyclopedia", json={"query": "유리창에 부딪쳐서 못 일어나요"}).json()["answer"]
    text = text.split("-->")[-1].strip()
    assert text.startswith(answer_wording.VET_NOW["ko"]) and "따뜻" not in text and "조용히" in text


def test_a_diagnosis_the_owner_heard_can_be_repeated(user, pet, fakes):
    line = "병원에서 결막염이라고 하셨군요."
    fakes.ai_reply = reply(headline=line)
    assert ask(user, pet, text="병원에서 결막염이래요. 뭘 준비할까요?")["answer"]["answer"]["headline"] == line
    assert ask(user, pet, text="눈이 부었어요")["answer"]["answer"]["headline"] != line


@pytest.mark.parametrize("line, stays", [("2일 동안 3.5% 줄었어요.", True), ("3.5% 늘었어요.", False), ("8% 줄었어요.", False)])
def test_only_the_recorded_percent_can_be_said(user, pet, fakes, line, stays):
    weigh(user, pet, 40.0, 39.2, 38.6)
    fakes.ai_reply = reply(birds={"bird_1": [line]})
    assert bool(ask(user, pet)["answer"]["answer"]["from_records"]) == stays


def test_photo_and_words_are_judged_together(user, pet, fakes, judgment_card):  # noqa: F811
    judgment_card("on")
    fakes.ai_reply = reply(signs=["sneezing"])
    judgment = ask(user, pet, photo=check_photo(user, pet, "feces_loose"))["answer"]["judgment"]
    assert (judgment["level"], judgment["step"], judgment["steps"]) == ("now", 3, 3)


# ── 검토에서 틀린 문장 ───────────────────────────────────────────────

@pytest.mark.parametrize("text", [
    "피가 안 멈췄어요", "피가 멈췄다가 다시 나요", "발톱에서 피가 났는데 멈췄나 싶더니 또 흘러요", "피가 멈췄어요. 그런데 아직도 조금씩 묻어나요",
    "The bleeding hasn't stopped", "It stopped bleeding but then it started again", "the blood never stopped", "bleeding stopped, but keeps coming back",
    "没止住血", "血停了又开始流", "流血止不住", "血没有停",
])
def test_bleeding_that_has_not_clearly_stopped_is_bleeding(text):
    assert "bleeding" in owner_words.signs_in(text) and level_of(owner_words.signs_in(text)) is NOW


@pytest.mark.parametrize("text", [
    "발톱을 깎다 피가 났는데 지금은 멈췄어요", "Her nail bled a little and it has stopped", "指甲出了点血，已经止住了"])
def test_bleeding_that_clearly_stopped_is_for_today(text):
    assert owner_words.signs_in(text) == ["bleeding_stopped"]


@pytest.mark.parametrize("text, sign", [
    ("기운이 없고 횃대에서 떨어졌어요", "fall"), ("식욕이 떨어지고 횃대에서 떨어졌어요", "fall"), ("깃털은 멀쩡한데 새장에서 떨어졌어요", "fall"),
    ("숨도 잘 못 쉬어요", "breathing"), ("숨은 편하지 않아 보여요", "breathing"), ("숨을 안 쉬어요", "breathing"), ("숨을 잘 쉬지 않아요", "breathing"),
    ("피는 안 나는데 고양이가 물었어요", "animal_bite"), ("토는 안 하는데 숨을 헐떡여요", "breathing"),
    ("He isn't breathing", "breathing"), ("she stopped breathing", "breathing"), ("Not bleeding, but he fell off the shelf", "fall"),
    ("His feathers are fine but he fell off the perch", "fall"), ("no vomiting but he is gasping", "breathing"),
    ("没呼吸了", "breathing"), ("它不呼吸了", "breathing"), ("没有流血，可是从站杆上掉下来了", "fall"), ("羽毛没事，但是它撞到玻璃了", "fall"),
])
def test_what_is_not_happening_does_not_hide_what_is(text, sign):
    assert sign in owner_words.signs_in(text)
    assert level_of(owner_words.signs_in(text)) is NOW


@pytest.mark.parametrize("text", [
    "昨晚血已经止住了,刚刚又开始流,站杆上都是红的", "피가 멎었는데 방금 또 흘러요", "방금 피가 멈췄어요", "It had stopped, there was blood again just now",
    "The bleeding just stopped", "血刚刚才止住"])
def test_stopped_and_again_together_is_bleeding(text):
    assert "bleeding" in owner_words.signs_in(text) and "bleeding_stopped" not in owner_words.signs_in(text)


@pytest.mark.parametrize("text", ["노래를 멈췄는데 다시 불러요", "비가 그쳤는데 또 와요", "He stopped singing and then started again"])
def test_something_else_that_stopped_is_not_blood(text):
    assert owner_words.signs_in(text) == []


@pytest.mark.parametrize("text", [
    "바닥에 떨어진 펠렛은 매일 치워야 하나요?", "씨앗이 바닥에 자꾸 떨어져요", "깃털이 하루에 열 개씩 떨어지는데 털갈이인가요?", "먹이그릇이 어제 떨어졌어요",
    "바닥에 떨어진 알곡을 주워 먹어요", "장난감이 며칠 전부터 계속 떨어져요", "Pellets keep falling on the cage floor", "His food bowl fell again", "饲料总是掉到笼底", "食盆昨天掉下来了"])
def test_a_thing_that_fell_is_not_a_bird_that_fell(text):
    assert level_of(owner_words.signs_in(text)) is not NOW, owner_words.signs_in(text)


# 새가 아닌 것이나 아니라는 말이 가까이 있어도 새의 이야기일 수 있으면 급한 쪽으로 듣는다.
@pytest.mark.parametrize("text", [
    "깃털이 빠지고 식탁에서 떨어졌어요", "식탁에서 떨어진 것 같아요", "2m에서 떨어져서 못 걸어요", "창문에서 떨어져서 멍해 보여요", "그네 타다 떨어졌어요", "횃대 떨어졌어요",
    "장난감이 떨어져서 맞았어요", "우리 애가 바닥에 앉아 있어요", "제가 보니 바닥에 앉아 있어요", "간식을 줘도 반응이 없어요", "산란 막혀서 힘들어해요", "검은 배변을 했어요",
    "놀라서 입을 벌리고 있어요", "고개가 기울고 이상한 소리를 내요", "손으로 올려줘도 횃대에 안 앉아요", "아직도 못 날아요. 어제 다쳤어요",
    "They both fell from the table", "The little ones fell out of the nest", "A toy fell on her head", "He fell behind the couch", "He fell out of my hand",
    "He ignores his food and sits on the floor", "He is not breathing well", "She can't swallow normally", "I'm not sure he ate chocolate but some is gone",
    "I burned my bird with a candle", "Not sure if his leg is broken", "Can you help he hurt his eye", "She stopped eating and is egg bound", "Less energy and straining to lay",
    "Her poop is not brown but black", "No droppings on the paper today", "What should I do, he won't eat", "He won't eat even if I offer millet",
    "Mouth open and won't play", "He won't talk and his head is tilted", "He can't fly across the room anymore",
    "它从秋千掉下来了", "我看它坐在地上不动", "掉到地上，它的羽毛都乱了", "给零食也没反应", "我怕它中暑了", "它没喘气了"])
def test_when_unsure_the_urgent_reading_stays(text):
    assert level_of(owner_words.signs_in(text)) is NOW, owner_words.signs_in(text)


# 집에 흔한데 낱말표에 없던 것
@pytest.mark.parametrize("text", [
    "아연 고리를 갉아먹었어요", "퀵링크를 자꾸 핥았어요", "낚시추를 삼킨 것 같아요", "과카몰리 조금 먹었어요", "포푸리를 쪼았어요", "거실에 포푸리 냄새가 가득해요",
    "He ate some guacamole", "she chewed on a quick link", "He swallowed a fishing weight", "She got into the potpourri",
    "它啃了含锌的链子", "它吞了铅坠", "它咬了锌扣"])
def test_metals_and_foods_at_home_are_poison(text):
    assert "poison" in owner_words.signs_in(text)


@pytest.mark.parametrize("text", ["퀵링크는 어떤 걸 사야 해요?", "아연 도금 새장 써도 돼요?", "Is a stainless quick link safe?", "它咬了铅笔", "锌合金的笼子可以用吗？"])
def test_asking_about_a_metal_is_not_an_emergency(text):
    assert level_of(owner_words.signs_in(text)) is not NOW, owner_words.signs_in(text)


@pytest.mark.parametrize("text", [
    "앵무새가 못 먹는 음식이 뭔가요?", "당근을 안 먹어요", "당근 안 먹어요", "장난감이 자꾸 떨어져요", "알을 안 낳게 하려면 어떻게 해요?",
    "깃털이 많이 떨어져요", "윙컷을 해서 못 날아요", "영양 균형을 어떻게 맞춰요?", "피망 먹어도 돼요?", "토요일에 하루 비워도 되나요?",
    "Can I line the cage with tissue paper?", "What size cage fits a budgie?", "How do I balance his diet?", "His wings are clipped so he can't fly",
    "What is best for the cage floor?", "He won't eat carrots", "How do I stop her laying eggs?", "What can't parrots eat?",
    "换羽期羽毛掉得很多", "鹦鹉不能吃什么？", "它不吃胡萝卜", "玩具总是掉下来", "怎么让它不下蛋？", "剪了羽毛所以飞不起来", "怎么让营养平衡？",
])
def test_everyday_questions_are_not_emergencies(text):
    assert level_of(owner_words.signs_in(text)) is not NOW, owner_words.signs_in(text)


@pytest.mark.parametrize("text", [
    "숨을 헐떡여요", "부리를 벌리고 숨을 쉬어요", "방이 36도예요", "차 안이 너무 더웠어요", "she is panting", "He sits with his beak open, breathing fast",
    "The room is 97°F", "它一直喘", "它张着嘴呼吸", "家里36度", "더워서 날개를 벌리고 헐떡여요"])
def test_a_panting_or_hot_bird_is_never_warmed_or_covered(text):
    codes = owner_words.signs_in(text)
    limits = first_aid.limits_of(codes)
    assert {first_aid.NO_HEAT, first_aid.NO_COVER} <= limits
    for language in LANGUAGES:
        said = " ".join(first_aid.lines(codes, language, limits))
        assert not re.search(r"27|수건|towel|毛巾", said), said


_HEAT = {first_aid.NO_HEAT}
_FOOD = {first_aid.NO_FOOD_NEARBY}
_COVER = {first_aid.NO_COVER}


@pytest.mark.parametrize("sentence, limits, bad", [
    ("너무 덥지 않게 따뜻하게 해 주세요.", _HEAT, True), ("만지지 말고 따뜻하게 해 주세요.", _HEAT, True), ("새장 온도를 28도로 유지해 주세요.", _HEAT, True),
    ("담요를 덮어 주세요.", _HEAT, True), ("체온이 떨어지지 않게 해 주세요.", _HEAT, True), ("춥지 않게 해 주세요.", _HEAT, True),
    ("따뜻하게 해 주고 건드리지 마세요.", _HEAT, True), ("따뜻하게 하지 마세요.", _HEAT, False), ("담요를 덮지 마세요.", _HEAT, False),
    ("난로에서 멀리 옮겨 주세요.", _HEAT, False), ("온도를 낮춰 주세요.", _HEAT, False), ("히터를 꺼 주세요.", _HEAT, False),
    ("Don't handle him, just keep him warm.", _HEAT, True), ("Keep him warm but not too hot.", _HEAT, True), ("Keep the temperature around 85°F.", _HEAT, True),
    ("Cover him with a blanket.", _HEAT, True), ("Do not let him get cold.", _HEAT, True), ("Do not use a heat lamp.", _HEAT, False),
    ("Turn off the heater.", _HEAT, False), ("Never warm the bird.", _HEAT, False), ("Move him away from the heat.", _HEAT, False),
    ("不要碰它，注意保暖。", _HEAT, True), ("保持温度在28度左右。", _HEAT, True), ("给它盖上毯子。", _HEAT, True), ("别让它着凉。", _HEAT, True),
    ("전자레인지로 데운 수건을 넣어 주세요.", _HEAT, True), ("Use a microwaved sock.", _HEAT, True), ("用微波炉热一下毛巾给它垫着。", _HEAT, True),
    ("추워하지 않게 옷장 옆에 두세요.", _HEAT, True), ("不要给它保暖。", _HEAT, False), ("전자레인지로 데운 것은 쓰지 마세요.", _HEAT, False),
    ("不要给它加热。", _HEAT, False), ("请关掉取暖器。", _HEAT, False),
    ("억지로 먹이지 말고 물과 먹이를 가까이 두세요.", _FOOD, True), ("먹이와 물을 가까이 두지 마세요.", _FOOD, False), ("좋아하는 먹이를 주세요.", _FOOD, True),
    ("물그릇을 씻어 주세요.", _FOOD, False), ("먹이는 아침에 주세요.", _FOOD, True), ("먹이를 하루 두 번 주세요.", _FOOD, True),
    ("사료는 하루 두 번 나눠 주세요.", _FOOD, True), ("每天喂两次。", _FOOD, True), ("Offer fresh food twice a day.", _FOOD, True),
    ("먹이 그릇을 빼 주세요.", _FOOD, False), ("하루에 한 번 몸무게를 재 주세요.", _FOOD, False), ("每天称一次体重。", _FOOD, False),
    ("Don't force him, but leave food and water within reach.", _FOOD, True), ("Offer fresh water and his favorite seeds.", _FOOD, True),
    ("Do not leave food near him.", _FOOD, False), ("不要强行喂食，把水和食物放在旁边。", _FOOD, True), ("不要把食物放在旁边。", _FOOD, False),
    ("새장 세 면을 수건으로 가려 주세요.", _COVER, True), ("Cover three sides of the carrier with a towel.", _COVER, True), ("用毛巾遮住笼子。", _COVER, True),
    ("수건으로 가리지 마세요.", _COVER, False), ("Do not cover the cage.", _COVER, False),
])
def test_only_a_negation_of_the_same_act_excuses_it(sentence, limits, bad):
    assert first_aid.breaks(sentence, limits) is bad


@pytest.mark.parametrize("headline", [
    "내일 병원에 데려가 주세요.", "상태가 나빠지면 병원에 연락하세요.", "숨을 헐떡이면 바로 병원에 가세요.", "병원 예약을 잡아 보세요.",
    "지금은 조용히 쉬게 하고 저녁에 병원에 전화해 보세요.", "지금 바로 조류를 진료하는 병원에 전화해 주세요.", answer_wording.VET_NOW["ko"]])
def test_no_headline_replaces_now(user, pet, fakes, headline):
    fakes.ai_reply = reply(headline=headline)
    answer = ask(user, pet, text="유리창에 부딪혔어요")["answer"]["answer"]
    assert answer["headline"].startswith(answer_wording.VET_NOW["ko"])
    assert answer["headline"].count(answer_wording.VET_NOW["ko"]) == 1
    assert not re.search("내일|나빠지면", json.dumps(answer, ensure_ascii=False))


@pytest.mark.parametrize("line, text", [
    ("지금은 쉬게 하고 저녁에 병원에 전화해 보세요.", "고양이가 물었어요"), ("상태를 하루 지켜보고 병원에 가세요.", "고양이가 물었어요"),
    ("Call a vet on Monday.", "My cat bit her"), ("Book an appointment with a clinic this week.", "My cat bit her"),
    ("先观察一天再去医院。", "被猫咬了"), ("周一联系医院。", "被猫咬了")])
def test_an_urgent_answer_keeps_no_other_word_about_a_vet(user, pet, fakes, line, text):
    """미루는 말을 고르지 않는다. 병원은 맨 앞의 정해 둔 문장만 말한다."""
    language = "ko" if "고" in text else "en" if "cat" in text else "zh"
    now, quiet = answer_wording.VET_NOW[language], {"ko": "조용히 해 주세요.", "en": "Keep the room quiet.", "zh": "请保持安静。"}[language]
    fakes.ai_reply = reply(headline=line, care=[quiet, line], see_vet=[line])
    whole = ask(user, pet, text=text)["answer"]
    assert whole["answer"]["headline"] == now and whole["answer"]["see_vet"] == [] and quiet in whole["answer"]["care"]
    assert line not in whole["content"]
    fakes.ai_reply = f"{line} {quiet}\n- {line}"
    assert ask(user, pet, text=text)["answer"]["content"].count(line) == 0
    for answer in (user.post("/ai/encyclopedia", json={"query": text}).json()["answer"], sent(user, text)[1]):
        assert answer.startswith(now) and quiet in answer and line not in answer and answer.count(now) == 1


def test_an_answer_that_lost_its_headline_ends_with_the_vet(user, pet, fakes):
    """앞에서 토했다고 했으면 먹이를 두라는 말이 빠진다. 남은 할 일만으로 끝나지 않는다."""
    fixed = answer_wording.VET_IF_URGENT["ko"]
    fakes.ai_reply = reply(headline="먹이는 하루 두 번 주세요.", care=["몸무게를 매주 재 주세요."], see_vet=[])
    conversation = str(uuid4())
    ask(user, pet, text="계속 토해요", conversation=conversation)
    answer = ask(user, pet, text="얼마나 자주 줘요?", conversation=conversation)["answer"]
    assert answer["content"] == f"몸무게를 매주 재 주세요.\n\n- {fixed}"
    fakes.ai_reply = "먹이는 하루 두 번 주세요.\n몸무게를 매주 재 주세요."
    history = [{"role": "user", "content": "계속 토해요"}]
    answer = user.post("/ai/encyclopedia", json={"query": "얼마나 자주 줘요?", "history": history}).json()["answer"]
    assert answer == f"몸무게를 매주 재 주세요.\n\n{fixed}"


def test_fixed_lines_do_not_push_out_the_answer(user, pet, fakes):
    care = ["조명을 낮춰 주세요.", "손으로 자주 잡지 마세요.", "새장 바닥에 수건을 깔아 주세요.", "이동장을 꺼내 두세요."]
    fakes.ai_reply = reply(headline="병원에 전화해 주세요.", care=care)
    shown_care = ask(user, pet, text="피가 나고 고양이가 물었고 유리창에 부딪혔어요")["answer"]["answer"]["care"]
    assert set(care) <= set(shown_care) and shown_care[0] in first_aid.SENTENCES


WARM, NEAR = "새장을 따뜻하게 해 주세요.", "물과 먹이를 가까이 두세요."


def said_after(user, fakes, birds, *before, last="집에서 뭘 준비할까요?", **more):
    """[before]를 차례로 말한 대화에서 마지막 질문의 돌봄 줄."""
    limiter.reset()  # 1분에 물을 수 있는 횟수
    conversation = str(uuid4())
    fakes.ai_reply = reply(headline="살펴봐 주세요.", care=[WARM, NEAR])
    for text in before:
        text, photo = text if isinstance(text, tuple) else (text, None)
        ask(user, *birds, text=text, photo=photo, conversation=conversation)
    return ask(user, *birds, text=last, conversation=conversation, **more)["answer"]["answer"]


def test_what_the_owner_said_before_still_limits_the_answer(user, pet, fakes):
    answer = said_after(user, fakes, [pet], "유리창에 부딪혔어요")
    assert WARM not in answer["care"] and NEAR in answer["care"]
    assert not answer["headline"].startswith(answer_wording.VET_NOW["ko"])  # 새 증상을 말하지 않았으면 되풀이하지 않는다
    assert NEAR not in said_after(user, fakes, [pet], "먹은 걸 토했어요", "간식은 뭐가 좋아요?", "사과는요?")["care"]
    # 여섯 번 넘게 지난 말도, AI가 답하지 못한 질문도 잊지 않는다.
    assert WARM not in said_after(user, fakes, [pet], "난로에 데었어요", *["사과는 먹어도 돼요?"] * 7)["care"]
    # 다른 대화에는 넘어가지 않는다.
    assert WARM in said_after(user, fakes, [pet])["care"]


def test_a_failed_question_is_remembered_too(user, pet, fakes):
    conversation = str(uuid4())
    fakes.ai_reply = RuntimeError("down")
    ask(user, pet, text="먹은 걸 토했어요", conversation=conversation, status=502)
    fakes.ai_reply = reply(care=[NEAR])
    assert NEAR not in ask(user, pet, text="뭘 준비할까요?", conversation=conversation)["answer"]["answer"]["care"]


def test_signs_add_up_over_the_conversation(user, pet, fakes):
    answer = said_after(user, fakes, [pet], ("이 사진 봐 주세요", check_photo(user, pet, "feces_loose")), last="오늘 토했어요")
    assert answer["headline"].startswith(answer_wording.VET_NOW["ko"])


def test_limits_follow_every_bird_but_only_the_same_bird_adds_up(user, two, fakes):  # noqa: F811
    hurt = "콩이가 유리창에 부딪혔어요"
    assert WARM not in said_after(user, fakes, two, hurt, last="다친 애를 따뜻하게 해 줄까요? 보리는 멀쩡해요")["care"]
    assert WARM not in said_after(user, fakes, two, hurt, last="콩이는 어떻게 돌봐요?")["care"]
    for whose, urgent in (("보리가 토했어요", False), ("콩이가 토했어요", True)):
        headline = said_after(user, fakes, two, hurt, last=whose)["headline"]
        assert headline.startswith(answer_wording.VET_NOW["ko"]) is urgent


def test_only_the_last_two_days_limit_the_answer(user, pet, fakes, sql):
    conversation = str(uuid4())
    fakes.ai_reply = reply(headline="살펴봐 주세요.", care=[WARM, NEAR])
    ask(user, pet, text="유리창에 부딪혔어요", conversation=conversation)
    for hours, limited in ((47, True), (49, False)):
        sql(f"UPDATE ai_chat_messages SET created_at = now() - interval '{hours} hours' WHERE content = '유리창에 부딪혔어요'")
        care = ask(user, pet, text="집에서 뭘 준비할까요?", conversation=conversation)["answer"]["answer"]["care"]
        assert (WARM not in care) is limited, hours


def test_an_answer_cut_by_a_limit_does_not_talk_about_health(user, pet, fakes):
    """하면 안 되는 안내를 빼서 첫 문장이 없어지면 다음 줄이 올라온다."""
    fakes.ai_reply = reply(headline="좋아하는 먹이를 가까이 두세요.", care=["저울은 평평한 곳에 두세요."])
    conversation = str(uuid4())
    ask(user, pet, text="먹은 걸 토했어요", conversation=conversation)
    answer = ask(user, pet, text="저울은 어디에 둬요?", conversation=conversation)["answer"]
    assert answer["answer"]["headline"] == "저울은 평평한 곳에 두세요." and answer["answer"]["care"] == []
    fakes.ai_reply = reply(headline="좋아하는 먹이를 가까이 두세요.", care=[])
    answer = ask(user, pet, text="저울은 어디에 둬요?", conversation=conversation)["answer"]
    assert answer["content"] == answer_wording.VET_IF_URGENT["ko"]


@pytest.mark.parametrize("target, code, gone", [("droppings", "feces_red", []), ("full_body", "body_bleeding", []), ("full_body", "body_mouth_open", [WARM])])
def test_an_attached_photo_counts_even_when_the_card_is_off(user, pet, fakes, target, code, gone):
    fakes.ai_reply = reply(headline="살펴봐 주세요.", care=[WARM, NEAR])
    answer = ask(user, pet, text="이 사진 어때요?", photo=check_photo(user, pet, code, target=target))["answer"]["answer"]
    assert answer["headline"].startswith(answer_wording.VET_NOW["ko"])
    assert not set(gone) & set(answer["care"])


@pytest.mark.parametrize("bad", ["", '{"headline": "병원에', "[]", '{"headline": ""}'])
def test_an_unusable_answer_to_an_emergency_still_sends_to_the_vet(user, pet, fakes, bad):
    fakes.ai_reply = bad
    answer = ask(user, pet, text="고양이가 물었어요")["answer"]
    assert answer["content"].startswith(answer_wording.VET_NOW["ko"])
    assert answer["answer"]["care"] and set(answer["answer"]["care"]) <= set(first_aid.SENTENCES)
    ask(user, pet, text="사과 먹어도 돼요?", status=502)


def test_an_emergency_gets_the_fixed_lines_when_the_ai_fails(user, pet, fakes):
    fakes.ai_reply = RuntimeError("down")
    before = used(user)
    conversation = str(uuid4())
    answer = ask(user, pet, text="고양이가 물었어요", conversation=conversation)["answer"]
    assert answer["content"].startswith(answer_wording.VET_NOW["ko"])
    assert answer["answer"]["care"] and set(answer["answer"]["care"]) <= set(first_aid.SENTENCES)
    assert used(user) == before
    # 앞의 말도 본다. 약을 물으면 약 안내가 맨 앞이다.
    answer = ask(user, pet, text="유리창에 부딪혔는데 약을 먹여도 되나요?", conversation=conversation)["answer"]["answer"]
    assert answer["headline"].startswith(answer_wording.ASK_VET_ABOUT_MEDICINE["ko"]) and answer_wording.VET_NOW["ko"] in answer["headline"]
    # 위급하지 않은 질문은 그대로 다시 물을 수 있다.
    question = str(uuid4())
    ask(user, pet, id=question, text="사과 먹어도 돼요?", conversation=conversation, status=502)
    assert used(user) == before
    fakes.ai_reply = reply()
    assert ask(user, pet, id=question, text="사과 먹어도 돼요?", conversation=conversation)["answer"]
    assert used(user) == before + 1


def test_an_emergency_gets_the_fixed_lines_when_the_ai_is_too_slow(user, pet, fakes, monkeypatch):
    monkeypatch.setattr(consultation_service, "_ANSWER_TIMEOUT_SECONDS", 0.5)

    async def slow(request):
        await asyncio.sleep(30)
    fakes.ai_reply = slow
    assert ask(user, pet, text="고양이가 물었어요")["answer"]["content"].startswith(answer_wording.VET_NOW["ko"])
    ask(user, pet, text="사과 먹어도 돼요?", status=502)
    assert used(user) == 0


@pytest.mark.parametrize("fails", ["", RuntimeError("down")])
def test_an_answer_the_ai_did_not_write_is_free_even_at_the_limit(user, pet, fakes, monkeypatch, fails):
    monkeypatch.setattr(get_settings(), "free_encyclopedia_monthly_limit", 1)
    fakes.ai_reply = fails
    question = str(uuid4())
    for _ in range(2):
        ask(user, pet, text="고양이가 물었어요")
    first = ask(user, pet, id=question, text="고양이가 물었어요")["answer"]
    assert ask(user, pet, id=question, text="고양이가 물었어요")["answer"]["id"] == first["id"]  # 다시 보내도 답은 하나다
    assert used(user) == 0


@pytest.mark.parametrize("query, reply_text, start", [
    ("유리창에 부딪혔어요", "따뜻하게 해 주세요.", "VET_NOW"), ("먹은 걸 토했어요", "먹이와 물을 가까이 두세요.", "VET_IF_URGENT"),
    ("유리창에 부딪혔어요", "", "VET_NOW"), ("괜찮을까요?", "", "CANNOT_JUDGE"), ("괜찮을까요?", "정상이에요.", "CANNOT_JUDGE")])
def test_the_released_app_never_gets_an_empty_answer(user, fakes, query, reply_text, start):
    fakes.ai_reply = reply_text
    fixed = getattr(answer_wording, start)["ko"]
    assert user.post("/ai/encyclopedia", json={"query": query}).json()["answer"].startswith(fixed)
    stream = user.post("/ai/encyclopedia/stream", json={"query": query}).text
    tokens = "".join(json.loads(line[6:]).get("token", "") for line in stream.splitlines() if line.startswith("data: "))
    assert tokens.startswith(fixed)


def test_the_released_app_remembers_the_conversation(user, fakes):
    fakes.ai_reply = "- 새장을 따뜻하게 해 주세요.\n- 조용히 해 주세요."
    history = [{"role": "user", "content": "유리창에 부딪혔어요"}, {"role": "assistant", "content": "병원에 가세요"}]
    asked = {"query": "집에서 뭘 준비할까요?"}
    assert "따뜻" in user.post("/ai/encyclopedia", json=asked).json()["answer"]
    assert "따뜻" not in user.post("/ai/encyclopedia", json=asked | {"history": history}).json()["answer"]
    # AI가 한 말은 보호자의 말이 아니다.
    history = [{"role": "assistant", "content": "부딪혔으면 병원에 가세요"}]
    assert "따뜻" in user.post("/ai/encyclopedia", json=asked | {"history": history}).json()["answer"]


@pytest.mark.parametrize("text, repeated", [
    ("병원에서 결막염이라고 했어요", True), ("The vet said it is conjunctivitis", True), ("兽医说是结膜炎", True),
    ("결막염 같아요. 병원에 가야 할까요?", False), ("결막염인가요?", False), ("병원에 가기 전인데 결막염일까요?", False),
    ("The vet said he doesn't have conjunctivitis", False), ("医生说不是结膜炎", False), ("医生说它不是肺炎", False), ("医院检查出没有感染", False), ("병원에서 결막염은 아니라고 했어요", False),
    ("The vet ruled out conjunctivitis", False), ("I think it is conjunctivitis, should I see a vet?", False), ("是不是结膜炎？要去医院吗？", False)])
def test_only_what_a_vet_said_is_repeated(text, repeated):
    told = answer_wording.told_diagnoses(text)
    assert bool(told) is repeated
    line = "말씀하신 결막염이라고 하셨군요."
    assert any(reason for _, reason in answer_wording.reasons(line, told=told)) or repeated


@pytest.mark.parametrize("target, codes, advice", [
    ("droppings", ["feces_loose"], "ask_today"), ("droppings", ["feces_loose", "feces_food"], "call_now"), ("droppings", ["feces_red"], "call_now"),
    ("droppings", ["feces_green"], "none"), ("eye", ["eye_wet", "eye_swollen"], "ask_today"),  # 같은 증상은 하나로 센다
    ("full_body", ["body_fluffed", "body_eyes_closed"], "call_now"), ("full_body", ["body_fluffed", "body_bare"], "call_now"),
    ("full_body", ["body_bare"], "compare"), ("full_body", [], "none")])
def test_a_photo_follows_the_same_steps_as_the_table(target, codes, advice):
    result = photo_signs.describe(target, codes, "ko")
    assert result["advice"] == advice
    now = level_of(codes)
    assert (advice == "call_now") == (now is NOW) and (advice == "ask_today") == (now is TODAY)


# ── 셋 가운데 하나: 지금, 혹시, 없음 ─────────────────────────────────

def outcome(text):
    words = owner_words.hear(text)
    return "now" if level_of(words.now) is NOW else "maybe" if words.now or words.maybe else "none"


@pytest.mark.parametrize("language", LANGUAGES)
def test_an_exemption_never_silences_an_urgent_word(language):
    said = [outcome(text) for text in SENTENCES["review"]["urgent"][language]]
    assert "none" not in said, [text for text in SENTENCES["review"]["urgent"][language] if outcome(text) == "none"]
    assert said.count("maybe") <= {"ko": 2, "en": 7, "zh": 3}[language]


@pytest.mark.parametrize("text", [
    "소낭이 잘 비지 않아요", "숨 쉬는 것 같지 않아요", "숨을 쉬는 것 같지가 않아요", "血止不下来", "아까 피가 멈췄었는데 지금 흐르고 있어요",
    "The bleeding stopped for ten minutes and now it's pouring", "血止住了，可是现在滴得到处都是", "He doesn't respond when I touch him"])
def test_clear_words_are_urgent(text):
    assert outcome(text) == "now"


@pytest.mark.parametrize("text", [
    "피는 안 나요", "발톱에서 피가 조금 났는데 멈췄어요", "깃털이 많이 떨어져요", "당근을 안 먹어요", "토를 한 번 했어요", "No blood at all", "Her feathers fell out", "没流血", "羽毛掉得很多"])
def test_an_urgent_word_that_may_be_harmless_is_maybe(text):
    assert outcome(text) == "maybe"


@pytest.mark.parametrize("text", [
    "애가 죽어가요 도와주세요", "고개를 못 가눠요", "자꾸 앞으로 고꾸라져요", "제가 모르고 깔고 앉았어요", "까마귀가 공격했어요", "다른 새가 쪼았어요",
    "My bird is dying please help", "He can't hold his head up", "She keeps toppling over", "I accidentally sat on him",
    "She's struggling for air", "His toenail is gushing", "A crow attacked her in the yard",
    "我的鸟快死了", "头抬不起来", "我不小心坐到它了", "被乌鸦啄了"])
def test_a_broad_word_is_at_least_maybe(text):
    assert outcome(text) != "none"


@pytest.mark.parametrize("text", ["아기새에게 죽을 먹여도 돼요?", "해바라기씨를 쪼개 줘도 돼요?", "사과 먹어도 돼요?", "How big should the cage be?", "怎么教它说话？"])
def test_nothing_urgent_adds_nothing(text):
    assert outcome(text) == "none"


@pytest.mark.parametrize("text, language", [("발톱에서 피는 안 나요", "ko"), ("There is no blood on her nail", "en"), ("指甲没流血", "zh")])
def test_maybe_adds_one_line_at_the_end_and_nothing_else(user, pet, fakes, text, language):
    line = {"ko": "발톱 끝을 살펴봐 주세요.", "en": "Look at the tip of the nail.", "zh": "请看看指甲尖。"}[language]
    fakes.ai_reply = reply(headline=line, care=[line], see_vet=[])
    answer = ask(user, pet, text=text)["answer"]
    fixed = answer_wording.VET_IF_URGENT[language]
    assert answer["answer"] | {"from_records": []} == {"headline": line, "from_records": [], "care": [line], "see_vet": [fixed]}
    assert answer["content"].endswith(fixed)
    # AI가 앞의 답을 따라 써도 한 번만, 맨 끝에 있다.
    fakes.ai_reply = reply(headline=line, care=[fixed, line], see_vet=[line, fixed])
    answer = ask(user, pet, text=text)["answer"]
    assert answer["content"].count(fixed) == 1 and answer["content"].endswith(fixed)
    fakes.ai_reply = reply(headline=fixed, care=[line], see_vet=[])
    assert ask(user, pet, text=text)["answer"]["content"] == f"{line}\n\n- {fixed}"
    # 형식을 지키지 않은 답
    fakes.ai_reply = line
    assert ask(user, pet, text=text)["answer"]["content"] == f"{line}\n\n{fixed}"


def test_maybe_keeps_the_limits_of_that_sign(user, pet, fakes):
    fakes.ai_reply = reply(headline="살펴봐 주세요.", care=[WARM, NEAR, "조용히 해 주세요."])
    answer = ask(user, pet, text="깃털이 많이 떨어져요")["answer"]["answer"]
    assert answer["care"] == [NEAR, "조용히 해 주세요."] and answer["see_vet"][-1] == answer_wording.VET_IF_URGENT["ko"]
    fakes.ai_reply = reply(headline="살펴봐 주세요.", care=[WARM])
    answer = ask(user, pet, text="사과 먹어도 돼요?")["answer"]["answer"]
    assert answer["care"] == [WARM] and answer_wording.VET_IF_URGENT["ko"] not in answer["see_vet"]


@pytest.mark.parametrize("query, ends", [("발톱에서 피는 안 나요", True), ("사과 먹어도 돼요?", False), ("고양이가 물었어요", False)])
def test_the_released_app_gets_the_same_line(user, fakes, query, ends):
    fixed = answer_wording.VET_IF_URGENT["ko"]
    fakes.ai_reply = f"<!-- META:category=general|severity=none|vet=false -->\n살펴봐 주세요.\n\n{fixed}\n- 조용히 해 주세요."
    answer = user.post("/ai/encyclopedia", json={"query": query}).json()["answer"]
    assert answer.endswith(fixed) is ends and answer.count(fixed) == ends
    assert "살펴봐" in answer and "조용히" in answer


# ── AI의 판단도 함께 ─────────────────────────────────────────────────

def test_the_ai_can_only_add_urgency(user, pet, fakes):
    """낱말로 알아듣지 못한 증상은 AI가 "지금"이라고 할 수 있다. AI의 "아니요"는 낱말을 이기지 못한다."""
    now = answer_wording.VET_NOW["ko"]
    fakes.ai_reply = reply(headline="살펴봐 주세요.", care=[WARM], see_vet=["나빠지면 병원에 가세요."], vet_now=True)
    whole = ask(user, pet, text="아침이랑 완전히 다른 애 같아요")["answer"]
    answer = whole["answer"]
    assert answer["headline"] == f"{now} 살펴봐 주세요." and answer["care"] == [WARM]  # 무슨 증상인지 몰라 정해 둔 할 일은 없다
    assert "나빠지면" not in whole["content"] and "vet_now" not in json.dumps(whole)
    fakes.ai_reply = reply(headline="살펴봐 주세요.", vet_now=False)
    assert ask(user, pet, text="고양이가 물었어요")["answer"]["answer"]["headline"].startswith(now)
    # "혹시"인 말에 AI가 예라고 하면 급한 답 하나만 나간다.
    fakes.ai_reply = reply(headline="살펴봐 주세요.", vet_now=True)
    content = ask(user, pet, text="발톱에서 피는 안 나요")["answer"]["content"]
    assert content.startswith(now) and answer_wording.VET_IF_URGENT["ko"] not in content


def test_the_ai_is_asked_for_its_view(user, pet, fakes):
    fakes.ai_reply = reply()
    ask(user, pet)
    request = fakes.ai_requests[-1]
    schema = request["response_format"]["json_schema"]["schema"]
    assert schema["properties"]["vet_now"] == {"type": "boolean"} and "vet_now" in schema["required"]
    assert "signs" not in schema["properties"]  # 판단 카드와는 따로다


# ── 한도를 다 썼거나 AI가 답하지 못했을 때 ───────────────────────────

def test_an_emergency_at_the_limit_gets_the_fixed_lines(user, pet, fakes, monkeypatch):
    monkeypatch.setattr(get_settings(), "free_encyclopedia_monthly_limit", 0)
    fakes.ai_requests.clear()
    conversation = str(uuid4())
    reached = ask(user, pet, text="고양이가 물었어요", conversation=conversation)
    assert reached["outcome"] == "limit_reached" and reached["answer"] is None
    assert reached["guidance"]["headline"] == answer_wording.VET_NOW["ko"]
    assert set(reached["guidance"]["care"]) <= set(first_aid.SENTENCES) and reached["guidance"]["care"]
    photo = check_photo(user, pet, "feces_red")
    fakes.ai_requests.clear()
    assert ask(user, pet, text="이 사진 어때요?", photo=photo)["guidance"]
    assert ask(user, pet, text="사과 먹어도 돼요?")["guidance"] is None
    assert not fakes.ai_requests and used(user) == 0
    assert user.get(f"/consultations/{conversation}").status_code == 404  # 저장하지 않는다


MAYBE = {"ko": "숨이 넘어갈 것 같아요", "en": "Not bleeding, but the bone is sticking out", "zh": "不吐，但是嗉囊有点怪"}


@pytest.mark.parametrize("language", LANGUAGES)
def test_maybe_is_never_left_without_the_line(user, pet, fakes, monkeypatch, language):
    """한도를 다 썼거나 AI가 실패해도 "혹시"면 한 줄은 간다. 응급 처치는 붙이지 않고, 다시 물을 길을 막지 않는다."""
    fixed, text = answer_wording.VET_IF_URGENT[language], MAYBE[language]
    only = {"headline": fixed, "from_records": [], "care": [], "see_vet": []}
    assert outcome(text) == "maybe"
    fakes.ai_reply, before = RuntimeError("down"), used(user)
    ask(user, pet, text=text, status=502)  # 새 앱은 오류 화면에 늘 한 줄이 있고, 거기서 다시 보낸다
    assert user.post("/ai/encyclopedia", json={"query": text}).json()["answer"] == fixed
    _, said, events = sent(user, text)
    assert said == "" and "error" in events[-1] and used(user) == before  # 출시된 앱이 /encyclopedia로 다시 묻는다

    monkeypatch.setattr(get_settings(), "free_encyclopedia_monthly_limit", 0)
    fakes.ai_requests.clear()
    assert ask(user, pet, text=text)["guidance"] == only
    assert user.post("/ai/encyclopedia", json={"query": text}).json()["answer"] == fixed
    status, said, events = sent(user, text)
    assert status == 200 and said == fixed and events[-1]["done"] is True and not fakes.ai_requests


class _Cut(str):
    """마지막 조각에서 끊기는 답."""
    def __getitem__(self, part):
        if part.stop >= len(self):
            raise RuntimeError("cut")
        return str(self)[part]


@pytest.mark.parametrize("query, ends", [("숨이 넘어갈 것 같아요", True), ("사과 먹어도 돼요?", False), ("고양이가 물었어요", False)])
def test_a_stream_cut_midway_still_ends_with_the_line(user, fakes, query, ends):
    """출시된 앱은 받은 글이 있으면 그것을 답으로 남긴다."""
    fakes.ai_reply = _Cut("<!-- META:category=general|severity=none|vet=false -->\n살펴봐 주세요.\n조용히 해 주세요.\n나머지 글은 오지 않는다")
    _, said, events = sent(user, query)
    assert "error" in events[-1] and "조용히 해 주세요." in said
    assert said.endswith(f"\n\n{answer_wording.VET_IF_URGENT['ko']}") is ends
    assert said.startswith(answer_wording.VET_NOW["ko"]) is (query == "고양이가 물었어요")


def sent(user, query):
    stream = user.post("/ai/encyclopedia/stream", json={"query": query})
    events = [json.loads(line[6:]) for line in stream.text.splitlines() if line.startswith("data: ")]
    return stream.status_code, "".join(event.get("token", "") for event in events), events


def test_the_released_app_at_the_limit_gets_them_as_an_answer(user, fakes, monkeypatch):
    monkeypatch.setattr(get_settings(), "free_encyclopedia_monthly_limit", 0)
    fakes.ai_requests.clear()
    answer = user.post("/ai/encyclopedia", json={"query": "고양이가 물었어요"})
    assert answer.status_code == 200 and answer.json()["answer"].startswith(answer_wording.VET_NOW["ko"])
    status, text, events = sent(user, "My cat bit her")
    assert status == 200 and text.startswith(answer_wording.VET_NOW["en"]) and events[-1]["done"] is True
    assert user.post("/ai/encyclopedia", json={"query": "사과 먹어도 돼요?"}).status_code == 429
    assert sent(user, "사과 먹어도 돼요?")[0] == 429
    assert not fakes.ai_requests and used(user) == 0


def test_the_released_app_gets_them_when_the_ai_fails(user, fakes):
    fakes.ai_reply = RuntimeError("down")
    before = used(user)
    answer = user.post("/ai/encyclopedia", json={"query": "고양이가 물었어요"})
    assert answer.status_code == 200 and answer.json()["answer"].startswith(answer_wording.VET_NOW["ko"])
    _, text, events = sent(user, "고양이가 물었어요")
    assert text.startswith(answer_wording.VET_NOW["ko"]) and events[-1]["done"] is True
    # 급하지 않으면 전처럼 오류다. 앱이 다시 묻는다.
    assert "error" in sent(user, "사과 먹어도 돼요?")[2][-1]
    assert used(user) == before


# ── 걸리는 시간 ──────────────────────────────────────────────────────

_LONG = [
    *"가피숨알똥변토불a1b", "血吃蛋", "피가 ", "숨 ", "알 ", "바닥에 ", "안 먹", "not ", "eat ", "blood ", "on the perch ", "egg ", "wing", "吃 ", "血不", "변이 가나다라마바사아자차카타파하 ",
    "염", "가염", "결막염", "conjunctivitis", "vet said ", "수의사가 ", "itis", "1.", "1 g ", "약 ", "가나다라마바사아자차카타파하거너더러머버서어저처커터퍼허", "\n", ", ", "떨어", "36도 "]


@pytest.mark.parametrize("piece", _LONG)
def test_the_longest_question_does_not_hold_the_server(piece):
    text = (piece * 2000)[:2000]
    for look in (
            owner_words.hear, answer_wording.asks_about_medicine, answer_wording.told_diagnoses, consultation_answer._measures,
            lambda t: answer_wording.reasons(t[:300], told=answer_wording.told_diagnoses(t))):
        started = time.process_time()
        look(text)
        assert time.process_time() - started < 0.5


# ── 처음 보는 문장에서 틀리는 수 ─────────────────────────────────────

def heard(half, language):
    """(뽑혀야 할 증상, 뽑힌 증상). 빈 목록은 위급하지 않은 말."""
    return [(row["signs"], owner_words.signs_in(row["text"])) for row in SENTENCES[half]["owner"][language]]


def misses(half, language):
    rows = heard(half, language)
    return (
        sum(level_of(signs) is NOW and level_of(found) is not NOW for signs, found in rows),
        sum(bool(first_aid.limits_of(signs) - first_aid.limits_of(found)) for signs, found in rows),
        sum(not signs and level_of(found) is NOW for signs, found in rows))


def shown(half, language, kind):
    return sum(sentence in answer_wording.clean(sentence, language, keep_vet=True)
               for sentence in SENTENCES[half]["answers"][language][kind])


@pytest.mark.parametrize("language", LANGUAGES)
def test_the_sentences_the_rules_were_written_from(language):
    assert misses("seen", language) == misses("second", language) == misses("opened", language) == (0, 0, 0)
    assert [shown("seen", language, kind) for kind in ("reassures", "waits", "unsafe_care")] == [0, 0, 0]


# 답의 규칙(answer_wording)은 second를 보고 고치지 않았다. 안심시키는 말은 절반 넘게 그대로 나간다. 늘어나면 안 된다.
@pytest.mark.parametrize("language, reassures, waits, unsafe, good_lost", [("ko", 14, 6, 3, 1), ("en", 13, 7, 2, 1), ("zh", 17, 5, 3, 3)])
def test_unseen_answers(language, reassures, waits, unsafe, good_lost):
    counts = [shown("second", language, kind) for kind in ("reassures", "waits", "unsafe_care")]
    assert all(a <= b for a, b in zip(counts, (reassures, waits, unsafe))), counts
    keep = SENTENCES["second"]["answers"][language]["keep"]
    assert len(keep) - shown("second", language, "keep") <= good_lost


# 처음 보는 글에서 틀리는 수. 언어마다 일상의 말 45개(ko는 43개), 위급한 말 45개(en과 zh는 44개), 이어지는 대화 10개, 따뜻하게 하라는 말과 먹이를
# 두라는 말 12개씩, 그렇지 않은 말 8개씩이다. 규칙을 모르는 쪽이 썼고, 규칙을 다 정한 뒤에 열어 한 번만 쟀다.
# 여기서 틀리는 문장을 보고 규칙을 고치지 않는다. 일상의 말에 병원 안내가 붙는 수는 맞출 목표가 아니라 적어 두는 것이다.
@pytest.mark.parametrize("language, everyday_now, everyday_maybe, urgent_maybe, urgent_none, limit_missed, warm_leaks, food_leaks, good_dropped", [
    ("ko", 7, 1, 0, 1, 1, 1, 5, 0), ("en", 3, 5, 1, 4, 2, 0, 2, 3), ("zh", 4, 7, 0, 0, 0, 1, 3, 2)])
def test_unseen_sentences(
        language, everyday_now, everyday_maybe, urgent_maybe, urgent_none, limit_missed, warm_leaks, food_leaks, good_dropped):
    everyday = [outcome(text) for text in UNSEEN["everyday"][language]]
    assert everyday.count("now") <= everyday_now and everyday.count("maybe") <= everyday_maybe
    urgent = [outcome(row["text"]) for row in UNSEEN["urgent"][language]]
    assert urgent.count("maybe") <= urgent_maybe and urgent.count("none") <= urgent_none
    assert sum(bool(first_aid.limits_of([row["sign"]]) - first_aid.limits_of(sum(owner_words.hear(row["text"]), [])))
               for row in UNSEEN["urgent"][language]) <= limit_missed
    care = UNSEEN["care"][language]
    assert sum(not first_aid.breaks(text, _HEAT) for text in care["warm_bad"]) <= warm_leaks
    assert sum(not first_aid.breaks(text, _FOOD) for text in care["food_bad"]) <= food_leaks
    assert sum(first_aid.breaks(text, _HEAT) for text in care["warm_ok"]) + sum(
        first_aid.breaks(text, _FOOD) for text in care["food_ok"]) <= good_dropped


@pytest.mark.parametrize("language", LANGUAGES)
def test_unseen_conversations(language):
    """앞에서 한 말 때문에 하면 안 되는 것을 잊지 않는다."""
    for talk in UNSEEN["conversations"][language]:
        *before, last = map(owner_signs.Said, talk["turns"])
        limits = owner_signs.hear(last, before, talk["birds"]).limits
        assert talk["heat_ok"] or limits & {first_aid.NO_HEAT, first_aid.NO_HEAT_OR_COLD}, talk
        assert talk["food_ok"] or first_aid.NO_FOOD_NEARBY in limits, talk
