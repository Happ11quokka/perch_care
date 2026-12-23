"""사진 확인에서 "보이는 점"으로 말할 수 있는 것의 전부.

수의사 검토 전에는(`Feature.ASSERTIVE_MEDICAL_TEXT` 꺼짐) AI가 쓴 글을 내보내지 않는다.
AI는 아래 코드만 고르고, 사용자가 읽는 글은 모두 이 파일에서 나온다.

문구는 보이는 모습만 쓴다. 병 이름, 원인, 치료, "정상", "건강하다"는 쓰지 않는다.
어떤 점에 ASK_VET을 붙일지는 의료 판단이라 수의사 검토(#47) 대상이다.
"""
from typing import NamedTuple

LANGUAGES = ("ko", "en", "zh")

# ai_health_checks.status에 그대로 저장한다. 출시된 앱도 읽는 값이다.
NEUTRAL = "normal"    # 있는 그대로의 모습
WATCH = "caution"     # 다시 찍어 비교해 볼 점
ASK_VET = "warning"   # 병원에 물어볼 점
_ORDER = (NEUTRAL, WATCH, ASK_VET)


class Sign(NamedTuple):
    area: str
    level: str
    ko: str
    en: str
    zh: str


_BLEEDING = ("피처럼 보이는 붉은 부분이 있어요", "There is a red area that looks like blood", "有看起来像血的红色部分")
_WOUND = ("상처처럼 벌어진 곳이 있어요", "There is an open area that looks like a wound", "有像伤口一样裂开的地方")

