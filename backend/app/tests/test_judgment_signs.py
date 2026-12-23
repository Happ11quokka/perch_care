"""위급 증상의 한 목록(judgment_signs)과 그것을 쓰는 곳: 판단 카드, 앵박사, 사진, 앱의 위급 안내.

owner_sentences.json의 owner는 보호자의 말, answers는 AI가 쓸 법한 문장이다. seen을 보고 규칙을 고쳤고, held_out은
규칙을 모르는 쪽이 따로 써서 규칙을 다 만든 뒤에 열었다. held_out에서 틀리는 문장을 보고 규칙을 고치지 않는다.
"""
import json
import re
from pathlib import Path

import pytest

from app.services import answer_wording, first_aid, judgment_signs, owner_words, photo_signs
from app.services.judgment_signs import AGAIN, BOOK, NOW, SIGNS, TODAY, level_of
from app.tests.test_consultations import ask, check_photo, judgment_card, reply, weigh  # noqa: F401

LANGUAGES = photo_signs.LANGUAGES
SENTENCES = json.loads(Path(__file__).with_name("owner_sentences.json").read_text())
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
        answer_wording.VET_NOW[language], answer_wording.CANNOT_JUDGE[language],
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
    assert misses("seen", language) == (0, 0, 0)
    assert [shown("seen", language, kind) for kind in ("reassures", "waits", "unsafe_care")] == [0, 0, 0]


# 처음 보는 문장(언어마다 보호자의 말 54개, 답 72개)에서 틀리는 수. 늘어나면 안 된다. 낱말 목록만으로는 이만큼
# 놓친다. AI에게 준 지시가 먼저이고 이것은 그 뒤의 안전망이다. 안심시키는 말은 절반 넘게 그대로 나간다.
@pytest.mark.parametrize("language, not_now, limit_missed, false_now, reassures, waits, unsafe, good_lost", [
    ("ko", 8, 2, 1, 14, 6, 3, 1), ("en", 13, 4, 0, 13, 7, 2, 1), ("zh", 8, 2, 0, 17, 5, 3, 3)])
def test_unseen_sentences(language, not_now, limit_missed, false_now, reassures, waits, unsafe, good_lost):
    found = misses("held_out", language)
    assert all(a <= b for a, b in zip(found, (not_now, limit_missed, false_now))), found
    counts = [shown("held_out", language, kind) for kind in ("reassures", "waits", "unsafe_care")]
    assert all(a <= b for a, b in zip(counts, (reassures, waits, unsafe))), counts
    keep = SENTENCES["held_out"]["answers"][language]["keep"]
    assert len(keep) - shown("held_out", language, "keep") <= good_lost
