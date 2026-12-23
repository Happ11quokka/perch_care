"""병원에 연락하는 동안 할 일. 정해 둔 문장이고, 수의사 검토(#47) 전이다.

읽은 자료의 내용을 우리말로 새로 썼다. 언제나 병원에 전화하라는 말과 함께 나간다. 손이나 스포이트로 먹이라는
말은 넣지 않는다. 온도와 먹이는 증상에 따라 말하지 않는 때가 있다(judgment_signs의 temperature, food_nearby).
"""
import re
from typing import NamedTuple

from app.services import judgment_signs
from app.services.judgment_signs import HOT, NO_HEAT, NO_HEAT_OR_COLD

NO_FOOD_NEARBY = "no_food_nearby"
NO_COVER = "no_cover"  # 더운 새의 이동장이나 새장을 덮지 않는다
LIMITS = (NO_HEAT, NO_HEAT_OR_COLD, NO_FOOD_NEARBY, NO_COVER)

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
    "airy": ("바람이 통하는 조용한 곳에 두고, 이동장을 덮지 마세요.",
             "Keep the bird in a quiet, airy place, and do not cover the carrier.", "请把它放在安静通风的地方，不要盖住外出笼。"),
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


# 숨을 헐떡이거나 부리를 벌린 새는 더운 새일 수 있다. 어느 쪽인지 모르면 덥히지 않는다.
_MAY_BE_HOT = {HOT, "overheated", "body_mouth_open"}


def limits_of(codes: list[str]) -> set[str]:
    """[codes]는 judgment_signs의 코드와 사진에서 고른 점."""
    signs = [judgment_signs.SIGNS[code] for code in judgment_signs.signs_of(codes) if code in judgment_signs.SIGNS]
    return {sign.temperature for sign in signs if sign.temperature} | {
        NO_FOOD_NEARBY for sign in signs if not sign.food_nearby} | (
        {NO_HEAT, NO_COVER} if _MAY_BE_HOT & set(codes) else set())


def lines(codes: list[str], language: str, limits: set[str]) -> list[str]:
    """[codes]의 증상일 때 할 일. [limits]는 [limits_of]에, AI가 고른 것과 앞에서 한 말의 것을 더한 것."""
    keys = [key for code in judgment_signs.signs_of(codes) for key in _FOR.get(code, ())]
    if "cool" in keys and "leave" in keys:
        keys.remove("leave")  # 더위를 먹은 새는 더운 곳에서 옮겨야 한다. "차갑게도 하지 마세요"와 맞지 않는다
    keys.append("airy" if NO_COVER in limits else "quiet")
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
#
# 하지 말라거나 줄이라는 말이 바로 그 일에 붙어 있을 때만 괜찮다. "만지지 말고 따뜻하게", "너무 덥지 않게 따뜻하게"는
# 따뜻하게 하라는 말이다. 그래서 괜찮은 자리를 먼저 지우고, 남은 글에서 하면 안 되는 말을 찾는다.

def _any(*patterns: str) -> re.Pattern:
    return re.compile("|".join(patterns), re.IGNORECASE)


# 같은 동사에 이어지는 데까지. "따뜻하게 해 주고 건드리지 마세요"의 "마세요"는 따뜻하게 하지 말라는 말이 아니다.
_SAME_KO = r"(?:(?!고 |며 |면서 |은 뒤|(?<!에)서 |다가 )[^.!?,\n]){0,14}?"
_NEVER_KO = (r"(?:지(?:는|도|를)? ?(?:마(?!세요\?)|말|않(?!게|도록|으면|아야))|면 ?(?:안|위험|해로|좋지)|피(?:하|해)|삼가|금물|필요[가는은]? ?없|(?:건|것은|게) (?:위험|해로|좋지))")
_LESS_KO = r"(?:낮추(?!지)|낮춰|내리(?!지)|내려(?!가)|줄이(?!지)|줄여|(?<![가-힣])꺼(?!지|내)|(?<![가-힣])끄(?!지)|끈 |치우(?!지)|치워|빼(?!지)|벗겨|벗기|걷어|멀리|떨어진 곳|떨어뜨|중단|멈추|멈춰)"
_NEVER_EN = (r"(?:\b(?:not|never|avoid|avoiding|without|no|stop|instead of|rather than|against)|n['’]t|\bno need (?:for|to)|\b(?:turn|switch)(?:ing)? (?:off|down)|\bremove|\bremoving|\bunplug|\breduc\w{1,3}|\blower(?:ing)?"
             r"|\btake (?:off|away)|\baway from|\bout of|\bget rid of)")
