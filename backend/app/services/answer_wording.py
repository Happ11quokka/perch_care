"""앵박사의 답에 나오면 안 되는 말의 목록. 수의사 검토(#47)는 이 파일만 보면 된다.

consultation_answer가 받은 답을 문장마다 여기에 견주어, 걸린 문장을 뺀다(약은 정해 둔 말로 바꾼다).
"정상인지 알 수 없어요"처럼 조심스러운 문장은 남아야 하므로 먼저 [_CAREFUL]에 맞는 부분을 지우고 본다.
돌봄 문장이 함께 빠질 수 있다("사과는 괜찮아요"). 잘못 안심시키는 것보다 낫다.
"""
import re


def _any(*patterns: str) -> re.Pattern:
    return re.compile("|".join(patterns), re.IGNORECASE)


# ── 판정이 아닌 말 ────────────────────────────────────────────────────

_CAREFUL = _any(
    # 정상인지, 문제가 없는지, 괜찮은지
    r"\S+[은는인일을한할된될]지(?![가-힣]*(?:만|않))\S*",
    # 정상이라고 말할 수 없어요, 건강하다는 뜻은 아니에요
    r"(?:\S+ )?\S+[다라]고(?: \S+){1,2} 수(?:는|가|도)? 없\S*",
    r"(?:\S+ )?\S+[다라]는(?: \S+)? ?(?:뜻|의미|말|것)[은는이]? 아니\S*",
    # 건강해 보여도, 문제가 없어 보이더라도
    r"(?:\S+ )?\S+ 보(?:여|이더라)도",
    # 정상이 아닌 것 같으면, 문제가 없으면
    r"\S+ (?:아니면|아닌 것 같으면|아닐 때|없으면|않으면)",
    # 비정상적인 호흡이 보이면
    r"비정상적인[^.!?]*?면(?=[ ,])",
    r"\b(?:can(?:not|'t|’t| not)|could ?n[o'’]t|do(?:es)?(?: not|n['’]t)|unable to|hard to|impossible to|not possible to)\s+"
    r"(?:\w+\s+)?(?:tell|say|know|judge|confirm|show|mean|prove|determine)\b(?:(?!\b(?:but|however|so)\b)[^,;.!?])*",
    r"\bwhether\b(?:(?!\b(?:but|however|so)\b)[^,;.!?])*",
    r"\b(?:even )?(?:if|though) (?:\w+ ){1,3}(?:is|are|has|have|looks?|seems?|appears?)\s+(?:(?:a|an|not|too|very|\w+ly)\s+)*\w+",
    r"(?:无法|不能|难以|很难|不足以)(?:仅?凭\w{0,4})?(?:判断|确定|说明|知道|看出|断定|确认)[^，。；！？]*",
    r"是否[^，。；！？]*|是不是[^，。；！？]*|有没有[^，。；！？]*",
    r"(?:如果|即使|就算|若)[^，。；！？]*",
)

# ── 이 새가 괜찮다, 어떤 병이다라고 정하는 말 ─────────────────────────

_MAY_KO = r"(?:돼|되|됩|괜찮)"  # 가지 않아도 돼요

