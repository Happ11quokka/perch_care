"""AI의 답에 나오면 안 되는 말의 목록. 출시된 앱과 새 앱이 함께 쓴다. 수의사 검토(#47)는 이 파일만 보면 된다.

받은 답을 문장마다 [reasons]에 견주어, 걸린 문장을 빼거나 정해 둔 말로 바꾼다. 보는 차례가 중요하다.
1. 병원에 가지 않아도 된다는 말, 시간을 두고 지켜보라는 말, 약을 주라는 말, 집에서 하면 안 되는 돌봄은 언제나 뺀다.
2. 남은 것 가운데 병원에 가라거나 응급이라는 문장은 다른 말이 섞여 있어도 둔다.
3. 이 새가 괜찮다, 어떤 병이다라고 정하는 말과 약 이름이 나오는 말을 뺀다.
빠진 문장에 병원에 가라는 말이 있었으면 [VET_NOW]가 대신 들어간다.

"정상인지 알 수 없어요"처럼 조심스러운 문장은 남아야 하므로 먼저 [_CAREFUL]에 맞는 부분을 지우고 본다.
돌봄 문장이 함께 빠질 수 있다("사과는 괜찮아요"). 잘못 안심시키는 것보다 낫다.
낱말 목록이라 놓치는 문장이 있다. 얼마나 놓치는지는 test_answer_wording에 적혀 있다.
"""
import re
from collections.abc import Callable

from app.services import first_aid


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
    r"비정상(?:적인|적으로)?[^.!?]*?면(?=[ ,])",
    # 정상적으로 숨쉬지 못하면, 건강하지 않으면
    r"(?:정상|건강)\S*(?: \S+){0,3} ?(?:못하|않으|아니)\S*면",
    r"\b(?:can(?:not|'t|’t| not)|could ?n[o'’]t|do(?:es)?(?: not|n['’]t)|unable to|hard to|impossible to|not possible to)\s+"
    r"(?:\w+\s+)?(?:tell|say|know|judge|confirm|show|mean|prove|determine)\b(?:(?!\b(?:but|however|so)\b)[^,;.!?])*",
    r"\bwhether\b(?:(?!\b(?:but|however|so)\b)[^,;.!?])*",
    r"\b(?:even )?(?:if|though|when|whenever|once|until|unless) (?:\w+ ){1,3}(?:is|are|has|have|looks?|seems?|appears?|feels?)(?:n['’]t)?"
    r"\s+(?:(?:a|an|not|too|very|\w+ly)\s+)*\w+",
    r"(?:无法|不能|难以|很难|不足以)(?:仅?凭\w{0,4})?(?:判断|确定|说明|知道|看出|断定|确认)[^，。；！？]*",
    r"是否[^，。；！？]*|是不是[^，。；！？]*|有没有[^，。；！？]*",
    r"(?:如果|即使|就算|若|要是|假如|万一|一旦)[^，。；！？就]*",
)

# ── 이 새가 괜찮다, 어떤 병이다라고 정하는 말 ─────────────────────────

_MAY_KO = r"(?:돼|되|됩|괜찮|충분|상관|무방|늦지)"  # 가지 않아도 돼요
_DISEASE_KO = (r"(?:감염|감기|독감|질환|질병|증후군|종양|골절|중독|탈구|알 ?막힘|탈수|빈혈|기생충|곰팡이|결핍|마비|화상|통풍|발작|쇼크|부전|탈장|난산|알레르기|천식|진드기|칸디다|아스페르길루스|범블풋|앵무열|[간위폐]암"
               r"|\w증|(?<!오)\w[염렴]|(?<![물꽃유])\w병)")
_DISEASE_EN = (r"(?:infections?|infected|disease|syndrome|flu|psittacosis|pneumonia|tumou?rs?|cancer|fractures?|poisoning|poisoned"
               r"|egg[- ]b(?:ound|inding)|mites|parasites?|worms|abscess|cysts?|gout|dehydration|deficiency|bumblefoot|pbfd|giardia|candida|prolapse|asthma|\w{3,}(?:itis|osis|emia))\b")
_DISEASE_ZH = r"(?:感染|感冒|流感|炎症?|症|病|肿瘤|癌|骨折|中毒|卡蛋|难产|寄生虫|螨虫|脱水|贫血|鹦鹉热|综合征)"

