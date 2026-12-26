"""증상의 목록은 이 표 하나다: 무엇이 있고, 얼마나 급하고, 집에서 무엇을 하면 안 되는지.

여기서 나오는 것:
- 판단 카드(`Feature.JUDGMENT_CARD`)의 단계와 이름. AI는 코드만 고르고 단계와 글은 [card]가 정한다.
- AI에게 "바로 병원에 연락하라고 말하라"고 알려 주는 목록([contact_rules], [now_list]). 스위치와 상관없이 쓴다.
- 앱의 위급 안내에 있는 예시([emergency_examples]). 앱은 서버 없이도 보여야 해서 ARB에 같은 글을 두고 테스트로 맞춘다.
- 보호자의 말에서 바로 알아듣는 증상(owner_words)과 응급 안내(first_aid).

단계는 문헌을 읽고 정한 초안이고 수의사 검토(#47) 전이다. 그래서 카드는 꺼져 있다. 읽은 자료는 대부분 증상을
나누지 않고 "바로 병원"이라고 한다. "지금"과 "오늘"을 나눈 것은 제품의 결정이다.

"괜찮다"는 단계도 "지켜보기"도 없다. 맞는 증상이 없으면 카드도 없다. 읽을 때마다 새로 계산하므로 표를 고치면
지난 대화의 카드도 바뀐다.
"""
from typing import NamedTuple

from app.schemas.consultation import Judgment
from app.services import photo_signs


class Level(NamedTuple):
    key: str  # 앱이 색을 고르는 이름. 앱은 모르는 이름을 가장 급한 것으로 본다
    ko: str
    en: str
    zh: str


# 가벼운 것부터. 카드의 막대는 이 순서의 칸 수다. TODO(#47): 이름과 단계 수
BOOK = Level("book", "진료 예약", "Book a vet visit", "预约就诊")
TODAY = Level("today", "오늘 안에 병원", "See a vet today", "今天去医院")
NOW = Level("now", "지금 병원", "See a vet now", "现在就去医院")
_LEVELS = (BOOK, TODAY, NOW)

# 온도에 대해 하면 안 되는 말
NO_HEAT = "no_heat"                  # 따뜻하게 하라고 하지 않는다
NO_HEAT_OR_COLD = "no_heat_or_cold"  # 차갑게 하라고도 하지 않는다


class Sign(NamedTuple):
    level: Level
    description: str  # AI에 보내는 설명
    # 위급 안내의 예시 (ko, en, zh). 지금 단계에는 모두 있다.
    example: tuple[str, str, str] | None = None
    # 되풀이되거나 다른 증상이 하나라도 겹치면 지금으로 올린다. 읽은 자료(WPT)는 이것도 "즉시"라고 한다.
    # "오늘"로 두고 겹칠 때 올리는 것은 원문이 아니라 제품의 결정이다.
    rises: bool = False
    temperature: str | None = None
    food_nearby: bool = True  # 먹이와 물을 가까이 두라고 해도 되는지