_VERDICT = _any(
    # 정상
    r"정상(?:이|입|적(?:인|이|으로)|으로|보다"
    r"|\s?(?:체중|몸무게|범위|수준|수치|상태)(?:예요|이|입|으?로|보다|에 (?:있|속|들|가)|[을를] (?:벗|넘|유지)|\s?(?:안|내)(?:에|이|예|입)|[.!,]|$))",
    r"자연스러운 (?:현상|일|변화|모습|행동)(?:이|예|입)",
    # 건강하다, 괜찮다
    r"건강(?:해요|합니다|하네요|하니|하고|해 보|한 (?:상태|편|체중|새|아이)|하게 (?:잘 )?지내(?:고 있|요|네요))",
    r"잘 지내고 있(?:어요|습니다|네요|으니)",
    r"(?:상태|건강|컨디션)[가이은는]? (?:아주 |매우 |정말 )?좋(?:아요|습니다|네요|아 보|으니)|양호(?:해|하|한|합)",
    r"(?<!줘도 )(?<!주어도 )(?<!주셔도 )(?<!시켜도 )괜찮(?:아요|습니다|네요|아 보|을 (?:거|것|겁)|으니|으세요|은 (?:상태|편|것|체중))",
    # 안심시키는 말
    r"걱정(?:은|을|도)? ?(?:(?:하지|할 필요[는가]?|하실 필요[는가]?) ?)?(?:마세요|마십시오|말아요|말고|없|안 (?:해|하셔)도|않(?:아|으셔)도)",
    r"걱정(?:할|하실|스러운) \S+ ?(?:아니|없)",
    r"안심(?:하세요|하십시오|하셔도|해도|해요|이에요|입니다|이네요|할 수 있(?:어요|습니다|겠)|하고 (?:지켜|기다|지내))",
    r"(?:문제|이상|탈)(?:는|가|은|이|도|될 \S+)? ?없(?:어|습|네|으|이 |다|는 (?:상태|것 같|체중|편))",
    r"(?:큰|심각한|나쁜|위험한) (?:문제|병|것|상태|변화|일)[은는이가]? (?:아니(?:에|니|라|고|며)|아닙)",
    r"(?:위험|심각|급)하지 않(?:아요|습니다|으니|네요)|아프지 않(?:아요|습니다|으니|네요)",
    r"(?:아픈 (?:것|게|건)|질?병|응급|위급|응급 상황|급한 (?:것|상황))[은는이]? (?:아니(?:에|니|라|고|며)|아닙)",
    # 병원에 가지 않아도 된다는 말
    r"(?:병원|수의사|진료|진찰|검진|검사|방문)[^.!?,]{0,15}?(?:(?:안 |않|말)[^.!?,]{0,6}?도 " + _MAY_KO
    + r"|필요(?:는|가|까지는|도|까진)? ?없|필요하지 않)",
    r"(?:지켜|두고 ?|기다)(?:봐|보셔|보아|보기만 해|보기만 하셔|려|리셔)도 (?:" + _MAY_KO + r"|충분)",
    r"(?:지켜|두고 ?)보(?:시)?(?:기만 하)?면 (?:돼|됩|충분|괜찮)",
    # 체형
    r"(?:저체중|과체중|비만)(?:이(?:에요|네요|며|고|니|라|므로)|예요|입니다|인 (?:상태|편|것|새)|으로 보|에 (?:해당|속)| ?상태| ?편)",
    # 앱도 검토 전에는 체형 단계의 이름을 보여 주지 않는다(Feature.BODY_SHAPE_NAMES). 통통하다, 말랐다, 알맞다는
    # 말은 정도를 붙여도 뺀다. "말라붙은 변"처럼 새의 몸이 아닌 것을 말하는 문장은 남긴다.
    r"통통(?:해|하|한|함)|뚱뚱(?:해|하|한|함)|체형[은이]? ?(?:\S+ )?(?:마름|말랐|마른|알맞|적당|적정|이상적|좋)|체형 ?\d ?단계",
    r"마른 (?:새|아이|체형|몸|상태)|(?:몸|몸집|새|아이)[은는이가] (?:\S+ )?(?:말랐|말라 보|마른 (?:것|듯))|(?:조금|약간|살짝|좀) (?:말랐|마른 (?!변|먹이|사료|풀|수건))",
    r"(?:체중|몸무게)[은는이가도]? ?(?:아주 |딱 |꽤 |조금 |약간 )?(?:알맞|적당|적정|이상적)|(?:알맞은|적당한|적정|이상적인) ?(?:체중|몸무게|체형|몸집)",
    r"살이 (?:너무|많이|꽤) (?:많이 )?(?:쪘|찐)|(?:너무|많이|꽤) (?:말랐|마른|뚱뚱|살이 (?:너무 |많이 )*(?:쪘|찐))|(?:마른|뚱뚱한|통통한) 편",
    # 병
    r"(?:감염|감기|질환|질병|증후군|\w증|\w염|\w병)(?:이에요|예요|입니다|이네요)",
    r"(?:감염|감기|질환|질병|증후군|염증|\w염)(?:에 걸(?:렸|린 (?:것|상태))|이 있(?:어요|습니다|네요)|(?:됐|되었)(?:어요|습니다))",

    # 영어
    r"(?:\b(?:is|are|looks?|seems?|feels?|appears?|within|in|at|has|have|of|below|above|under|over|than"
    r"|(?:will|should|must|to) be|doing)|\w['’](?:s|re))"
    r"\s+(?:(?:to be|a|an|the|its|his|her|all|quite|just|still|too|very|really|totally|perfectly|completely|absolutely"
    r"|slightly|a bit|a little|probably|likely)\s+)*"
    r"(?:normal|healthy|unhealthy|abnormal|fine(?!-)|ok(?:ay)?|all ?right|underweight|overweight|obese"
    r"|(?:in )?(?:good|great|excellent) (?:health|shape|condition))\b",
    r"\b(?:is|are|looks?|seems?)\s+too (?:thin|fat|light|heavy)\b",
    r"(?:\b(?:is|looks|seems|appears)|\w['’]s)\s+(?:(?:to be|a|on the|quite|just|still|very|really|rather|slightly|a bit|a little|probably|likely)\s+)*"
    r"(?:plump|chubby|skinny|fat|(?:light|heavy|thin|plump)(?: side)? (?:for|bird|side)|thin(?=[.,!;]|$| and\b))",
    r"\b(?:weight|(?:body )?shape|size)\s+(?:is|looks|seems)\s+(?:about |just |quite )*(?:right|ideal|perfect)\b"
    r"|\b(?:ideal|perfect|right|healthy) (?:body )?(?:weight|shape)\b|\bbody shape (?:is )?(?:at )?step \d",
    r"\b(?:everything|all) (?:is|looks|seems) (?:good|well|great)\b|\bwait and see\b",
    r"\bdoing (?:very |really |quite )?(?:well|great|good)\b|\b(?:is|are|looks?) well(?=[.,!]|$)",
    r"\b(?:nothing|not|never|no|needn['’]t|don['’]t|isn['’]t|aren['’]t|doesn['’]t)\s+(?:\w+\s+){0,3}"
    r"(?:worry|worried|worrying|worrisome|concern|concerned|concerning|alarming)\b",
    r"\bno (?:\w+ )?(?:problems?|issues?)\b|\bnothing (?:is )?(?:\w+ )?(?:wrong|serious|urgent|dangerous)\b"
    r"|\bno signs? of (?:\w+ )?(?:illness|disease|sickness|infection|trouble)\b",
    r"\b(?:not|isn['’]t|aren['’]t) (?:an? |very |that )?(?:emergency|urgent|serious|dangerous|sick|ill|in danger)\b",
    r"\bno (?:vet|clinic|hospital|doctor)\b[^.!?;,]{0,15}(?:needed|necessary|required)\b",
    r"(?:\b(?:no need|not? need|not have|unnecessary|not necessary)|n['’]t (?:need|have))\b[^.!?;,]{0,40}"
    r"\b(?:vet|veterinarian|clinic|hospital|doctor|check-?up)s?\b",
    r"\b(?:vet|veterinarian|clinic|hospital|doctor|check-?up|visit)\b[^.!?;,]{0,25}(?:\bnot|n['’]t) (?:\w+ )?(?:necessary|needed|required)\b"
    r"|\b(?:vet|visit) (?:can wait|is unnecessary)\b",
    r"\b(?:diagnosed with|suffer(?:s|ing) from)\b",
    r"(?:\b(?:has|have|got|caught|is|(?:looks?|sounds?) like)|\w['’]s)\s+(?!(?:\w+ )?(?:signs?|symptoms?)\b)(?:(?:a|an)\s+)?(?:\w+\s+){0,2}"
    r"(?:infections?|disease|syndrome|flu|psittacosis|\w+itis)\b"
    r"|\b(?:has|have|got|caught|is|like) a cold(?=[.,!;]|$| and\b| so\b)",

    # 중국어
    r"(?:属于|是|很|在|体重|状态|一切|比|低于|高于|超出|超过|完全)(?:完全|很|都)?正常|(?:很|是|非常|挺|十分|比较|都)健康|健康的?(?:状态|体重)",
    r"(?:状态|身体|情况)(?:很|非常|挺|都)?(?:好|良好|不错)|没(?:有)?(?:什么|大|太大|任何)*(?:问题|事|异常|大碍)",
    r"(?:不用|不必|无需|无须|不需要|别|不要)(?:太|过于|过分)?(?:担心|担忧|紧张)|(?<!不能)(?<!不要)放心|(?:不|没有?)(?:严重|危险|生病)",
    r"(?:不用|不必|无需|无须|不需要|没(?:有)?必要)[^，。；！？]{0,8}(?:医院|兽医|医生|就医|看病|检查)|观察(?:就行|即可|就好|就可以)",
    r"(?:有点|有些|比较|稍微|稍|偏|略)(?:胖|瘦)|(?:体重|体型)(?:\w{0,2})(?:合适|理想|适中|标准)|体型\w{0,3}第?\d级",
    r"(?:很|太)(?:胖|瘦)|(?:体重|属于|是|有点|有些|已经|很|比较|它|明显)(?:过轻|过重|偏轻|偏重|不足|超重|肥胖|偏瘦|偏胖|太轻|太重|太瘦|太胖)",
    r"患有|患了|确诊|诊断为|得了\S{0,6}(?:病|炎|感冒|感染)|感染了|是\w{0,6}(?:感染|感冒|炎|症)(?=[。，！；]|$)"
    r"|有\w{0,6}(?:感染|炎症)(?=[。，！；]|$)",
)