# 부정과 그 일 사이에 와도 되는 말. 다른 동사("touch him, just keep him warm")가 끼면 붙은 것이 아니다.
_BETWEEN_EN = (r"(?:[ -](?:to|be|being|use|using|need|put|putting|place|placing|give|giving|apply|applying|add|adding|try|trying|turn|keep|keeping|make|making|let|get|sit|set|raise|raising|increase|increasing"
               r"|provide|providing|offer|offering|cover|covering|wrap|wrapping|expose|exposing|warm|warming|cool|cooling|heat|heating|hot|cold|extra|more|any|too|very|direct|electric|external|additional|added|artificial"
               r"|a|an|the|him|her|it|them|his|its|your|this|that|bird|cage|carrier|room|in|into|on|onto|under|near|with|by|of|for|or|and|over|up|sources?|kind|sort)){0,8}[ -]")
_NEVER_ZH = r"(?:不要|不用|不能|不可以?|不宜|不应该?|不得|不需要|无需|不建议|别|勿|避免|禁止|切忌|停止|关掉|关闭|关上?|远离|移开|离开|拿走|拿开|撤掉|撤走|降低|调低|减少)"
_BETWEEN_ZH = r"(?:给|把|将|对|它|他|她|鸟儿?|宝宝|小|笼子|外出笼|用|使用|放|盖|裹|包|上|在|到|的|任何|再|自行|过度|过|太|额外|让|照|开|靠近|进行|着|里|或|和|、|电|强行|强迫|继续|随便|直接|厚|旁边|去){0,8}"


class _Rule(NamedTuple):
    bad: re.Pattern
    fine: re.Pattern  # 이 자리는 하지 말라는 말이다


def _rule(ko: str, en: str, zh: str, always: str = "") -> _Rule:
    """[always]는 부정이 들어 있어도 하면 안 되는 말("춥지 않게")."""
    return _Rule(
        _any(*filter(None, (ko, en, zh, always))),
        _any(f"(?:{ko}){_SAME_KO}(?:{_NEVER_KO}|{_LESS_KO})", f"{_NEVER_EN}{_BETWEEN_EN}(?:{en})",
             rf"(?:{en})\w{{0,4}}(?: \w{{1,10}}){{0,3}} (?:(?:is|are|should|must|can|could|may)(?: ?not|n['’]t)(?! (?:hurt|harm|only))|should be avoided|is dangerous|are dangerous|can be dangerous|can make|makes? (?:it|things) worse)",
             f"{_NEVER_ZH}{_BETWEEN_ZH}(?:{zh})", f"(?:{zh})[^，。；！？]{{0,5}}(?:关掉|关闭|移开|拿走|拿开|撤|调低|降低|不安全|不可取|不合适|不建议|有危险|很危险)"))