# TODO(#47): 어떤 증상이 있고 어느 단계인지.
SIGNS: dict[str, Sign] = {
    "breathing": Sign(
        NOW, "trouble breathing (open beak, tail pumping with each breath, noisy or hard breathing)",
        ("숨쉬기 힘들어해요", "Trouble breathing", "呼吸困难")),
    "bleeding": Sign(
        NOW, "bleeding that has not stopped, or it is not clear that it has",
        ("피가 멈추지 않아요", "Bleeding that does not stop", "流血不止")),
    "seizure": Sign(
        NOW, "a seizure, collapse, or not responding",
        ("발작하거나 쓰러졌거나 반응이 없어요", "A seizure, collapse or no response", "抽搐、倒下或没有反应"), temperature=NO_HEAT),
    "balance": Sign(
        NOW, "losing its balance, or a tilted head",
        ("균형을 잃거나 고개가 기울었어요", "Losing balance or a tilted head", "站不稳或歪头")),
    "on_floor": Sign(
        NOW, "sitting on the cage floor, or unable to perch",
        ("바닥에 주저앉아 있거나 횃대에 앉지 못해요", "Sitting on the cage floor or unable to perch", "趴在笼底或站不上栖木")),
    "not_eating": Sign(
        NOW, "not eating at all",
        ("전혀 먹지 않아요", "Not eating at all", "完全不吃东西")),
    "cannot_swallow": Sign(
        NOW, "trouble swallowing",
        ("삼키지 못해요", "Unable to swallow", "无法吞咽"), food_nearby=False),
    "poison": Sign(
        NOW, "contact with fumes, smoke or poison, or eating something harmful (such as an overheated nonstick coating, "
             "paint, cigarette or barbecue smoke, hair spray, insecticide, disinfectant, a heavy metal, some house plants, "
             "tobacco, chocolate, alcohol, avocado, salt, or medicine for people)",
        ("연기나 독성 물질을 들이마셨거나 해로운 것을 먹었어요", "Breathed smoke, fumes or toxic substances, or ate something harmful",
         "吸入烟雾或有毒物质，或吃了有害的东西")),
    "animal_bite": Sign(
        NOW, "a bite or scratch from a cat, a dog or another animal, even when no wound can be seen",
        ("고양이나 개에게 물리거나 할퀴였어요. 상처가 안 보여도요", "Bitten or scratched by a cat or dog, even with no visible wound",
         "被猫或狗咬伤、抓伤，即使看不到伤口")),
    "fall": Sign(
        NOW, "a fall, flying into something, or a blow to the head",
        ("떨어지거나 부딪혔어요", "Fell or hit something", "摔落或撞到东西"), temperature=NO_HEAT_OR_COLD),
    "burn": Sign(NOW, "a burn or a scald", ("데었어요", "A burn or scald", "烧伤或烫伤"), temperature=NO_HEAT),
    "injury": Sign(
        NOW, "a deep or open wound, a broken bone or another serious injury",
        ("깊은 상처가 있거나 뼈가 부러진 것 같아요", "A deep wound or what looks like a broken bone", "伤口很深或疑似骨折")),
    "eye_injury": Sign(NOW, "an injured eye", ("눈을 다쳤어요", "An injured eye", "眼睛受伤")),
    "cannot_use_limb": Sign(
        NOW, "cannot use a leg or a wing",
        ("다리나 날개를 쓰지 못해요", "Unable to use a leg or wing", "腿或翅膀动不了")),
    "egg_binding": Sign(
        NOW, "may be unable to lay an egg (straining, a swollen belly, a female sitting on the floor)",
        ("알을 낳지 못하고 힘을 주고 있어요", "Straining and unable to lay an egg", "用力却下不出蛋")),
    "prolapse": Sign(
        NOW, "something sticking out of the vent",
        ("총배설강(배설하는 곳)에서 무언가 빠져나와 있어요", "Something sticking out of the vent", "泄殖腔（排泄口）有东西脱出")),
    "droppings_red_black": Sign(
        NOW, "red or black droppings",
        ("변이 붉거나 검어요", "Red or black droppings", "粪便发红或发黑")),
    "droppings_fewer": Sign(
        NOW, "no droppings, or far fewer than usual",
        ("변이 없거나 크게 줄었어요", "No droppings, or far fewer than usual", "没有排便或明显减少")),
    "overheated": Sign(
        NOW, "too hot (panting with the wings held away from the body)",
        ("더워서 헐떡이며 날개를 벌리고 있어요", "Too hot: panting with wings held out", "过热：喘气并张开翅膀"), temperature=NO_HEAT),
    "crop_not_emptying": Sign(
        NOW, "a hand-fed chick whose crop does not empty",
        ("손으로 먹이는 새끼의 소낭이 비지 않아요", "A hand-fed chick whose crop does not empty", "人工喂养的雏鸟嗉囊不排空")),

    "vomiting": Sign(TODAY, "vomiting", rises=True, food_nearby=False),
    "sneezing": Sign(TODAY, "sneezing, or a runny or blocked nose", rises=True),
    "eye_trouble": Sign(TODAY, "an eye that is swollen, wet, crusted, red, cloudy or kept closed", rises=True),
    "low_energy": Sign(TODAY, "sleepier or less active than usual, or keeping its eyes closed", rises=True),
    "fluffed": Sign(TODAY, "staying fluffed up", rises=True),
    "eating_less": Sign(TODAY, "eating less than usual"),
    "bleeding_stopped": Sign(TODAY, "a small bleed from a nail or a feather that has already stopped"),
    "droppings_color": Sign(TODAY, "droppings of another unusual color, such as yellow"),
    "droppings_loose": Sign(TODAY, "loose, shapeless or watery droppings, or soiled feathers under the tail"),
    "droppings_food": Sign(TODAY, "whole seeds or bits of food in the droppings"),
    "drinking_more": Sign(TODAY, "suddenly drinking much more"),
    "wing_low": Sign(TODAY, "one wing hanging lower than the other"),
    "foot_trouble": Sign(TODAY, "a swollen foot, a red sole, or holding a foot up and not standing on it"),
    "swelling": Sign(TODAY, "a swollen part of the body or a lump"),
    "beak_trouble": Sign(TODAY, "an overgrown, crooked or cracked beak"),

    "plucking": Sign(BOOK, "plucking feathers or bare patches (not an even molt)"),
    "looks_changed": Sign(BOOK, "flaking of the beak, rough skin on the feet, long nails or broken feathers"),
}
# 증상이 아니라, 위의 rises인 증상이 되풀이되는지.
AGAIN = "keeps_happening"
# 증상이 아니라, 헐떡이거나 더운 곳에 있다는 말. 단계는 바꾸지 않고, 따뜻하게 하거나 덮으라는 말만 막는다(first_aid).
HOT = "hot"
CODES = {code: sign.description for code, sign in SIGNS.items()} | {
    AGAIN: "vomiting, sneezing, a runny nose, an eye problem, low energy or fluffing up that keeps coming back or does not stop",
}