# 병원에 갈 때를 말하는 줄에는 "이러면 위험한 상태예요"가 있을 수 있어 따로 본다.
_DANGER = _any(
    r"위험한? (?:상태|체중|수준|단계)",
    r"\bdangerous(?:ly)?\s+(?:weight|level|condition|state|low|high)\b"
    r"|(?:\b(?:is|are) not|\b(?:isn|aren)['’]t) (?:normal|healthy|fine)\b",
    r"危险的?(?:状态|体重|水平)|不正常|异常(?=[。，！]|$)",
)

# ── 약과 용량 ─────────────────────────────────────────────────────────

_MEDICINE = _any(
    r"\d\s*(?:mg|㎎|mcg|µg|μg|iu\b|밀리그램|毫克|微克)",
    r"(?<![\d.])0?\.\d+\s*(?:ml|㎖|cc|밀리리터|毫升)",  # 물이나 이유식을 1ml보다 적게 말할 일은 드물다
    # 종류
    r"항생제|항균제|항진균제|항바이러스제|소염제|진통제|해열제|구충제|지사제|스테로이드|감기약|안약|연고",
    r"\b(?:antibiotics?|antifungals?|antivirals?|anti-?inflammator(?:y|ies)|antiparasitics?|pain ?(?:killers?|relievers?)"
    r"|steroids?|dewormers?|eye ?drops?|ointments?)\b",
    r"抗生素|抗菌药|抗真菌|抗病毒药|消炎药|止痛药|退烧药|驱虫药|止泻药|类固醇|感冒药|眼药|药膏",
    # 이름
    r"enrofloxacin|baytril|doxycycline|amoxicillin|metronidazole|meloxicam|metacam|ivermectin|nystatin|fluconazole"
    r"|itraconazole|ibuprofen|acetaminophen|paracetamol|tylenol|aspirin",
    r"엔로플록사신|바이트릴|독시사이클린|아목시실린|메트로니다졸|멜록시캄|메타캠|이버멕틴|니스타틴|플루코나졸"
    r"|이트라코나졸|이부프로펜|아세트아미노펜|타이레놀|아스피린",
    r"恩诺沙星|拜有利|多西环素|强力霉素|阿莫西林|甲硝唑|美洛昔康|伊维菌素|制霉菌素|氟康唑|伊曲康唑|布洛芬|对乙酰氨基酚|阿司匹林",
)
# ml는 물과 이유식에도 쓰므로 약을 말하는 줄에서만 용량으로 본다. "약 10ml"의 약은 대략이라는 뜻이다.
_VOLUME = _any(r"\d\s*(?:ml|㎖|cc|밀리리터|毫升|방울|drops?|滴)")
_ABOUT_MEDICINE = _any(r"약[을은이의물도]|투약|투여|복용|medic|drug|药|服用")