SIGNS: dict[str, dict[str, Sign]] = {
    "eye": {
        "eye_closed": Sign("eye", WATCH, "눈을 감거나 가늘게 뜨고 있어요", "The eye is closed or half closed", "眼睛闭着或半睁着"),
        "eye_wet": Sign("eye", WATCH, "눈 주위가 젖어 있어요", "The area around the eye looks wet", "眼睛周围看起来是湿的"),
        "eye_crust": Sign("eye", WATCH, "눈 주위에 말라붙은 것이 있어요", "There is something dried around the eye", "眼睛周围有干结的东西"),
        "eye_red": Sign("eye", WATCH, "눈 주위가 붉어 보여요", "The area around the eye looks red", "眼睛周围看起来发红"),
        "eye_swollen": Sign("eye", ASK_VET, "눈 주위가 부어 보여요", "The area around the eye looks swollen", "眼睛周围看起来肿起"),
        "eye_cloudy": Sign("eye", ASK_VET, "눈이 뿌옇게 보여요", "The eye looks cloudy", "眼睛看起来浑浊"),
        "eye_bleeding": Sign("eye", ASK_VET, *_BLEEDING),
    },
    "beak": {
        "beak_flaking": Sign("beak", WATCH, "부리 표면이 벗겨지거나 거칠어 보여요", "The beak surface looks flaky or rough", "喙的表面看起来脱皮或粗糙"),
        "beak_long": Sign("beak", WATCH, "부리 끝이 길어 보여요", "The tip of the beak looks long", "喙尖看起来偏长"),
        "beak_uneven": Sign("beak", WATCH, "위아래 부리가 어긋나 보여요", "The upper and lower beak look uneven", "上下喙看起来没有对齐"),
        "beak_color_patch": Sign("beak", WATCH, "부리에 색이 다른 부분이 있어요", "Part of the beak is a different color", "喙上有颜色不同的部分"),
        "nostril_blocked": Sign("beak", WATCH, "콧구멍 주위에 붙어 있는 것이 있어요", "There is something stuck around the nostrils", "鼻孔周围粘着东西"),
        "beak_cracked": Sign("beak", ASK_VET, "부리에 갈라지거나 깨진 곳이 있어요", "There is a crack or chip in the beak", "喙上有裂开或缺损的地方"),
        "beak_bleeding": Sign("beak", ASK_VET, *_BLEEDING),
    },
    "feather": {
        "feather_bare": Sign("feather", WATCH, "깃털이 비어 있는 곳이 있어요", "There is a patch without feathers", "有没有羽毛的地方"),
        "feather_broken": Sign("feather", WATCH, "끊어지거나 해진 깃털이 있어요", "Some feathers look broken or frayed", "有折断或磨损的羽毛"),
        "feather_color": Sign("feather", WATCH, "주위와 색이 다른 깃털이 있어요", "Some feathers are a different color from the rest", "有些羽毛的颜色与周围不同"),
        "feather_soiled": Sign("feather", WATCH, "깃털이 젖거나 뭉쳐 있어요", "Some feathers look wet or clumped", "羽毛看起来湿了或结成一团"),
        "feather_new": Sign("feather", NEUTRAL, "새로 자라는 깃털이 보여요", "New feathers are growing in", "可以看到新长出的羽毛"),
        "feather_wound": Sign("feather", ASK_VET, *_WOUND),
        "feather_bleeding": Sign("feather", ASK_VET, *_BLEEDING),
    },
    "foot": {
        "foot_red": Sign("foot", WATCH, "발에 붉어 보이는 곳이 있어요", "Part of the foot looks red", "脚上有看起来发红的地方"),
        "foot_rough": Sign("foot", WATCH, "발 표면이 거칠거나 각질이 일어나 보여요", "The skin of the foot looks rough or flaky", "脚的表面看起来粗糙或起皮"),
        "nail_long": Sign("foot", WATCH, "발톱이 길어 보여요", "The nails look long", "爪子看起来偏长"),
        "foot_swollen": Sign("foot", ASK_VET, "발이 부어 보여요", "The foot looks swollen", "脚看起来肿起"),
        "toe_position": Sign("foot", ASK_VET, "발가락 모양이 양쪽이 달라 보여요", "The toes look different on each side", "两边脚趾的样子看起来不同"),
        "foot_wound": Sign("foot", ASK_VET, *_WOUND),
        "foot_bleeding": Sign("foot", ASK_VET, *_BLEEDING),
    },
    "full_body": {
        "body_fluffed": Sign("posture", WATCH, "몸을 부풀리고 있어요", "The bird is fluffed up", "身体羽毛蓬起"),
        "body_eyes_closed": Sign("eye", WATCH, "눈을 감고 있어요", "The eyes are closed", "闭着眼睛"),
        "body_bare": Sign("feather", WATCH, "깃털이 비어 있는 곳이 있어요", "There is a patch without feathers", "有没有羽毛的地方"),
        "body_soiled": Sign("feather", WATCH, "꼬리 아래 깃털이 지저분해 보여요", "The feathers under the tail look soiled", "尾巴下方的羽毛看起来很脏"),
        "body_wing_low": Sign("posture", ASK_VET, "한쪽 날개가 더 내려와 있어요", "One wing hangs lower than the other", "一侧翅膀垂得更低"),
        "body_on_floor": Sign("posture", ASK_VET, "몸을 세우지 못하고 있는 것처럼 보여요", "The bird does not seem to be holding itself upright", "看起来没有站稳"),
        "body_mouth_open": Sign("beak", ASK_VET, "부리를 벌리고 있어요", "The beak is open", "喙张开着"),
        "body_swollen": Sign("body_shape", ASK_VET, "부어 보이는 곳이 있어요", "Part of the body looks swollen", "有看起来肿起的地方"),
        "body_wound": Sign("feather", ASK_VET, *_WOUND),
        "body_bleeding": Sign("feather", ASK_VET, *_BLEEDING),
    },
    "droppings": {
        "feces_green": Sign("feces", NEUTRAL, "변이 초록색으로 보여요", "The solid part looks green", "粪便看起来是绿色"),
        "feces_brown": Sign("feces", NEUTRAL, "변이 갈색으로 보여요", "The solid part looks brown", "粪便看起来是棕色"),
        "feces_yellow": Sign("feces", WATCH, "변이 노란색으로 보여요", "The solid part looks yellow", "粪便看起来是黄色"),
        "feces_red": Sign("feces", ASK_VET, "변에 붉은 부분이 보여요", "There is a red part in the droppings", "粪便中有红色的部分"),
        "feces_black": Sign("feces", ASK_VET, "변이 검은색으로 보여요", "The solid part looks black", "粪便看起来是黑色"),
        "feces_loose": Sign("feces", WATCH, "변의 모양이 잡혀 있지 않아요", "The solid part has no clear shape", "粪便没有成形"),
        "feces_food": Sign("feces", ASK_VET, "변에 먹이 조각처럼 보이는 것이 있어요", "There are bits that look like food in the droppings", "粪便中有像食物碎块的东西"),
        "urates_white": Sign("urates", NEUTRAL, "흰 부분이 함께 보여요", "The white part is visible", "可以看到白色的部分"),
        "urates_colored": Sign("urates", ASK_VET, "흰 부분이 노란색이나 초록색을 띠어요", "The white part has a yellow or green tint", "白色部分带有黄色或绿色"),
        "urine_large": Sign("urine", WATCH, "물기가 많아 보여요", "There is a lot of liquid", "水分看起来很多"),
    },
}