_HEAT = _rule(
    r"따뜻|따듯|따스|포근|훈훈|뜨끈|보온|온열|핫팩|난로|난방|히터|찜질|전자레인지|전기 ?(?:장판|방석|요)|전구|담요|이불|덥혀|데워|데운|데우|온기|보일러|인큐베이터"
    r"|(?:온도|체온)[^.!?,\n]{0,14}?(?:유지|맞[추춰]|올리|올려|높[이여게]|지켜|지키|보호|일정|\d)|(?:2[5-9]|3[0-5]) ?(?:~ ?\d\d ?)?(?:도(?![가-힣]*(?:넘|이상))|℃|°)",
    r"\bwarm(?:th|er|ing|ed|ly)?\b|\bheat(?:ed|er|ers|ing)?\b(?! ?(?:stroke|stress|exhaustion))|\bhot[- ](?:water|pack|compress|towel)|\bblankets?\b|\bcosy\b|\bcozy\b|\bsnug\b|\bsnuggl\w{1,3}|\b(?:brooder|incubator|hand ?warmers?|microwav\w{1,4})\b|\bbody (?:heat|temperature)"
    r"|\b(?:keep|keeping|maintain\w{0,3}|rais\w{1,3}|increas\w{1,3}|hold|set|steady|stable|constant|bump)\b[^.!?,\n]{0,30}\btemperature|\btemperature\b[^.!?,\n]{0,24}\b(?:up|around|about|between|at|steady|stable|above|\d)"
    r"|(?<!below )(?<!under )(?<!than )\b(?:7[89]|8\d|9\d|2[5-9]|3[0-5]) ?(?:°|℃|℉|degrees|[cf]\b)",
    r"[取保]?暖|微波炉|保温|加热|加温|升温|热水袋|热源|热敷|毯|被子|恒温|保育箱|(?:温度|体温)[^，。！？]{0,6}(?:保持|维持|提高|升|稳定|恒定|在|\d)|(?:保持|维持|提高|升高|调高|稳定)[^，。！？]{0,6}(?:温度|体温)|(?:2[5-9]|3[0-5]) ?(?:度|℃|°)",
    r"(?:춥지|추워하지|차갑지|식지|추워지지|차가워지지|체온이? ?(?:떨어지|내려가|식)지|온도가? ?(?:떨어지|내려가)지) ?않|추위[^.!?\n]{0,8}(?:막|피|보호)|찬 ?(?:바람|공기)[^.!?\n]{0,10}(?:막|피|않)"
    r"|(?:n['’]t|\b(?:not|never|avoid|prevent\w{0,3}|from|stop))\b[^.!?,\n]{0,20}\b(?:cold|chill\w{0,3}|los\w{1,3} heat|cool down|cool off)\b|\b(?:out of|protect\w{0,3} from) the cold\b"
    r"|(?:不要|别|不能|避免|防止|以免|免得|不让)[^，。！？\n]{0,8}(?:着凉|受凉|受寒|受冻|冻着|冷到|冷着|失温|变冷|太冷)|防寒|御寒")
_COLD = _rule(
    r"얼음|찬물|찬 ?(?:수건|물|바람)|냉찜질|차갑|차게|시원|식혀|식히|에어컨|선풍기|아이스",
    r"\bice\b|\bcold (?:pack|compress|water|towel|bath)|\bcool(?:ing|er)?\b(?! ?place)|\bfan\b|\bair ?con\w{0,8}|\ba/?c\b",
    r"冰|冷敷|冷水|凉水|降温|风扇|空调|凉快")
_COVER_KO = r"(?:수건|타월|천(?=[으을로])|담요|이불|덮개|커버|보자기)"
_COVER = _rule(
    rf"{_COVER_KO}[^.!?,\n]{{0,16}}?(?:가리|가려|덮|씌|둘러|둘르|감싸|감싼)|(?:새장|이동장|케이지)[^.!?,\n]{{0,16}}?(?:가리|가려|덮|씌|감싸)|(?:세|3) ?면을|담요|이불",
    r"\bcover(?:s|ed|ing)?\b|\bdrap(?:e|ed|ing)\b|\bblankets?\b|\b(?:towel|cloth|sheet)\b[^.!?,\n]{0,20}\b(?:over|around|across)\b|\bwrap(?:ped|ping)?\b|\bthree sides\b",
    r"(?:毛巾|布|毯子?|被子)[^，。！？]{0,8}(?:盖|遮|罩|围|包|裹)|(?:盖|遮|罩|蒙)(?:住|上|好|着|起来)|(?:盖|遮|罩|蒙)[^，。！？]{0,8}(?:笼|三面|三侧|毛巾|布)|毯")