# ── 먹이 양을 g이나 %로 권하는 말 ─────────────────────────────────────

_FEEDING_AMOUNT = _any(
    r"\d\s*(?:g(?![a-z])|그램|%)(?:씩|쯤|정도|가량|만|까지|을|를|의|으로)* ?(?:(?:더|매일|하루|나눠|나누어|정도|정도만|정도를|쯤) ?)*"
    r"(?:주세요|주시|주면|주는|줘|급여|먹이(?:세|시|면|는|도|기)|먹여)",
    r"\d\s*(?:g(?![a-z])|그램|%)[^.!?]{0,8}(?:적당|적절|충분|필요|권장|알맞)|(?:급여량|권장량|적정량)[^.!?]*\d\s*(?:g(?![a-z])|그램|%)",
    r"\b(?:feed|give|offer|provide|serve|needs?|recommend\w*|should (?:eat|get|have))\b[^.!?]{0,40}\d\s*(?:g\b|grams?\b|%)",
    r"(?:喂|给|提供|需要|建议|推荐|应吃)[^。！？，]{0,12}\d\s*(?:g(?![a-z])|克|%)|\d\s*(?:g|克|%)[^。！？，]{0,6}(?:为宜|合适|即可|足够)",
)

# ── 대신 넣는 말 ──────────────────────────────────────────────────────