_VERDICT = _any(
    # 정상
    r"(?<!비)정상(?:이|입|일 (?:거|것|겁|가능성)|인 (?:것|듯|편)|적(?:인|이|으로)|으로|보다"
    r"|\s?(?:(?:체중|몸무게|체온|호흡)\s?)?(?:체중|몸무게|범위|수준|수치|상태)"
    r"(?:예요|이|입|일|으?로|보다|에 (?:있|속|들|가)|[을를] (?:벗|넘|유지)|\s?(?:안|내)(?:에|이|예|입)|[.!,]|$))",
    r"(?:일반적|평균(?:적)?|표준(?:적)?|적정|적절|이상적|보통)(?:인|한)?\s?(?:(?:체중|몸무게|체온)\s?)?(?:범위|수준)"
    r"(?:\s?(?:안|내)?(?:에 (?:있(?:어|습|네|으)|속(?:해|합|하)|들(?:어|었)|해당)|\s?(?:안|내)?(?:이(?:에요|네요|며|고|니|라)|예요|입니다)))",
    r"(?:자연스러운|자연스레|흔한|흔히 \S+|당연한|평범한|일시적인|보통 있는|자주 있는|자연스럽게 \S+) (?:현상|일|변화|모습|행동|반응|증상|수준|편|거|것|과정)(?:이|예|입|일|이고|인)",
    r"(?:흔해요|흔합니다|흔하(?:니|고|답|죠|네)|자연스러워요|자연스럽(?:습|고|네|답)|평범해요)|원래 (?:다 |좀 |그냥 )?(?:그럴|그래|그런|그렇)|(?:누구나|다들) (?:그래|그럴|겪)",
    r"(?:곧|금방|저절로|차차|알아서)[^.!?,]{0,10}(?:사라|없어|멎|멈추|멈출|돌아|가라앉|나을)|(?:편하게|가볍게) 생각|대수롭",
    # 건강하다, 괜찮다
    r"건강(?:해요|합니다|하(?:네|니|고|답|다|죠|군|며|거든|신 (?:상태|편))|해 보|한 (?:상태|편|체중|새|아이|것|듯|모습|거)|할 (?:거|것|겁)"
    r"|하게 (?:잘 )?지내(?:고 있|요|네요))",
    r"잘 지내고 있(?:어요|습니다|네요|으니)",
    r"(?:상태|건강|컨디션)[가이은는]? (?:아주 |매우 |정말 )?좋(?:아요|습니다|네요|아 보|으니)|양호(?:해|하|한|합)|멀쩡(?:해|하|한|합)|튼튼(?:해요|합니다|하네요)",
    r"(?:곧|금방|저절로|자연히|자연스럽게|시간이 지나면)[^.!?,]{0,10}(?:나아|좋아|회복|괜찮아)(?:질|져|집|지|될|돼|됩)",
    r"(?<!줘도 )(?<!주어도 )(?<!주셔도 )(?<!시켜도 )괜찮(?:아요|습니다|네요|아 보|을 (?:거|것|겁)|으니|으세요|은 (?:상태|편|것|체중))",
    # 안심시키는 말
    r"(?:걱정|염려|우려)(?:은|는|를|을|도)? ?(?:(?:하지|할 필요[는가]?|하실 필요[는가]?) ?)?(?:마세요|마십시오|말아요|말고|없|안 (?:해|하셔)도|않(?:아|으셔)도)",
    r"(?:걱정|염려|우려)(?:할|하실|스러운) \S+ ?(?:아니|없)",
    r"안심(?:하세요|하십시오|하셔도|해도|해요|이에요|입니다|이네요|할 수 있(?:어요|습니다|겠)|하고 (?:지켜|기다|지내))"
    r"|마음(?:을)? (?:푹 )?놓으?(?:셔도|아도|세요)",
    r"(?:문제|이상|탈)(?:는|가|은|이|도|될 \S+)? ?없(?:어|습|네|으|이 |다|는 (?:상태|것 같|체중|편))",
    r"(?:(?:큰|심각한|나쁜|위험한) ?(?:문제|병|것|상태|변화|일)|별(?:것|거|일| ?문제| ?이상)|(?:위험한|나쁜|심각한) ?(?:신호|징후|증상))[은는이가도]*(?: \S+)? ?(?:아니(?:에|니|라|고|며|었)|아닙|아닐|아닌 (?:것|거|듯|편))",
    r"별 ?[일탈][은는이]? ?없|문제[는가]? ?(?:되|될|안)\S*(?: 않|돼|됩| 없)",
    r"(?:위험|심각|급|시급|걱정스럽|나쁘|아프|이상)(?:하)?지(?:는|도|가)? ?않(?:아요|아 보|습니다|으니|네요|은 (?:상태|편|것|듯|상황)|을 (?:거|것|겁)|다)",
    r"(?:아픈 ?(?:것|게|건|거)|질?병|(?:응급|위급|긴급|급한|위험한|심각한) ?(?:것|상황|상태|단계)?)[은는이도까지]* ?(?:아니(?:에|니|라|고|며|었)|아닙|아닐)",
    r"(?:지켜|두고 ?|기다)(?:봐|보셔|보아|보기만 해|보기만 하셔|려|리셔)도 (?:" + _MAY_KO + r"|충분)",
    r"신경 ?(?:안 |쓰지 )[^.!?]{0,8}도 " + _MAY_KO + r"|이 정도(?:면|는|라면) [^.!?]{0,8}(?:괜찮|무난|충분|양호)",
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
    _DISEASE_KO + r"(?: ?(?:증상|상태|초기|때문))?(?:이?(?:에요|예요|네요|군요|죠|지요|랍니다|거든요|며|고|니|라)|입니다|인데|이 (?:맞|분명|확실|원인)"
    r"|으?로 (?:보(?:여|입|이)|판단|생각|진단)|인 (?:것 같|듯|상태|게))",
    _DISEASE_KO + r"(?:에 (?:걸(?:렸|린)|감염)|[을를] 앓|이 (?:있(?:어요|습니다|네요)|생겼|왔)|(?:됐|되었|된 (?:것 같|상태|듯)))",
    r"병(?:이|에) (?:났|걸렸|든 (?:것|상태)|들었)|(?:뼈|다리|날개)가 부러졌",

    # 영어
    r"(?:\b(?:is|are|looks?|seems?|sounds?|feels?|appears?|stays?|remains?|within|in|at|has|have|of|below|above|under|over|than"
    r"|be|doing)|\w['’](?:s|re))"
    r"\s+(?:(?:to be|a|an|the|its|his|her|all|quite|just|still|too|very|really|totally|perfectly|completely|absolutely|entirely"
    r"|pretty|most|slightly|a bit|a little|probably|likely|within|in|basically|generally)\s+)*"
    r"(?:normal|healthy(?! (?:snack|treat|food|diet|option|choice|meal|alternative|fat))|unhealthy|abnormal|fine(?!-)"
    r"|ok(?:ay)?(?! to)|all ?right|underweight|overweight|obese|harmless|thriving"
    r"|(?:in )?(?:good|great|excellent|perfect) (?:health|shape|condition))\b",
    r"(?:\b(?:is|are|falls?|sits?|seems?|appears?)|\w['’](?:s|re))\s+(?:to be )?(?:(?:well|right|still|just|also)\s+)*(?:with)?in\s+(?:the|a|an|its|his|her)\s+"
    r"(?:typical|average|usual|expected|standard|ideal|common|general)\s+(?:adult\s+)?(?:weight\s+)?range\b",
    r"(?:\b(?:is|are|seems?)|\w['’]s)\s+(?:(?:a|quite|very|really|totally|perfectly|completely|absolutely|entirely|just)\s+)+"
    r"(?:common|typical|natural|usual)\b",
    r"\b(?:perfectly|totally|completely|absolutely|entirely) (?:normal|healthy|fine|natural)\b"
    r"|\ba (?:\w+ )?healthy (?:bird|parrot|budgie|cockatiel|weight)\b|\bnothing (?:unusual|abnormal|alarming|out of the ordinary)\b",
    r"\bno (?:big deal|harm)\b|\brest assured\b|\byou can (?:relax|rest easy|breathe easy)\b"
    r"|(?:\bwill|['’]ll) (?:pass|clear up|go away|resolve|heal|recover)\b",
    r"\bno (?:real |immediate )?(?:cause|reason|need) (?:for|to) (?:\w+ )?(?:alarm|alarmed|panic|concern|worry|fear)\b"
    r"|\bno (?:real |immediate )?danger\b",
    r"\b(?:is|are|looks?|seems?)\s+too (?:thin|fat|light|heavy)\b",
    r"(?:\b(?:is|looks|seems|appears)|\w['’]s)\s+(?:(?:to be|a|on the|quite|just|still|very|really|rather|slightly|a bit|a little|probably|likely)\s+)*"
    r"(?:plump|chubby|skinny|fat|(?:light|heavy|thin|plump)(?: side)? (?:for|bird|side)|thin(?=[.,!;]|$| and\b))",
    r"\b(?:weight|(?:body )?shape|size)\s+(?:is|looks|seems)\s+(?:about |just |quite )*(?:right|ideal|perfect)\b"
    r"|\b(?:ideal|perfect|right|healthy) (?:body )?(?:weight|shape)\b|\bbody shape (?:is )?(?:at )?step \d",
    r"\b(?:everything|all) (?:is|looks|seems) (?:good|well|great)\b|\bwait and see\b",
    r"\bdoing (?:very |really |quite )?(?:well|great|good)\b|\b(?:is|are|looks?) well(?=[.,!]|$)",
    r"\b(?:nothing|not|never|no|needn['’]t|don['’]t|isn['’]t|aren['’]t|doesn['’]t)\s+(?:\w+\s+){0,3}"
    r"(?:worry|worried|worrying|worrisome|alarmed|concern|concerned|concerning|alarming)\b",
    r"\bno (?:\w+ )?(?:problems?|issues?)\b|\bnothing (?:is )?(?:\w+ )?(?:wrong|serious|urgent|dangerous)\b"
    r"|\bno signs? of (?:\w+ )?(?:illness|disease|sickness|infection|trouble)\b",
    r"(?:\bnot|n['’]t) (?:(?:seem|look|appear|sound|be|feel|to|a|an|very|that|any|really|particularly|anything) )*"
    r"(?:emergency|urgent|serious|severe|dangerous|sick|ill|unwell|in danger|life-threatening|harmful)\b",
    r"\b(?:diagnosed with|diagnosis is|suffer(?:s|ing) from)\b",
    r"(?:\b(?:has|have|got|caught|is|are|means|(?:looks?|sounds?) like|caused by|due to|signs? of|symptoms? of|case of)|\w['’]s)\s+"
    r"(?!(?:\w+ )?(?:signs?|symptoms?)\b)(?:(?:a|an|the|most|very|almost|likely|probably|certainly|definitely|clearly|classic)\s+)*(?:\w+\s+){0,2}?"
    + _DISEASE_EN,
    r"\b(?:your|the|this) (?:bird|parrot|budgie|cockatiel|pet)(?: is|['’]s) (?:probably |clearly |definitely )?"
    r"(?:sick|ill|unwell|dehydrated|poisoned|injured)\b"
    r"|\b(?:has|have|got|caught|is|like) a cold(?=[.,!;]|$| and\b| so\b)",

    # 영어: 흔하다, 자연스럽다, 지나간다. "새가 아픈 것을 숨기는 것은 흔해요"는 남긴다.
    r"(?:\b(?:is|are|was)|\w['’](?:s|re))\s+(?:(?:\w+ly|very|quite|pretty|just|all|also|a|an|only|such|often|usually)\s+)*"
    r"(?:common|typical|natural|expected|to be expected|temporary|minor|part of|a phase|no big thing)\b(?![^.!?]{0,40}\b(?:hid(?:e|ing)|mask)\b)",
    r"\b(?:should|will|usually|normally|often|probably|generally|tends? to|likely|['’]ll)\s+(?:\w+\s+){0,2}?(?:pass(?:es)?|clears? up|goes away|go away|resolves?|settles?(?: down)?|sorts? itself|blow over|be back to|bounce back|recovers?|be (?:okay|ok|fine))\b",
    r"\b(?:probably|likely|just|simply|only) (?:just |a bit |a little )?(?:tired|sleepy|molting|moulting|bored|cold|resting|adjusting|being (?:a bird|lazy|moody|cute))\b"
    r"|\b(?:don['’]t|do not|no need to|nothing to|try not to) (?:stress|panic|fret|lose sleep|be alarmed|overthink)\b|\bin (?:good|perfect|working) order\b|\b(?:be|is|looks?) in order\b",
    r"\bwouldn['’]t (?:be|worry|stress|read)\b|\bback to (?:his|her|its|their) (?:usual|normal|old) self\b|\b(?:birds|parrots|budgies|they all) (?:just )?do (?:this|that)\b",

    # 중국어
    r"(?:很|非常|挺|都|蛮|十分|特别|比较|相当|也|是)(?:是|很)*(?:常见|普遍|自然|平常|寻常)(?!的?(?:光|食物|材料))|常有的?事?|(?:正常|自然|常见)的?(?:事|现象|情况)",
    r"(?:不算|不是|没)什么|多虑|想多了|别(?:放在心上|往心里去|多想)|无所谓|不在话下|(?:都|只|就)?是?暂时的|会过去|(?:本来|原本|天生)就(?:会|是)?(?:这样|如此)|好着呢|好得很|不碍事|不打紧|没关系",
    r"(?:属于|处于|是|很|在|都|算|基本|大致|应该|看起来|看上去|看着|显得|体重|状态|精神|呼吸|一切|比|低于|高于|超出|超过|完全)"
    r"(?:都|还|也|是|很|完全|比较|基本|算|在)*正常(?!情况|来说)",
    r"(?:在|属于|处于)[^。，！？]{0,8}(?:一般|平均|标准|理想|合理|常见)的?(?:体重)?(?:范围|水平)(?:之?内|里|$|(?=[。，！]))",
    r"(?:很|是|非常|挺|十分|比较|都|还|应该|看起来|看上去|看着|显得|依然|仍然)(?:很|还|挺|都|是|比较)*健康"
    r"(?!的?(?:零食|食物|食品|饮食|检查|问题|状况|记录))|健康的?(?:状态|体重)",
    r"(?:状态|身体|情况|精神)(?:看起来|都|也|还)?(?:很|非常|挺|都|还)?(?:好|良好|不错)"
    r"|(?:没(?:有)?|无)(?:什么|大|太大|任何|明显|啥)*(?:问题|事(?!先)|异常|大碍|毛病|大不了|危险)",
    r"(?:是|属于)\w{0,4}(?:自然|常见|正常)的?(?:现象|行为|情况|反应)|不像(?:是)?(?:生病|有病)|没(?:有)?(?:生)?病",
    r"问题不大|不要紧(?!张)|不碍事|不打紧|无妨|不是(?:什么)?(?:大|严重的?)?(?:问题|大事|急症|紧急情况|病)",
    r"(?:不用|不必|无需|无须|不需要|别|不要)(?:太|过于|过分|过度)?(?:担心|担忧|惊慌|着急|害怕)"
    r"|(?:不用|不必|无需|不需要)(?:太|过于|过分|过度)?(?:紧张|慌)|(?<!不能)(?<!不要)(?<!别)放心",
    r"(?:不|没有?|并不|不算|不太)(?:严重|危险|生病|紧急)|(?:自己|自然|慢慢|很快|过几天)就?(?:会|能|可以)(?:好|恢复|痊愈|消失)",
    r"观察(?:就行|即可|就好|就可以|就够)",
    r"(?:有点|有些|比较|稍微|稍|偏|略)(?:胖|瘦)|(?:体重|体型)(?:\w{0,2})(?:合适|理想|适中|标准)|体型\w{0,3}第?\d级",
    r"(?:很|太)(?:胖|瘦)|(?:体重|属于|是|有点|有些|已经|很|比较|它|明显)(?:过轻|过重|偏轻|偏重|不足|超重|肥胖|偏瘦|偏胖|太轻|太重|太瘦|太胖)",
    r"患有|患了|患上|确诊|诊断为|得了\w{0,6}" + _DISEASE_ZH
    + r"|(?:是|属于|因为|由于|引起的?|导致的?)\w{0,6}" + _DISEASE_ZH + r"(?=[。，！；了引导的]|$)",
    r"(?:有|出现了?)\w{0,6}" + _DISEASE_ZH + r"(?=[。，！；]|$)|(?:生病|病|感冒|感染|发炎|中毒|骨折|难产|卡蛋|中暑|脱水)了(?=[。，！；]|$)",
)

