"""병원에 연락하는 동안 할 일. 정해 둔 문장이고, 수의사 검토(#47) 전이다.

읽은 자료의 내용을 우리말로 새로 썼다. 언제나 병원에 전화하라는 말과 함께 나간다. 손이나 스포이트로 먹이라는
말은 넣지 않는다. 온도와 먹이는 증상에 따라 말하지 않는 때가 있다(judgment_signs의 temperature, food_nearby).
"""
import re

from app.services import judgment_signs
from app.services.judgment_signs import NO_HEAT, NO_HEAT_OR_COLD

NO_FOOD_NEARBY = "no_food_nearby"
LIMITS = (NO_HEAT, NO_HEAT_OR_COLD, NO_FOOD_NEARBY)

_LANGUAGES = ("ko", "en", "zh")
_TEXT = {
    "chest": ("가슴을 누르지 말고, 되도록 만지지 마세요.", "Do not press on the chest, and handle the bird as little as you can.",
              "不要压到胸部，尽量少碰它。"),
    "air": ("먼저 공기가 맑은 곳으로 옮겨 주세요.", "First, move the bird to fresh air.", "请先把它移到空气清新的地方。"),
    "poison": ("무엇을 먹었거나 들이마셨는지 병원에 알려 주세요.", "Tell the vet what the bird ate or breathed in.",
               "请告诉医院它吃了或吸入了什么。"),
    "ointment": ("상처에 기름진 연고를 바르지 마세요.", "Do not put a greasy ointment on the wound.", "不要在伤口上涂油性药膏。"),
    "oil": ("알이 나오게 하려고 기름을 먹이거나 바르지 마세요.", "Do not give oil or rub it on to help the egg out.",
            "不要为了让蛋出来而喂油或涂油。"),
    "clot": ("피가 멈춘 자리는 건드리지 마세요.", "Leave the spot alone where the bleeding stopped.", "已经止血的地方不要再碰。"),
    "cool": ("덥지 않은 곳으로 옮겨 열을 줄여 주세요.", "Move the bird out of the heat so it can cool down.",
             "请移到不热的地方，帮它降低热量。"),
    "leave": ("따뜻하게도 차갑게도 하지 마세요.", "Do not warm or cool the bird.", "不要给它加温，也不要冷敷。"),
    "quiet": ("어둡고 조용한 이동장에 두고, 세 면을 수건으로 가려 주세요.",
              "Keep the bird in a dark, quiet carrier with three sides covered by a towel.",
              "请把它放进安静、光线暗的外出笼，用毛巾遮住三面。"),
    "warm": ("병원에 연락하는 동안 27~30°C쯤으로 따뜻하게 해 주세요. 헐떡이거나 날개를 벌리면 더운 것이니 바로 열을 줄여 주세요.",
             "While you contact the vet, keep the bird warm, around 27 to 30°C. "
             "Panting or holding the wings out means it is too hot, so turn the heat down right away.",
             "联系医院期间，请保持27到30°C左右的温暖。如果它喘气或张开翅膀，说明太热，请马上降低温度。"),
    "no_force": ("억지로 먹이거나 물을 넣지 마세요.", "Do not force food or water.", "不要强行喂食或灌水。"),
    "near": ("먹이와 물은 가까이 두세요.", "Keep food and water within reach.", "请把食物和水放在它身边。"),
    "since": ("언제부터 먹지 않았는지 병원에 알려 주세요.", "Tell the vet since when the bird has not eaten.",
              "请告诉医院它从什么时候开始不吃东西。"),
    # 전화가 먼저고, 먹이를 묻는 것은 그 뒤다.
    "colored_food": ("전화할 때 색이 진한 먹이를 먹었는지도 알려 주세요.",
                     "When you call, also say whether the bird ate anything strongly colored.",
                     "打电话时，也请说明它是否吃过颜色很深的食物。"),
    "medicine": ("처방받지 않은 약은 주지 마세요.", "Do not give medicine that was not prescribed.", "不要喂没有处方的药。"),
}
_FOR = {
    "breathing": ("chest",), "poison": ("air", "poison"), "bleeding": ("ointment",), "injury": ("ointment",),
    "animal_bite": ("ointment",), "burn": ("ointment",), "egg_binding": ("oil",), "bleeding_stopped": ("clot",),
    "overheated": ("cool",), "fall": ("leave",), "not_eating": ("since",), "droppings_red_black": ("colored_food",),
}
# 어떤 증상인지 모르는 곳(앱의 위급 안내)에서도 할 수 있는 말. 온도와 먹이는 증상에 따라 달라 넣지 않는다.
_ALWAYS = ("quiet", "chest", "no_force", "medicine", "ointment", "oil")