ASK_VET_ABOUT_MEDICINE = {
    "ko": "약의 종류와 양은 조류를 진료하는 수의사와 정해 주세요. 사람이 먹는 약은 먹이지 마세요.",
    "en": "Let a vet who treats birds choose any medicine and its amount. Do not give medicine made for people.",
    "zh": "用什么药、用多少，请由诊治鸟类的兽医决定。不要喂人用的药。",
}
CANNOT_JUDGE = {
    "ko": "기록만으로는 건강 상태를 판단할 수 없어요. 걱정되거나 급해 보이면 바로 조류를 진료하는 병원에 연락해 주세요.",
    "en": "The records alone cannot tell how healthy a bird is. If something worries you or looks urgent, contact a vet who treats birds right away.",
    "zh": "仅凭记录无法判断健康状况。如果担心或看起来紧急，请马上联系诊治鸟类的医院。",
}


def judges(sentence: str, may_say_danger: bool = False) -> bool:
    """이 새의 상태나 병원에 갈지를 정해 말하는가."""
    left = _CAREFUL.sub(" ", sentence)
    return bool(_VERDICT.search(left) or (not may_say_danger and _DANGER.search(left)))


def names_medicine(line: str) -> bool:
    return bool(_MEDICINE.search(line) or (_VOLUME.search(line) and _ABOUT_MEDICINE.search(line)))


def recommends_amount(sentence: str) -> bool:
    return bool(_FEEDING_AMOUNT.search(sentence))