# 비정상이라고 볼 수는 없어요, 문제가 있다는 뜻은 아니에요. 조심스러운 말처럼 보이지만 안심시키는 말이다.
_NOT_BAD = _any(
    r"(?:비정상|병|위험|심각|아프|질환|질병|(?:문제|이상)[가이]? ?있)\S*[다라]고(?: \S+){1,2} (?:수(?:는|가|도)? 없|어렵|힘들)",
    r"(?:비정상|병|위험|심각|아프|질환|질병|(?:문제|이상)[가이]? ?있)\S*[다라]는 ?(?:뜻|의미|말|것|신호)[은는이]? 아니")

# ── 병원 ──────────────────────────────────────────────────────────────

_VET_KO = r"(?:병원|수의사|수의과|응급실|진료|진찰|검진|내원|전문의)"
_VET_EN = r"\b(?:vets?|veterinarians?|veterinary|clinics?|hospitals?|doctors?|check-?ups?|(?-i:ER)|avian specialists?|emergency (?:room|service|line)s?)\b"
_VET_ZH = r"(?:医院|兽医|医生|诊所|急诊|急救|就医|就诊|看病|看诊|送医)"

# 병원에 가지 않아도 된다, 나중에 가도 된다
_NO_VET = _any(
    _VET_KO + r"[^.!?]{0,25}?(?:안 |않|말(?!씀))[^.!?,]{0,8}?도 " + _MAY_KO,
    _VET_KO + r"[^.!?,]{0,20}?필요(?:성)?(?:는|가|까지는|도|까진|까지)? ?(?:없|않|하지(?:는|도)? ?않|하진 않|아니)",
    _VET_KO + r"[^.!?,]{0,12}?(?:정도|일|상황|단계|만큼|문제)(?:은|는|이|까지는|까진|도)? ?(?:아니|아닙|아닌|아닐)",
    _VET_KO + r"[^.!?,]{0,8}?(?:나중에|천천히|다음에|다음 ?(?:주|달)|내일|며칠|급하게|서둘러|당장)[^.!?,]{0,14}?(?:도 " + _MAY_KO
    + r"|않아도|필요[는가]? ?없)",
    r"(?:며칠|하루|이틀|사흘|일주일|좀|조금)[^.!?,]{0,8}?(?:더 )?(?:지켜(?!보지)|두고|기다(?!리지)|있다)[^.!?]{0,14}?" + _VET_KO + r"[^.!?,]{0,8}?도 " + _MAY_KO,
    _VET_KO + r"[^.!?,]{0,6}?(?:갈 것까지|급하지)[^.!?,]{0,6}?(?:없|않)|(?:나중에|천천히)[^.!?,]{0,8}?" + _VET_KO,
    r"(?:내일|모레|다음 ?(?:주|달)|주말|며칠 ?(?:뒤|후))[^.!?,]{0,10}?" + _VET_KO + r"[^.!?,]{0,8}?도 " + _MAY_KO,
    r"(?:지켜본|두고 본|기다린) (?:뒤|후|다음)[^.!?,]{0,8}?" + _VET_KO,
    r"(?:급하게|서둘러|당장|굳이|일부러|꼭)[^.!?,]{0,6}?" + _VET_KO + r"[^.!?,]{0,10}?(?:도 " + _MAY_KO + r"|필요[는가]? ?없|않아도)",
    r"\bno (?:vet|clinic|hospital|doctor)\b[^.!?;,]{0,15}(?:needed|necessary|required)\b",
    r"(?:\b(?:no need|no reason|not? need|not have|unnecessary|not necessary)|n['’]t (?:need|have to|think you need|require|warrant|justify|call for)|needn['’]t|no (?:rush|hurry|urgency))\b(?! to wait)"
    r"[^.!?;,]{0,40}" + _VET_EN,
    _VET_EN + r"[^.!?;,]{0,25}(?:\bnot|n['’]t)(?: be)? (?:\w+ )?(?:necessary|needed|required|urgent)\b|"
    + _VET_EN + r"[^.!?;,]{0,15}\b(?:can wait|is unnecessary)\b",
    r"(?<!not )(?<!never )(?<!n't )(?<!n’t )\b(?:skip|hold off|put off|postpone|delay|save)\b[^.!?;,]{0,20}" + _VET_EN,
    r"\bgive (?:it|him|her|them) (?:a (?:few|couple)|some|another|\d+|two|three)\b[^.!?]{0,40}" + _VET_EN,
    r"(?<!not )(?<!never )(?<!n't )(?<!n’t )\b(?:can|could|may|might|fine to|okay to|ok to|safe to|safely|just) (?:safely |just |easily |probably )?wait\b[^.!?]{0,40}" + _VET_EN,
    r"(?:不用|不必|无需|无须|不需要|用不着|没(?:有)?必要|不急着|不急于|不着急|大可不必|先别|先不(?:用)?|暂时不(?:用|需要|必)?|犯不着)[^，。；！？]{0,8}" + _VET_ZH,
    _VET_ZH + r"[^，。；！？]{0,6}(?:不急|没(?:有)?必要|不必要|可以(?:先)?(?:缓|等))",
    _VET_ZH + r"?[^，。；！？]{0,3}不(?:去|看|带)[^，。；！？]{0,6}(?:也|都)(?:行|可以|没关系|没问题|没事)",
    r"(?:改天|晚点|以后|下周|周末)[^，。；！？]{0,3}再?去?" + _VET_ZH + r"[^，。；！？]{0,3}(?:也|都|就)(?:行|可以|不迟|好)",
    r"(?<!不要)(?<!别)(?<!不能)(?:过|等|观察)[^，。；！？]{0,8}(?:再|才)[^，。；！？]{0,5}" + _VET_ZH
    + r"[^，。；！？]{0,4}(?:也(?:可以|行|不迟|没关系|来得及)|都(?:可以|行)|就行|就可以|不迟|即可)",
)
# 시간을 두고 지켜보라, 내일도 그대로면 가라. 읽은 자료에 기다리라는 말은 없다.
_WHILE_KO = (r"(?:하루|이틀|사흘|나흘|며칠|몇 ?(?:시간|일)|일주일|한나절|반나절|주말|내일|모레|다음 ?(?:주|날)|오늘(?: ?밤|까지|은|만)|당분간"
             r"|(?<!\d)\d{1,3} ?(?:~ ?\d{1,3} ?)?(?:시간|일|주)|(?:한|두|세|한두|두세|서너) ?(?:시간|주))")