# 사진에서 고른 점(photo_signs)이 위의 어느 증상인지. 같은 증상을 보호자도 말했으면 하나로 센다.
# 있는 그대로의 모습(NEUTRAL)은 여기 없고 카드를 만들지 않는다. TODO(#47)
_PHOTO_SIGNS = {
    **dict.fromkeys(("eye_closed", "eye_one_closed", "eye_wet", "eye_crust", "eye_red", "eye_swollen", "eye_cloudy"), "eye_trouble"),
    **dict.fromkeys(("beak_long", "beak_uneven", "beak_cracked"), "beak_trouble"),
    "nostril_blocked": "sneezing",
    "feather_soiled_head": "vomiting",
    **dict.fromkeys(("feather_bare", "body_bare"), "plucking"),
    **dict.fromkeys(("foot_red_sole", "foot_swollen", "toe_position", "foot_lifted"), "foot_trouble"),
    "body_fluffed": "fluffed",
    "body_eyes_closed": "low_energy",
    **dict.fromkeys(("body_soiled", "feces_loose", "urine_large"), "droppings_loose"),
    "body_wing_low": "wing_low",
    "body_swollen": "swelling",
    **dict.fromkeys(("body_on_floor", "body_slumped"), "on_floor"),
    "body_mouth_open": "breathing",
    **dict.fromkeys(("feces_yellow", "urates_colored"), "droppings_color"),
    **dict.fromkeys(("feces_red", "feces_black"), "droppings_red_black"),
    "feces_food": "droppings_food",
    **dict.fromkeys(("eye_bleeding", "beak_bleeding", "feather_bleeding", "foot_bleeding", "body_bleeding"), "bleeding"),
    **dict.fromkeys(("feather_wound", "foot_wound", "body_wound"), "injury"),
    **dict.fromkeys(
        ("beak_flaking", "beak_color_patch", "feather_broken", "feather_color", "feather_soiled", "foot_red", "foot_rough",
         "nail_long"), "looks_changed"),
}
_NOT_A_SIGN = {code for signs in photo_signs.SIGNS.values() for code, sign in signs.items() if sign.level == photo_signs.NEUTRAL}