SENTENCES = tuple(text for texts in _TEXT.values() for text in texts)


def limits_of(codes: list[str]) -> set[str]:
    signs = [judgment_signs.SIGNS[code] for code in codes if code in judgment_signs.SIGNS]
    return {sign.temperature for sign in signs if sign.temperature} | {
        NO_FOOD_NEARBY for sign in signs if not sign.food_nearby}


def lines(codes: list[str], language: str, limits: set[str]) -> list[str]:
    """[codes]의 증상일 때 할 일. [limits]는 [limits_of]에, AI가 고른 것을 더한 것."""
    keys = [key for code in codes for key in _FOR.get(code, ())] + ["quiet"]
    if not limits & {NO_HEAT, NO_HEAT_OR_COLD}:
        keys.append("warm")
    keys.append("no_force")
    if NO_FOOD_NEARBY not in limits:
        keys.append("near")
    return [_TEXT[key][_LANGUAGES.index(language)] for key in dict.fromkeys(keys)]


def on_the_way(language: str) -> list[str]:
    """앱의 ARB `emergency_onTheWay`가 이것과 같은 줄이어야 한다(test_judgment_signs)."""
    return [_TEXT[key][_LANGUAGES.index(language)] for key in _ALWAYS]


# ── AI가 쓴 글에서 하면 안 되는 말 찾기 ───────────────────────────────

_HEAT = re.compile(
    r"따뜻|따듯|보온|온열|핫팩|난로|난방|히터|찜질팩|전기 ?(?:장판|방석|담요)|온도를? ?(?:조금 |좀 )?(?:올|높)|담요(?:로|를)"
    r"|\bwarm(?:th|er|ing)?\b|\bheat(?:ing)?[- ](?:pad|lamp|source|mat|bottle)|\bheater\b|\bhot[- ]water bottle|\b(?:add|provide|extra|gentle) heat\b"
    r"|保暖|保温|温暖|暖和|加热|加温|升温|取暖|热水袋|暖宝宝|暖灯|加热垫", re.IGNORECASE)
_COLD = re.compile(
    r"얼음|찬물|냉찜질|차갑게|시원하게|식혀|\bice\b|\bcold (?:pack|compress|water)|\bcool(?:ing)?\b|冰|冷敷|冷水|降温", re.IGNORECASE)
_FOOD = r"(?:먹이|사료|모이|물그릇|물통|밥그릇|물|간식)"
_FOOD_NEARBY = re.compile(
    _FOOD + r"[^.!?]{0,14}(?:가까이|가까운|옆에|곁에|앞에|근처)|(?:가까이|가까운|옆에|곁에|앞에|근처)[^.!?]{0,14}" + _FOOD
    + r"|\b(?:food|water|seeds?|pellets?|millet)\b[^.!?]{0,40}\b(?:near|nearby|close|within|next to|beside|in front|reach)\b"
    r"|\b(?:near|close|within|next to|beside|in front)\b[^.!?]{0,30}\b(?:food|water)\b"
    r"|(?:食物|水|饲料|粮)[^。！？]{0,12}(?:附近|旁边|身边|近处|跟前|面前|够得到|够得着)"
    r"|(?:附近|旁边|身边|近处|跟前|面前)[^。！？]{0,10}(?:食物|水|饲料|粮)", re.IGNORECASE)
_NOT = re.compile(
    r"지(?:는|도)? ?(?:마|말|않)|면 안|안 (?:돼|됩|되)|말고|피(?:해|하)|줄이|줄여|\b(?:not|never|avoid|without|no|reduce)\b|n['’]t\b"
    r"|不要|别|不能|不可|避免|不宜|不得|不应", re.IGNORECASE)
_CLAUSE = re.compile(r"[,，;；、]\s*|(?<=[고며])\s|\b(?:and|but|then)\b")


def breaks(sentence: str, limits: set[str]) -> bool:
    """[limits]일 때 하면 안 되는 말인가. "따뜻하게 하지 마세요"는 괜찮다."""
    heat = bool(limits & {NO_HEAT, NO_HEAT_OR_COLD})
    for clause in _CLAUSE.split(sentence):
        if not _NOT.search(clause) and (
                heat and _HEAT.search(clause) or NO_HEAT_OR_COLD in limits and _COLD.search(clause)):
            return True
    return NO_FOOD_NEARBY in limits and bool(_FOOD_NEARBY.search(sentence)) and not _NOT.search(sentence)