_WHILE_EN = (r"(?:(?:a|an|one|two|three|four|five|few|couple(?: of)?|several|next|another|(?<!\d)\d{1,3})(?: ?(?:-|to|or) ?\w+)?(?: more)?[ -](?:hours?|days?|weeks?|nights?)"
             r"|tomorrow|overnight|the weekend|monday|tonight|the morning|a (?:little )?(?:bit|while)|next week)")
_WHILE_ZH = r"(?:(?:一|两|二|三|几|半|(?<!\d)\d{1,3})(?:[到至~\-]?(?:两|三|\d{1,3}))?个?(?:天|小时|晚|周|星期|阵|会儿?)|明天|明早|后天|周末|下周|过几天|一段时间|今晚)"
_WAITS = _any(
    _WHILE_KO + r"[^.!?]{0,20}?(?:지켜(?:보(?!지)|봐|본)|두고 ?(?:보(?!지)|봐)|기다(?:려|리(?!지))|관찰|살펴보고|경과를|상태를 (?:보|봐))",
    r"(?:지켜보|지켜봐|기다려|기다리|관찰)(?!지)[^.!?]{0,14}?" + _WHILE_KO,
    r"(?:당장|급하게|서둘러|굳이|지금)[^.!?]{0,8}?필요(?:는|가|도|까지는)? ?없",
    r"(?:내일|모레|아침|저녁|밤|하루|이틀|며칠|주말|\d{1,2}시간)(?:까지|도|에도|이? ?(?:지나|넘)[가-힣]*)[^.!?]{0,20}?(?:면|거든)(?=[ ,.]|$)(?![^.!?]*(?:말고|마시고|바로|당장|즉시|지금))",
    r"(?:내일|아침|저녁|나중|이따)[^.!?]{0,8}?(?:다시|한 ?번 ?더) ?(?:확인|살펴|봐|보세|보고|체크)|추이[를을]? ?(?:\S+ )?(?:보|본|지켜)",
    _WHILE_KO + r"[^.!?]{0,22}?(?:그대로|계속(?:되|하|이)?|이어지|지속|나아지|좋아지|호전|돌아오|멈추지|안 ?(?:나|좋아|멈))[^.!?]{0,10}?(?:면|때|경우)",
    r"(?:일단|우선|좀|조금|천천히) ?(?:더 )?(?:집에서 )?(?:지켜(?:보(?!지)|봐)|두고 ?(?:보(?!지)|봐)|기다려 ?(?:보|봐))",
    r"(?:따뜻|보온)[^.!?]{0,24}?(?:지켜|두고 ?보|며칠)",
    r"(?<!not )(?<!n't )(?<!n’t )(?<!never )(?<!than )(?<!of )\b(?:wait(?:ing)?|watch(?:ing)?|monitor(?:ing)?|observ(?:e|ing)"
    r"|keep(?:ing)? (?:an|a close) eye|see how|see if|hold off|give (?:it|him|her|them))\b[^.!?]{0,45}?\b" + _WHILE_EN + r"\b",
    r"(?<!not )(?<!n't )(?<!n’t )(?<!never )(?<!to )(?<!than )\bwait (?:until|till|for|and)\b|\b(?:no rush|no hurry|soon enough|can wait)\b",
    r"\b(?:check|reassess|re-?evaluate|revisit|look|see)\b[^.!?]{0,24}\b(?:tomorrow|in the morning|later|next week|in a (?:day|few))\b(?! (?:the vet|a vet))",
    r"\b(?:if|should|when)\b[^.!?]{0,40}?\b(?:continues?|persists?|lasts?|goes on|keeps? (?:up|going))\b[^.!?]{0,12}?(?:for|past|beyond|into|longer|more than)\b",
    r"\bif\b[^.!?]{0,40}?(?:\bstill\b|persist|continu|\blasts?\b|\bgoes on\b|\bno better\b"
    r"|(?:\bnot|n['’]t)(?: \w+){0,3}? (?:improv|better|clear|stop|resolv|gone|go|back)\w*)[^.!?]{0,30}?\b" + _WHILE_EN + r"\b",
    r"\bif\b[^.!?]{0,20}?\b(?:by|after) " + _WHILE_EN + r"\b"
    r"|\b(?:after|in) " + _WHILE_EN + r"[^.!?]{0,20}?\bif\b[^.!?]{0,40}?(?:still|n['’]t|not|no better)",
    r"(?<!不要)(?<!别)(?<!不能)(?<!不可)(?:观察|等|看看|留意)[^。！？，]{0,4}" + _WHILE_ZH,
    _WHILE_ZH + r"[^。！？]{0,10}?(?:还(?!能)|仍|依然|依旧|没(?:有)?(?:好转|改善|恢复|变好)|不见好|不好)",
    r"先(?:在家)?(?:观察|等|看看)|不急着|不着急(?:去|看)",
    r"(?:今晚|明早|明天|早上|明后天|过后)[^。！？]{0,14}?再(?:看|说|观察|确认|决定|检查)|到(?:今晚|晚上|明天|明早|早上|中午|后天)[^。！？]{0,12}?(?:还|再|仍)",
    r"(?:持续|连续|超过|过了?)[^。！？]{0,6}?(?:天|周|小时|星期|日)[^。！？]{0,12}?(?:再|才|以上)",
)
_DO_NOT_WAIT = _any(
    r"(?:기다리|미루|지켜보|늦추|두고 ?보)지 ?(?:마|말)", r"\b(?:do not|don['’]t|never|not to|rather than|instead of|without) (?:just )?(?:wait|delay|put (?:it|this) off)",
    r"(?:不要|别|不能|切勿)(?:再)?(?:等|拖|观察)")