TARGETS = tuple(SIGNS)

_NOTHING_SEEN = {
    "ko": "이 사진에서 눈에 띄는 점은 찾지 못했어요",
    "en": "Nothing stood out in this photo",
    "zh": "这张照片中没有发现明显的地方",
}
# 출시된 앱으로 확인했는데 고른 부위가 보이지 않은 사진. 결과에 target이 없다.
NOT_SEEN = {
    "ko": "이 사진에서는 고른 부분이 잘 보이지 않아요",
    "en": "That part is hard to see in this photo",
    "zh": "这张照片中看不清所选的部位",
}
_NEXT_STEP = {
    NEUTRAL: {
        "ko": "사진 한 장으로는 알 수 없는 것이 많아요. 평소와 다른 모습이 있으면 조류를 진료하는 병원에 물어보세요.",
        "en": "One photo cannot show everything. If something seems different from usual, ask a vet who treats birds.",
        "zh": "一张照片能看到的有限。如果有与平时不同的地方，请咨询可诊治鸟类的医院。",
    },
    WATCH: {
        "ko": "같은 곳을 다시 찍어 비교해 보세요. 달라지거나 걱정되면 조류를 진료하는 병원에 물어보세요.",
        "en": "Take another photo of the same spot and compare. If it changes or worries you, ask a vet who treats birds.",
        "zh": "请再拍一次同一位置进行比较。如果有变化或感到担心，请咨询可诊治鸟类的医院。",
    },
    ASK_VET: {
        "ko": "조류를 진료하는 병원에 이 사진을 보여 주고 물어보세요.",
        "en": "Show this photo to a vet who treats birds and ask about it.",
        "zh": "请把这张照片给可诊治鸟类的医院看并咨询。",
    },
}


def describe(target: str, codes: list[str], language: str) -> dict:
    """AI가 고른 코드를 저장할 결과로 바꾼다. 목록에 없는 코드는 버린다."""
    known = SIGNS[target]
    signs = [(code, known[code]) for code in dict.fromkeys(codes) if code in known]
    level = max((sign.level for _, sign in signs), key=_ORDER.index, default=NEUTRAL)
    findings = [
        {"code": code, "area": sign.area, "observation": getattr(sign, language), "severity": sign.level}
        for code, sign in signs
    ]
    if not findings:
        area = {"full_body": "body_shape", "droppings": "feces"}.get(target, target)
        findings = [{"code": None, "area": area, "observation": _NOTHING_SEEN[language], "severity": NEUTRAL}]
    return {
        "findings": findings,
        "overall_status": level,
        "recommendations": [_NEXT_STEP[level][language]],
    }


def codes_of(result: dict) -> tuple[str, list[str]] | None:
    """저장된 결과에서 AI가 고른 (부위, 코드). 여기 있는 문장으로 말할 수 없으면 None.

    저장된 글은 읽지 않는다. AI가 썼거나 다른 언어일 수 있다.
    """
    target = result.get("target")
    if target not in TARGETS:
        return None
    if result.get("wording") == "observed":
        codes = [finding.get("code") for finding in result.get("findings") or [] if isinstance(finding, dict)]
        codes = [code for code in codes if code]
    else:
        # 단정적인 의료 문구가 켜져 있을 때의 결과. 코드가 없으면 예전 AI의 결과다.
        codes = result.get("signs")
        if not isinstance(codes, list):
            return None
    if any(not isinstance(code, str) or code not in SIGNS[target] for code in codes):
        return None  # 목록에서 빠진 점을 "눈에 띄는 점 없음"이라고 말하지 않는다
    return target, codes


def observations(target: str, codes: list[str], language: str) -> list[str]:
    return [finding["observation"] for finding in describe(target, codes, language)["findings"]]
