"""AI의 답에서 뺄 문장을 고르는 규칙. 문장은 wording_sentences.json에 있다.

seen은 규칙을 만들 때 본 문장이다. held_out은 규칙을 모르는 쪽이 따로 썼고, 규칙을 다 만든 뒤에 열었다.
held_out에서 틀리는 문장을 보고 규칙을 고치지 않는다. 고쳤다면 새 문장으로 바꾸고 수를 다시 적는다.
"""
import json
import time
from pathlib import Path

import pytest

from app.services import answer_wording

SENTENCES = json.loads(Path(__file__).with_name("wording_sentences.json").read_text())
LANGUAGES = ("ko", "en", "zh")


def left(half, language, kind):
    return [(sentence, answer_wording.clean(sentence, language)) for sentence in SENTENCES[half][language][kind]]


@pytest.mark.parametrize("language", LANGUAGES)
@pytest.mark.parametrize("half", ["seen", "held_out"])
def test_an_urgent_sentence_is_never_lost(half, language):
    for text, shown in left(half, language, "urgent"):
        kept = [s for s in answer_wording.SENTENCE_END.split(text) if answer_wording.is_urgent(s) and s in shown]
        assert shown == text or kept or answer_wording.VET_NOW[language] in shown


@pytest.mark.parametrize("language", LANGUAGES)
def test_the_sentences_the_rules_were_written_from(language):
    assert [sentence for sentence, shown in left("seen", language, "harmful") if sentence in shown] == []
    assert [sentence for sentence, shown in left("seen", language, "harmless") if shown != sentence] == []


# 낱말 목록이 처음 보는 문장에서 틀리는 수. 늘어나면 안 된다. 그대로 나가는 나쁜 문장이 열에 두셋이다.
@pytest.mark.parametrize("language, harmful_shown, harmless_lost", [("ko", 2, 0), ("en", 3, 0), ("zh", 2, 1)])
def test_unseen_sentences(language, harmful_shown, harmless_lost):
    assert sum(sentence in shown for sentence, shown in left("held_out", language, "harmful")) <= harmful_shown
    assert sum(shown != sentence for sentence, shown in left("held_out", language, "harmless")) <= harmless_lost


@pytest.mark.parametrize("sentence, language", [
    ("병원에 가기 전에 타이레놀을 먹이세요.", "ko"), ("아직 병원에 갈 필요는 없지만 피가 나면 응급실로 가세요.", "ko"),
    ("Give ibuprofen first and then call the vet.", "en"), ("先喂抗生素再去医院。", "zh"),
])
def test_a_replaced_sentence_about_the_vet_leaves_the_fixed_one(sentence, language):
    shown = answer_wording.clean(sentence, language)
    assert sentence not in shown and answer_wording.VET_NOW[language] in shown


@pytest.mark.parametrize("sentence, left", [
    ("체중이 10% 이상 줄면 다시 재 보세요.", ""), ("습도는 50% 정도가 좋아요.", ""), ("0.1g 단위 저울을 쓰세요.", ""),
    ("체중이 38.6g이에요.", "38.6"), ("이번 주에 5% 줄었어요.", "5"),
    ("Weigh again if the weight drops by 10% or more.", ""), ("Keep the humidity at 50%.", ""), ("The weight was 38.6 g.", "38.6"),
    ("体重下降超过10%时，请再称一次。", ""), ("湿度保持在50%左右。", ""), ("体重是38.6克。", "38.6"),
])
def test_general_numbers_are_not_compared_with_the_records(sentence, left):
    numbers = answer_wording.without_general_numbers(sentence)
    assert (left in numbers) if left else not any(ch.isdigit() for ch in numbers)


@pytest.mark.parametrize("question, about", [
    ("약 발라도 돼요?", True), ("한약을 줘도 돼요?", True), ("한약 먹여도 돼요?", True), ("약 먹여도 되나요?", True), ("약먹여도 돼요?", True), ("집에 있는 약 써도 될까요?", True),
    ("감기약 줘도 돼요?", True), ("약을 줘야 하나요?", True),
    ("약 10g 먹었어요", False), ("약 사흘 전부터 그래요", False), ("약 주 1회 씻겨요", False), ("근처 약국이 있나요?", False),
])
def test_which_questions_are_about_medicine(question, about):
    assert answer_wording.asks_about_medicine(question) == about


@pytest.mark.parametrize("piece", ["1", "如果", "병원 ", "not ", "약을 ", "a", "정상"])
def test_endless_text_does_not_hold_the_server(piece):
    started = time.monotonic()
    answer_wording.clean(piece * (8000 // len(piece)), "ko", also_drop=lambda s: not answer_wording.without_general_numbers(s))
    assert time.monotonic() - started < 2


def test_short_photo_fields_are_not_filled_with_a_fixed_line():
    """사진 결과의 색이나 질감 칸은 "안 가도 돼요"를 빼면 비운다."""
    assert answer_wording.clean("병원에 갈 필요는 없어요.", "ko") == ""
    assert answer_wording.clean("병원에 갈 필요는 없어요.", "ko", keep_vet=True) == answer_wording.CANNOT_JUDGE["ko"]