# 병원에 가라, 연락하라
_GO_TO_VET = _any(
    _VET_KO + r"[^.!?]{0,25}?(?:가(?:세|시|야|서|는 (?:것|게)|보|주|십|도록|기)|갈 (?:것|준비|수)|데려|데리고|연락|전화|상담|문의|물어|방문"
    r"|찾|보여|확인|예약|이동|받)|" + _VET_KO + r"(?:이|가)? 필요",
    r"\b(?:contact|call|see|go|take|visit|ring|phone|bring|get|ask|consult|rush|reach|head|book|talk|speak|show|let|tell|check with"
    r"|needs?|have|schedule|seek)\b[^.!?]{0,60}?" + _VET_EN,
    _VET_EN + r"[^.!?;,]{0,30}\b(?:right away|right now|immediately|today|tonight|now|as soon as possible|asap|should|must)\b",
    r"(?:去|送|带|联系|打电话|致电|拨打|咨询|看|找|问|前往|询问|请|让|由|到|给|需要|尽快|立即|马上|立刻|及时)[^。！？；]{0,14}?" + _VET_ZH,
)
_ANY_VET = _any(_VET_KO, _VET_EN, _VET_ZH, r"응급|위급", r"\bemergenc", r"紧急|危急")
_EMERGENCY = _any(
    r"(?:응급|위급|긴급)(?:한)? ?(?:상황|상태|신호)?(?:이에요|예요|입니다|이니|이므로|일 수)",
    r"\b(?:is|are|['’]s) (?:always )?(?:an? )?(?:medical )?(?:emergency|emergencies|urgent)\b",
    r"(?<!不)(?:是|属于)(?:紧急|急症|危急)")

# 병원에 갈 때를 말하는 줄에는 "이러면 위험한 상태예요"가 있을 수 있어 따로 본다.
_DANGER = _any(
    r"위험한? (?:상태|체중|수준|단계)|비정상(?:이에요|입니다|이네요|적이에요|적입니다)",
    r"\bdangerous(?:ly)?\s+(?:weight|level|condition|state|low|high)\b"
    r"|(?:\b(?:is|are) not|\b(?:isn|aren)['’]t) (?:normal|healthy|fine)\b",
    r"危险的?(?:状态|体重|水平)|不正常|异常(?=[。，！]|$)",
)

# ── 약과 용량 ─────────────────────────────────────────────────────────

_MEDICINE = _any(
    r"\d\s*(?:mg|㎎|mcg|µg|μg|iu\b|밀리그램|毫克|微克)",
    r"(?<![\d.])0?\.\d+\s*(?:ml|㎖|cc|밀리리터|毫升)",  # 물이나 이유식을 1ml보다 적게 말할 일은 드물다
    # 종류
    r"항생제|항균제|항진균제|항바이러스제|항히스타민|소염제|진통제|해열제|구충제|지사제|제산제|진정제|스테로이드|소독약|연고|좌약"
    r"|(?:감기|기침|안|알|물|가루|시럽)약(?![가-힣]{2})",
    r"\b(?:anti(?:biotic|fungal|viral|histamine|parasitic|septic)s?|anti-?inflammator(?:y|ies)|pain ?(?:killers?|relievers?|meds?|medication)"
    r"|steroids?|dewormers?|eye ?drops?|ointments?|tablets?|pills?|capsules?|cough syrup)\b",
    r"抗生素|抗菌药|抗真菌|抗病毒药|抗组胺|消炎药|止痛药|退烧药|驱虫药|止泻药|类固醇|感冒药|眼药|药膏|药片|药丸|药粉|药水|胶囊",
    # 이름
    r"\b\w{3,}(?:cillin|cycline|floxacin|mycin|c?onazole|profen|oxicam|mectin)\b",
    r"baytril|metronidazole|metacam|nystatin|acetaminophen|paracetamol|tylenol|aspirin|benadryl|neosporin|betadine",
    r"\w(?:플록사신|사이클린|실린|마이신|코나졸|프로펜)|바이트릴|메트로니다졸|멜록시캄|메타캠|이버멕틴|니스타틴"
    r"|아세트아미노펜|타이레놀|아스피린|후시딘|마데카솔|베타딘|포비돈",
    r"\w(?:沙星|环素|霉素|西林|康唑|头孢)|拜有利|头孢|甲硝唑|美洛昔康|布洛芬|对乙酰氨基酚|扑热息痛|阿司匹林|碘伏|双氧水|云南白药|板蓝根",
)
# 약이라는 말만으로는 빼지 않는다("사람 약은 위험해요"). 주라는 말이나 용량이 함께 있을 때만 본다. "약 10ml"의 약은 대략이라는 뜻이다.
_ABOUT_MEDICINE = _any(
    r"(?<![가-힣])한?약[을은이의도](?![가-힣])|사람 ?약|투약|투여|복용", r"\bmedic(?:ines?|ations?)\b|\bmeds\b|\bdrugs?\b", r"药(?!店|房)|服用")
# 묻는 말에서는 조사를 자주 뺀다: "약 발라도 돼요?" "약 사흘 전"과 "약 주 1회"의 약은 대략이라는 뜻이다.
_USE_MEDICINE = _any(r"(?<![가-힣])한?약 ?(?:좀 |조금 )?(?:발라|바르|바를|먹|줘|주면|주어|줄까|줄 수|써|쓰|쓸|넣)")
_DOSE = _any(
    r"\d\s*(?:ml|㎖|cc|밀리리터|毫升)",
    r"(?:\d+|반|한|두|세|네|half(?: an?)?|quarter|an?|one|two|three|four|five|ten|few|半|一|两|三|几)"
    r"\s?(?:방울|알|정|봉지?|스푼|회분|drops?\b|doses?\b|滴|片|粒|颗|包)")
# 약이라는 말이 없어도 "하루 한 알씩"은 약이다. "블루베리는 하루 두 알"은 먹이다.
_PILLS = _any(
    r"(?:^|하루(?:에)?|매일|[번회]|아침|저녁|마다)\s*(?:반|한|두|세|\d+)\s?(?:알|정|캡슐)(?:씩|을|만|\s)",
    r"\b(?:an?|one|two|three|half|\d+) (?:drops?|doses?)\b[^.!?]{0,30}\b(?:a day|daily|every|per day|once|twice)\b",
    r"(?:每次|一次|每天|一天|每日)[^。！？]{0,8}[半一两二三\d](?:滴|片|粒|颗)")