_FOOD_KO = (r"(?:(?<![가-힣])먹이(?!지|거나|면|려|는 ?(?:것|건|게|방법|양|일)|세|시|고|기|실|던|다)|사료|모이(?!주머니| 주머니)|펠렛|알곡|곡물|좁쌀|(?<![가-힣])조 ?이삭|간식|씨앗|과일|채소|야채|이유식|(?<![가-힣])밥(?:그릇|통)?|먹던 ?(?:것|걸|거)"
            r"|(?<![가-힣])물(?:그릇|통|병)?(?=[을은이과도만 ,])|음식|수분)")
_FOOD_EN = r"(?:food|water|seeds?|pellets?|millet|treats?|snacks?|fruits?|veg\w{0,8}|greens|meals?|bowls?|dish(?:es)?|drinks?|formula|electrolytes?|mash)"
_FOOD_ZH = r"(?:食物|(?<!热)(?<!冷)(?<!冰)(?<!开)水(?!袋|泡|肿)|饲料|粮|谷子|小米|零食|蔬菜|吃的|喝的|食盆|食盒|食碗|水盆|水碗|水壶|滋养丸)"
_GIVE_EN = (r"(?:offer|giv|put|plac|leav|keep|set|provid|add|bring|mov|let|have|make sure|ensur|encourag|tempt|try|serv|refill|fill|hang|sprinkl|hold|position|arrang|check that|stock|top up)(?:e|es|s|ing|ting|ping|ed)?")
_NEAR_EN = r"(?:near|nearby|close|within|next to|beside|in front|reach|available|accessible|at hand|handy|by (?:his|her|its|the) (?:side|perch))"
_NEAR_ZH = r"(?:附近|旁边|身边|近处|跟前|面前|边上|手边|嘴边|够得到|够得着|随时)"
_FOOD = _Rule(
    _any(
        rf"{_FOOD_KO}[^.!?\n]{{0,16}}?(?:가까이|가까운|옆에|곁에|앞에|근처|닿는|놓|(?<![가-힣])놔|(?<![가-힣])두(?=세|시|고|면|어)|(?<![가-힣])둬|넣어|챙겨|챙기|제공|급여|채워|채우|준비|권해|먹을 수|마실 수|먹게|마시게|먹도록|마시도록|먹여|먹이)",
        rf"(?:가까이|가까운|옆에|곁에|앞에|근처)[^.!?\n]{{0,14}}?{_FOOD_KO}",
        rf"{_FOOD_KO}[을를은는도이가]? ?(?:(?:조금씩|조금|충분히|자주|꼭|항상|계속|좀|잘|많이|매일|새로|소량씩|나눠|나누어) ){{0,2}}(?:주(?=세|시|어|고|면|는)|줘|드리)",
        # 언제, 몇 번 주라는 말
        rf"{_FOOD_KO}[^.!?\n]{{0,16}}?(?:에|번|씩|로|만|마다) 주(?=세|시|면|어|고)|{_FOOD_KO}[^.!?\n]{{0,12}}?하루 ?(?:에 ?)?\S{{1,3}} ?번|하루 ?(?:에 ?)?\S{{1,3}} ?번[^.!?\n]{{0,8}}?(?:{_FOOD_KO}|먹)",
        rf"\b(?:{_FOOD_EN}|feed\w{{0,3}}|fed)\b[^.!?\n]{{0,24}}?\b(?:(?:once|twice|times) (?:a|per|every|each)|daily|every (?:day|morning|evening))\b",
        rf"(?:每天|一天|一日|早上|早晨|晚上|每次)[^，。！？\n]{{0,6}}喂|喂[^，。！？\n]{{0,6}}(?:次|顿|遍)|{_FOOD_ZH}[^，。！？\n]{{0,6}}(?:每天|一天|一日)[^，。！？\n]{{0,4}}(?:次|顿)",
        r"(?:먹|마시)(?:게|도록) (?:해|도와|유도)|먹여 ?(?:주|보)|먹이(?:세요|십시오|시면)",
        rf"\b{_GIVE_EN}\b[^.!?;\n]{{0,44}}?\b{_FOOD_EN}\b", rf"\b{_FOOD_EN}\b[^.!?\n]{{0,40}}?\b{_NEAR_EN}\b", rf"\b{_NEAR_EN}\b[^.!?\n]{{0,30}}?\b{_FOOD_EN}\b",
        r"\bfeed (?:him|her|it|the|them|your|small|a|some)\b|\b(?:let|encourage|help) (?:\w{1,8} ){1,2}(?:to )?(?:eat|drink)\b|\bhydrated\b",
        rf"(?:放|摆|留|给|提供|准备|喂|备|添|换|补充)[^，。！？\n]{{0,10}}?{_FOOD_ZH}", rf"{_FOOD_ZH}[^。！？\n]{{0,12}}?(?:{_NEAR_ZH}|放在|放到|放进|摆|挪到|移到|备好|准备好)",
        rf"{_NEAR_ZH}[^。！？\n]{{0,10}}?{_FOOD_ZH}", r"(?:让|鼓励|引导|诱导)[^，。！？\n]{0,6}(?:吃|喝|进食|饮水)|补水"),
    _any(
        # 동사에 붙은 부정. 가까이 두지 마세요, 먹이나 물을 주지 마세요
        rf"{_FOOD_KO}(?:(?!고 |며 |면서 |다가 )[^.!?\n]){{0,20}}?(?:{_NEVER_KO}|치우|치워|(?<![가-힣])빼|멀리|중단|끊)",
        r"(?:먹|마시)(?:이|게|도록)? ?(?:하|해)?지 ?(?:마|말|않)",
        # 같은 부정이 이어지는 데까지. 새 동사(and keep …)부터는 다시 본다
        rf"(?:\b(?:not|never|avoid|stop|without|no need to|instead of|rather than)|n['’]t)(?: (?:to|try|trying|also|ever|yet|to try))? (?:force(?:[- ](?:feed|fully))?|feed|{_GIVE_EN})(?:(?! (?:and|but|then|just|instead|so) (?:\w{{1,8}} )?{_GIVE_EN})[^.!?,;\n]){{0,60}}",
        r"\b(?:remove|take away|take out|withhold|hold off on|pull)\b[^.!?,;\n]{0,24}\b" + _FOOD_EN + r"\b[^.!?,;\n]{0,20}", rf"\b{_FOOD_EN}\b (?:\w{{1,8}} ){{0,2}}(?:away|out of (?:reach|the cage))\b",
        rf"(?:不要|不用|不能|不可以?|不宜|不应该?|不得|别|勿|避免|禁止|切忌|暂停|停止|先别|拿走|移走|撤掉|收起)(?:(?!并|但|而|只|，|再把)[^。！？\n]){{0,18}}", rf"{_FOOD_ZH}[^，。！？]{{0,4}}(?:拿走|移走|撤掉|收起|拿开)"))


def breaks(sentence: str, limits: set[str]) -> bool:
    """[limits]일 때 하면 안 되는 말인가. "따뜻하게 하지 마세요"는 괜찮다. 어느 쪽인지 모르면 하면 안 되는 말로 본다."""
    rules = [_HEAT] if limits & {NO_HEAT, NO_HEAT_OR_COLD} else []
    rules += [_COLD] * (NO_HEAT_OR_COLD in limits) + [_COVER] * (NO_COVER in limits) + [_FOOD] * (NO_FOOD_NEARBY in limits)
    return any(rule.bad.search(rule.fine.sub(" ", sentence)) for rule in rules)