def signs_of(codes: list[str]) -> list[str]:
    """[codes]의 사진에서 고른 점을 이 표의 증상으로 바꾼 것. 있는 그대로의 모습은 뺀다."""
    return list(dict.fromkeys(_PHOTO_SIGNS.get(code, code) for code in codes if code not in _NOT_A_SIGN))


def level_of(codes: list[str]) -> Level | None:
    """[codes]는 이 표의 증상과 사진에서 고른 점. 겹치면 올리기만 하고 내리지 않는다. 증상이 없으면 None."""
    found = set(signs_of(codes)) - {AGAIN, HOT}
    if not found:
        return None
    if found - SIGNS.keys():
        return NOW  # 표에서 빠졌거나 더 새 서버가 저장한 코드. 얼마나 급한지 모르므로 급한 쪽으로 본다
    signs = [SIGNS[code] for code in found]
    if (sum(sign.level is TODAY for sign in signs) > 1
            or any(sign.rises for sign in signs) and (len(signs) > 1 or AGAIN in codes)):
        return NOW
    return max((sign.level for sign in signs), key=_LEVELS.index)


def card(signs: list[str], language: str) -> Judgment | None:
    """[signs]는 AI가 고른 증상과 사진에서 고른 점."""
    if (level := level_of(signs)) is None:
        return None
    return Judgment(level=level.key, step=_LEVELS.index(level) + 1, steps=len(_LEVELS), title=getattr(level, language))


# ── AI의 지시에 넣는 목록 ─────────────────────────────────────────────

def _described(level: Level) -> str:
    return "\n".join(f"- {sign.description}" for sign in SIGNS.values() if sign.level is level)


def _described_where(only) -> str:
    return "; ".join(sign.description for sign in SIGNS.values() if only(sign))


def now_list() -> str:
    """지금 병원에 연락할 증상, 한 줄에 하나씩."""
    return _described(NOW)


def contact_rules() -> str:
    """언제 병원에 연락하라고 말할지. 앵박사와 출시된 앱의 지시가 함께 쓴다."""
    return (
        "CONTACT A VET RIGHT NOW:\n" + now_list() + "\n"
        "CONTACT A VET TODAY:\n" + _described(TODAY) + "\n"
        "Two or more signs of the TODAY list together mean RIGHT NOW. So does any one of these when it keeps happening or "
        "comes with any other sign: " + _described_where(lambda sign: sign.rises) + ".\n"
        "BOOK A VISIT:\n" + _described(BOOK) + "\n"
        "Never tell the owner to wait, to watch the bird for hours or days first, or to call only if it is still the same "
        "tomorrow. If the owner is worried about something that is not listed, say to call a vet.")


def home_care_rules() -> str:
    """병원에 연락하는 동안 집에서 할 일에 대해 하면 안 되는 말."""
    return (
        "HOME CARE WHILE CONTACTING A VET:\n"
        "- For a bird that may be unwell, warmth is only a stopgap while contacting a vet. Never suggest keeping it warm and "
        "watching it, or for days, and do not explain how to set up a heating device.\n"
        "- Never suggest warmth for: " + _described_where(lambda sign: sign.temperature) + ".\n"
        "- For a bird that is panting, breathing with its beak open, or in a hot place, suggest neither warmth nor covering "
        "the cage.\n"
        "- After a fall, a crash or a blow to the head, suggest neither warmth nor cooling.\n"
        "- Never suggest keeping food or water close to the bird for: "
        + _described_where(lambda sign: not sign.food_nearby) + ".\n"
        "- Never tell the owner to feed or give water by hand, dropper or syringe, to give or rub on oil for a stuck egg, "
        "or to put a greasy ointment on a wound.")


# ── 앱의 위급 안내 ────────────────────────────────────────────────────

def emergency_examples(language: str) -> list[str]:
    """앱의 ARB `emergency_signs`가 이것과 같은 줄이어야 한다(test_judgment_signs)."""
    at = photo_signs.LANGUAGES.index(language)
    return [sign.example[at] for sign in SIGNS.values() if sign.level is NOW]