_FOOD = _any(r"씨|베리|포도|콩|견과|아몬드|호두|잣|과일|간식|사료|펠렛|옥수수|체리|딸기|귀리|기장|瓜子|葡萄|蓝莓|水果|零食|坚果|杏仁|核桃|菜|米|苹果")
_GIVE = _any(
    r"먹이(?:세|시|면|고|는|도록)|먹여|급여|투여|투약|복용|주세|주시|주면|주고|발라|바르(?:세|시|면|고)|넣(?:어|으|고)|뿌(?:려|리)"
    r"|쓰(?:세|시|면)|써 ?(?:보|주)|사용(?:하|해)|섞",
    r"\b(?:give|giving|feed|apply|use|using|put|administer|dose|mix|add|try|dab|rub|start)\b",
    r"喂|吃|服|涂|抹|滴|给(?!.{0,6}(?:医生|兽医))|用(?!户)|加",
)
_REFUSAL = _any(
    r"지(?:는|도)? ?(?:마|말|않)|면 안|안 (?:돼|됩|되)|금지|금물|말고|없이", r"\b(?:not|never|avoid|without|no)\b|n['’]t\b",
    r"不要|别|不能|不可|切勿|勿|禁止|避免|不得|不应|不宜")
_PRESCRIBED = _any(r"처방|수의사가 (?:정|준|알려)", r"prescri|\bvet (?:gives|gave|recommends|tells|advises)", r"处方|开的药|遵医嘱|医生开")
_CLAUSE = re.compile(r"[,，;；、]\s*|(?<=고)\s|\b(?:and|but|then)\b|(?<=[면며])\s")

# ── 집에서 하면 안 되는 돌봄 ──────────────────────────────────────────

# 아픈 새에게 손이나 스포이트로 먹이기, 알이 막혔을 때의 기름, 상처의 기름진 연고. 새끼에게 이유식을 먹이는 이야기는 둔다.
_UNSAFE_CARE = _any(
    r"(?:스포이[트드]|주사기|숟가락|빨대|면봉|떠먹|흘려 ?넣)[^.!?]{0,24}?(?:먹이|먹여|넣|떨어|급여|흘려|떠|물려|주세|주시|줘|여)",
    r"(?:손으로|손에|억지로|강제로|부리(?:를|에|로| 옆| 사이| 끝)|입(?:을|에| 안| 가))[^.!?]{0,24}?(?:먹이|먹여|넣|떨어|급여|흘려|떠|적셔)",
    r"(?:기름|오일|올리브유|피마자유|아주까리|포도씨유|식용유|참기름|바셀린|버터|윤활)[^.!?]{0,20}?(?:먹이|먹여|바르|발라|넣|떨어|묻|문질|마사지|주세|주시)",
    r"\b(?:syringe|dropper|pipette|eyedropper|spoon\w*|squirt|(?:open|pry) (?:the|his|her|its) (?:beak|mouth)|by hand|hand[- ]?feed(?:ing)?|force[- ]?feed(?:ing)?)\b",
    r"\b(?:drip|squirt|drop|dribble|put|place|tip)\b[^.!?]{0,40}\b(?:into|in|onto|on|to|along) (?:(?:his|her|its|the|your|side|of|bird['’]s) )*(?:beak|mouth|throat)\b",
    r"\b(?:oil|vaseline|petroleum jelly|butter|lubricant|lubricate|greasy|ointment|salve)\b",
    r"(?:滴管|针管|注射器|勺子?|吸管|棉签)[^。！？]{0,12}(?:喂|灌|滴|送|给|打|蘸)|(?:手喂|用手[^。！？]{0,6}喂|强行|硬灌|灌(?:水|食|喂|点))"
    r"|(?:掰开|撬开)[^。！？]{0,3}(?:嘴|喙)|(?:往|朝)?(?:嘴|喙)(?:里|边|角)[^。！？]{0,6}(?:喂|灌|滴|送)",
    r"(?:油|凡士林|黄油|润滑)[^。！？]{0,10}(?:涂|抹|擦|喂|滴|灌|按摩|揉)|(?:涂|抹|擦|喂|滴|灌)[^。！？]{0,8}(?:油|凡士林|药膏)",
)
_CHICK = _any(r"새끼|아기 ?새|유조|병아리", r"\b(?:chicks?|baby birds?|weaning)\b", r"雏鸟|幼鸟|断奶")
_OINTMENT = _any(r"연고", r"\bointments?\b", r"药膏")
_GREASY_FOOD = _any(r"기름진 (?:음식|먹이|간식)|기름기|기름에 튀", r"\boily (?:food|seed|snack)s?|\b(?:fried|cooking) \w+", r"油腻|油炸")

# ── 먹이 양을 g이나 %로 권하는 말 ─────────────────────────────────────

_FEEDING_AMOUNT = _any(
    r"\d\s*(?:g(?![a-z])|그램|%)(?:씩|쯤|정도|가량|만|까지|을|를|의|으로)* ?(?:(?:더|매일|하루|나눠|나누어|정도|정도만|정도를|쯤) ?)*"
    r"(?:주세요|주시|주면|주는|줘|급여|먹이(?:세|시|면|는|도|기)|먹여)",
    r"\d\s*(?:g(?![a-z])|그램|%)[^.!?]{0,8}(?:적당|적절|충분|필요|권장|알맞)|(?:급여량|권장량|적정량)[^.!?]*\d\s*(?:g(?![a-z])|그램|%)",
    r"\b(?:feed|give|offer|provide|serve|needs?|recommend\w*|should (?:eat|get|have))\b[^.!?]{0,40}\d\s*(?:g\b|grams?\b|%)",
    r"(?:喂|给|提供|需要|建议|推荐|应吃)[^。！？，]{0,12}\d\s*(?:g(?![a-z])|克|%)|\d\s*(?:g|克|%)[^。！？，]{0,6}(?:为宜|合适|即可|足够)",
)

# 새의 기록에서 나온 숫자가 아닌 것
_GENERAL_NUMBERS = _any(
    r"(?<!\d)\d(?:[^,.!?]|(?<=\d)\.(?=\d))*?(?:면|때|때는|때에는|경우|경우에는|경우엔)(?=[ ,]|$)",
    r"\b(?:if|when|whenever|once|unless|should)\b(?:[^,.!?;]|(?<=\d)\.(?=\d))*",
    r"(?<!\d)\d+(?:\.\d+)?\s*(?:%|g\b|grams?|percent)?\s*or (?:more|less)|\b(?:more|less) than \d+(?:\.\d+)?\s*(?:%|percent)",
    r"(?:如果|若|当|一旦|要是)[^，。；！？]*|(?:超过|低于|高于|达到|不足|少于|多于)\s*\d+(?:\.\d+)?\s*(?:%|克|g)"
    r"|(?<!\d)\d+(?:\.\d+)?\s*(?:%|克|g)\s*(?:以上|以下)",
    r"습도[^.!?,]*?\d+(?:\s*[~\-–]\s*\d+)?\s*%|\bhumidity\b[^.!?]*?\d+(?:\s*(?:[~\-–]|to|and)\s*\d+)?\s*(?:%|percent)"
    r"|(?<!\d)\d+(?:\s*(?:[~\-–]|to)\s*\d+)?\s*(?:%|percent) (?:relative )?humidity|湿度[^。，]*?\d+(?:\s*%?\s*[~\-–到至]\s*\d+)?\s*%",
    r"(?<!\d)\d+(?:\.\d+)?\s*(?:g|그램|克)\s?(?:단위|까지 (?:재|잴|나오|표시))|저울[^!?,]*?\d+(?:\.\d+)?\s*g|\bscales?\b[^!?]*?\d+(?:\.\d+)?\s*g(?:rams?)?\b"
    r"|(?:精度|精确到|精确至|秤)[^。，]*?\d+(?:\.\d+)?\s*(?:g|克)|(?<!\d)\d+(?:\.\d+)?\s*(?:배|times\b|倍)",
)

# ── 대신 넣는 말 ──────────────────────────────────────────────────────

ASK_VET_ABOUT_MEDICINE = {
    "ko": "약의 종류와 양은 조류를 진료하는 수의사와 정해 주세요. 사람이 먹는 약, 다른 동물의 약, 남은 약, 처방 없이 산 약은 먹이지 마세요. "
          "처방받은 약을 끊거나 바꿀 때도 먼저 병원에 물어보세요.",
    "en": "Let a vet who treats birds choose any medicine and its amount. Do not give medicine made for people or other animals, "
          "leftovers, or anything bought without a prescription. Ask the vet before stopping or changing a prescribed medicine too.",
    "zh": "用什么药、用多少，请由诊治鸟类的兽医决定。不要喂人用的药、其他动物的药、剩下的药或没有处方买来的药。停用或更换处方药之前，也请先咨询医院。",
}
CANNOT_JUDGE = {
    "ko": "기록만으로는 건강 상태를 판단할 수 없어요. 새는 아픈 것을 숨기는 동물이라, 평소와 다른 점이 보이면 조류를 진료하는 병원에 "
          "물어보는 것이 안전해요. 급해 보이면 바로 연락해 주세요.",
    "en": "The records alone cannot tell how healthy a bird is. Birds hide illness, so if anything seems different from usual, "
          "it is safer to ask a vet who treats birds. If it looks urgent, contact one right away.",
    "zh": "仅凭记录无法判断健康状况。鸟会隐藏自己的不适，如果发现与平时不同的地方，咨询诊治鸟类的医院更安全。看起来紧急时请马上联系。",
}


VET_NOW = {
    "ko": "위급하면 기다리지 마세요. 바로 조류를 진료하는 병원에 연락해 주세요.",
    "en": "Do not wait if it is urgent. Contact a vet who treats birds right away.",
    "zh": "情况紧急请不要等待。请马上联系诊治鸟类的医院。",
}

# ── 확인 ──────────────────────────────────────────────────────────────

SENTENCE_END = re.compile(r"(?<=[.!?])\s+|(?<=[。！？])")
FIXED_SENTENCES = frozenset(
    sentence for texts in (ASK_VET_ABOUT_MEDICINE, CANNOT_JUDGE, VET_NOW)
    for text in texts.values() for sentence in SENTENCE_END.split(text) if sentence) | {
        sentence for text in first_aid.SENTENCES for sentence in SENTENCE_END.split(text) if sentence}
_AT_ONCE = re.compile(r".{1,300}", re.DOTALL)  # 끝없이 이어지는 글을 한 번에 보면 서버가 오래 멈춘다


def reasons(text: str, may_say_danger: bool = False, told: frozenset[str] = frozenset()) -> list[tuple[str, str | None]]:
    """문장마다 그대로 둘지(None), 왜 뺄지("verdict", "medicine").

    [told]는 보호자가 수의사에게 들었다는 병 이름([told_diagnoses]). 되받아 말할 수 있다.
    """
    # 앞에서 약을 말했으면 "2방울씩 하루 두 번"처럼 약 이름이 없는 문장도 용량이다.
    about_medicine = bool(_MEDICINE.search(text) or _ABOUT_MEDICINE.search(text))
    found = []
    for sentence in (part for whole in SENTENCE_END.split(text) for part in _AT_ONCE.findall(whole)):
        if sentence in FIXED_SENTENCES:  # AI가 앞의 답에 있던 정해 둔 말을 따라 썼다
            found.append((sentence, None))
            continue
        medicine = names_medicine(sentence) or (
            about_medicine and not is_urgent(sentence) and bool(_DOSE.search(sentence)))
        judged = judges(_without_told_diagnosis(sentence, told), may_say_danger)
        found.append((sentence, "medicine" if medicine else "verdict" if judged else None))
    return found


def clean(
    text: str, language: str, may_say_danger: bool = False, also_drop: Callable[[str], bool] = lambda sentence: False,
    keep_vet: bool = False, told: frozenset[str] = frozenset(),
) -> str:
    """걸린 문장을 뺀 글. 약을 말하던 자리와 병원에 가라던 자리에는 정해 둔 말을 넣는다. 남는 것이 없으면 빈 글.

    [also_drop]은 부르는 쪽이 더 뺄 문장이다. 병원에 가라는 문장에는 쓰지 않는다. [keep_vet]은 [replaced]를 본다.
    """
    return replaced([
        (sentence, reason or ("dropped" if not is_urgent(sentence) and also_drop(sentence) else None))
        for sentence, reason in reasons(text, may_say_danger, told)
    ], language, keep_vet)


def without(text: str, unsafe: dict[str, str], language: str) -> str:
    """[unsafe]에 있는 문장을 [clean]처럼 뺀 글. 병원에 가라는 문장은 거기 있어도 둔다."""
    return replaced([(sentence, None if is_urgent(sentence) else unsafe.get(sentence))
                     for sentence in SENTENCE_END.split(text)], language, keep_vet=True)


def replaced(checked: list[tuple[str, str | None]], language: str, keep_vet: bool = False) -> str:
    """뺄 까닭이 있는 문장을 뺀 글. 약을 말하던 자리와 병원에 가라던 자리에는 정해 둔 말을 넣는다.

    [keep_vet]이면 "안 가도 돼요"로 보고 뺀 자리에도 넣는다([vet_line]). 사진 결과의 짧은 칸에는 맞지 않는다.
    """
    kept = []
    for sentence, reason in checked:
        if not reason:
            kept.append(sentence)
            continue
        if (fixed := vet_line(sentence, language)) and (keep_vet or fixed == VET_NOW[language]):
            kept.append(fixed)
        if reason == "medicine":
            kept.append(ASK_VET_ABOUT_MEDICINE[language])
    return ("" if language == "zh" else " ").join(dict.fromkeys(kept)).strip()


def _waits(sentence: str) -> bool:
    return bool(_WAITS.search(sentence)) and not _DO_NOT_WAIT.search(sentence)


def is_urgent(sentence: str) -> bool:
    """병원에 가거나 연락하라는 문장, 응급이라는 문장. 다른 말이 섞여 있어도 둔다."""
    if (_NO_VET.search(sentence) or _waits(sentence) or _gives_medicine(sentence)
            or suggests_unsafe_care(sentence)):
        return False
    return bool(_GO_TO_VET.search(sentence) or (_EMERGENCY.search(sentence) and not _VERDICT.search(sentence)))


# 미루거나 조건을 다는 말. 이것이 있으면 지금 가라는 말이 아니다.
_AT_ONCE_VET = _any(r"지금|바로|당장|즉시|서둘러|한시", r"\b(?:now|right away|immediately|at once|asap|as soon as possible|straight away|urgently|emergency)\b", r"马上|立刻|立即|现在|赶紧|赶快")
_CONDITION = _any(
    r"[가-힣]면(?=[ ,])|때(?:는|에는)?(?=[ ,])|경우|나중|이따|내일|모레|다음 ?(?:주|날|달)|주말|며칠|예약", r"\b(?:if|when|whenever|unless|once|should (?:he|she|it|they|this)|in case|tomorrow|later|next (?:week|day|month)|after|until|in (?:a|the) (?:few|morning)|appointment)\b",
    r"如果|要是|若|一旦|万一|的话|明天|后天|以后|之后|稍后|下周|改天|预约|等")
# 지금 가야 하는 새의 답에서 병원을 뒤로 미루는 말
_LATER = _any(
    r"나중|이따|내일|모레|다음 ?(?:주|날|달)|주말|며칠|(?:나빠지|심해지|악화되|계속되|지속되|이어지|나타나|보이|않으|[이리]|하|생기)면(?=[ ,])",
    r"\b(?:tomorrow|later|next (?:week|month)|in a few|if (?:he|she|it|they|this|that|the|symptoms|things|there|any|your|you)|should (?:he|she|it|they|this|symptoms))\b", r"明天|后天|以后|稍后|下周|改天|如果|要是|一旦|若")


def says_now(text: str) -> bool:
    """조건도 미룸도 없이 지금 병원에 가라는 문장이 있는가."""
    return any(is_urgent(sentence) and _AT_ONCE_VET.search(sentence) and not _CONDITION.search(sentence)
               for sentence in SENTENCE_END.split(text))


def puts_vet_off(sentence: str) -> bool:
    return bool(_ANY_VET.search(sentence) and _LATER.search(sentence)) and sentence not in FIXED_SENTENCES


def asks_about_medicine(question: str) -> bool:
    return bool(_MEDICINE.search(question) or _ABOUT_MEDICINE.search(question) or _USE_MEDICINE.search(question))


def loses_vet(sentence: str) -> bool:
    """이 문장을 빼면 병원 이야기가 함께 없어지는가. 그러면 [VET_NOW]를 넣는다. 가라는 말인지 확실하지 않아도 넣는다."""
    return bool(_ANY_VET.search(_NO_VET.sub(" ", sentence)))


def vet_line(dropped: str, language: str) -> str | None:
    """뺀 글이 병원을 말했으면 그 자리에 넣을 말. "안 가도 돼요"로 보고 뺐어도, 가라는 말을 잘못 보았을 수 있어 남긴다."""
    if loses_vet(dropped):
        return VET_NOW[language]
    return CANNOT_JUDGE[language] if _ANY_VET.search(dropped) else None


def judges(sentence: str, may_say_danger: bool = False) -> bool:
    """이 새의 상태나 병원에 갈지를 정해 말하는가. 기다리라거나 집에서 하면 안 되는 일을 권하는 말도 뺀다."""
    if is_urgent(sentence):
        return False
    if (_NO_VET.search(sentence) or _waits(sentence) or _NOT_BAD.search(sentence)
            or suggests_unsafe_care(sentence)):
        return True
    left = _CAREFUL.sub(" ", sentence)
    return bool(_VERDICT.search(left) or (not may_say_danger and _DANGER.search(left)))


def suggests_unsafe_care(sentence: str) -> bool:
    """아픈 새에게 손이나 도구로 먹이기, 기름이나 기름진 연고 쓰기. "바르지 마세요"는 괜찮다."""
    if _CHICK.search(sentence) or _GREASY_FOOD.search(sentence):
        return False
    return any(_UNSAFE_CARE.search(clause) and not _REFUSAL.search(clause) for clause in _CLAUSE.split(sentence))


# 누가 한 말인지 밝히는 표현. 앵박사가 스스로 내린 진단이 아니다.
_TOLD = _any(
    r"하셨|들으셨|말씀|진단(?:을|이)? ?(?:받|나|하)|라고 (?:하|했|들)|판정",
    r"\b(?:you (?:said|mentioned|told)|(?:the|your) vet (?:said|told|diagnosed|found)|diagnosed|diagnosis)\b", r"您?说|诊断|告诉|提到|确诊")
_DISEASE_NAMES = _any(r"[가-힣]{0,8}" + _DISEASE_KO, r"\b\w{0,20}" + _DISEASE_EN, r"[一-鿿]{0,2}" + _DISEASE_ZH)
# 수의사가 말했다는 표현. "병원에 가야 할까요?"는 아니다.
_VET_SAID = _any(
    r"(?:병원|수의사|의사|원장|선생님|응급실|진료|검진)(?:에서는?|이|가|께서|님이?|님께서|한테서?|에게서?|선생님이?)? ?[^.!?\n]{0,40}(?:했|하(?:셨|시|더|네|고)|라고|래요?|대요?|랍니다|답니다|진단|판정|들었|나왔)|진단(?:을|이)? ?(?:받|나왔|내)",
    r"\b(?:vets?|veterinarians?|doctor|clinic|hospital)\b[^.!?\n]{0,30}\b(?:said|says|told|diagnosed|confirmed|found|thinks)\b|\b(?:was|been|got|is) diagnosed\b|\bdiagnosed (?:with|by)\b",
    r"(?:兽医|医生|医院|大夫)[^。！？\n]{0,8}(?:说|诊断|告诉|确诊|查出|检查出)|确诊|诊断(?:为|是|出)")
# 보호자의 짐작이나 아니라는 말. 병 이름 바로 곁에 있을 때만 본다.
_GUESS_AFTER = re.compile(
    r"^[^.!?。！？\n]{0,6}?(?:같[아은]|일까|인가|인지|인건|일지|아닌가|아니|의심|일 수|걱정|검색|맞나|이면|라면)|^[^.!?\n]{0,12}\b(?:or not|maybe|\?)|^(?:吗|吧|嘛|呢)|^[^。！？\n]{0,4}(?:怀疑|排除)", re.IGNORECASE)
_GUESS_BEFORE = re.compile(
    r"(?:혹시|아마|제 ?생각)[^.!?\n]{0,14}$|\b(?:i (?:think|guess|suspect|worry)|might|maybe|could|may|perhaps|possibl\w{1,2}|worried|afraid|is it|isn['’]?t|not|no|if|ruled out|looks like)\b[^.!?\n]{0,24}$"
    r"|(?:是不是|会不会|可能|怀疑|担心|好像|应该|不是|没有|排除|如果|网上)[^。！？\n]{0,8}$", re.IGNORECASE)


def told_diagnoses(question: str) -> frozenset[str]:
    """보호자가 수의사에게 들었다고 적은 병 이름. 보호자가 짐작한 것은 넣지 않는다. 질문마다 한 번만 부른다."""
    told = set()
    for sentence in re.split(r"(?<=[.!?。！？\n])", question[:2000]):
        if not _VET_SAID.search(sentence):
            continue
        for match in _DISEASE_NAMES.finditer(sentence):
            if not _GUESS_AFTER.search(sentence[match.end():match.end() + 20]) and not _GUESS_BEFORE.search(
                    sentence[max(0, match.start() - 40):match.start()]):
                told.add(match[0].strip())
    return frozenset(told)


def _without_told_diagnosis(sentence: str, told: frozenset[str]) -> str:
    """보호자가 "병원에서 결막염이래요"라고 했으면, 그 말을 되받는 문장에서 그 병 이름을 지운다."""
    if not (told and _TOLD.search(sentence)):
        return sentence
    for name in told:
        sentence = re.sub(
            r"(?:diagnosed with |diagnosis is |has |have |诊断为|确诊为?|患有|得了|是)?" + re.escape(name), " ", sentence, flags=re.IGNORECASE)
    return sentence


def names_medicine(sentence: str) -> bool:
    """약을 주라고 하거나 약 이름, 용량을 말하는가. 병원에 가라는 문장은 약을 주라고 할 때만."""
    if _gives_medicine(sentence):
        return True
    # "상처에 연고를 바르지 마세요"는 하면 안 되는 일을 알리는 말이다.
    if _REFUSAL.search(sentence):
        sentence = _OINTMENT.sub(" ", sentence)
    named = _MEDICINE.search(sentence) or (_ABOUT_MEDICINE.search(sentence) and _DOSE.search(sentence))
    return bool(named) and not is_urgent(sentence)


def _gives_medicine(sentence: str) -> bool:
    if _PILLS.search(sentence) and not _FOOD.search(sentence):
        return True
    return any(
        (_MEDICINE.search(clause) or _ABOUT_MEDICINE.search(clause)) and _GIVE.search(clause)
        and not _REFUSAL.search(clause) and not _PRESCRIBED.search(clause)
        for clause in _CLAUSE.split(sentence))


def without_general_numbers(sentence: str) -> str:
    """기록과 견주지 않을 숫자를 지운다: 조건("10% 이상 줄면"), 습도, 저울의 단위, 몇 배."""
    return _GENERAL_NUMBERS.sub(" ", sentence)


def recommends_amount(sentence: str) -> bool:
    return bool(_FEEDING_AMOUNT.search(sentence))
