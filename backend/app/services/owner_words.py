"""보호자가 쓴 글에서 지금 병원에 가야 하는 증상을 낱말로 알아듣는다. AI를 부르지 않는다.

AI가 놓쳐도 병원에 연락하라는 말이 나가고, 하면 안 되는 응급 안내(따뜻하게, 먹이를 가까이)가 나가지 않게 하는
안전망이다. 증상과 단계는 judgment_signs의 표에 있고 여기에는 그 증상을 말하는 낱말만 있다. 판단 카드에는 쓰지 않는다.

모르면 급한 쪽으로 듣는다. 증상이 없다고 보는 것은 같은 동사에 붙은 부정("피는 안 나요")이나, 새가 아닌 것이 주어인
말("장난감이 떨어졌어요")이 있을 때뿐이고, 그 증상에만 쓴다. 다른 증상을 말하는 부분은 건드리지 않는다.
일상에서도 흔히 쓰는 말([_MAYBE])은 일상의 이야기라는 표시가 같은 문장에 없을 때만 센다.
처음 보는 글에서 얼마나 틀리는지는 test_judgment_signs에 적혀 있다.

글의 길이만큼만 걸려야 하므로 되풀이({0,14}, \\S{1,12})에는 모두 끝이 있다.
"""
import re

from app.services.judgment_signs import AGAIN, HOT

_MAX_LENGTH = 2000  # 질문의 최대 길이. 출시된 앱이 보내는 지난 대화에는 제한이 없다


def _any(*patterns: str) -> re.Pattern:
    return re.compile("|".join(patterns), re.IGNORECASE)


_W = r"(?:\S{1,12} )"  # 낱말 하나
_NT = r"(?:n['’]?t|not|never|cannot|can ?not|unable to|refus\w{1,4}|stopped|no longer|quit)"

_POISONS_KO = (r"(?:초콜릿|초콜렛|아보카도|(?<![가-힣])술|맥주|소주|와인|담배|꽁초|양파|마늘|커피|카페인|살충제|농약|쥐약|락스|세제|소독제|소독약|페인트|(?<![가-힣])납|건전지|배터리"
               r"|나프탈렌|방향제|본드|접착제|사람 ?약|타이레놀|진통제|화분|잎사귀|소금|니켈|구리|동전)")
_POISONS_EN = (r"(?:chocolate|avocado|alcohol|beer|wine|cigarettes?|tobacco|onions?|garlic|coffee|caffeine|insecticide|pesticide|bug spray"
               r"|bleach|detergent|disinfectant|cleaner|paint|lead(?! to)|zinc|batter(?:y|ies)|glue|poison\w{0,5}|toxic|harmful|tylenol|advil|ibuprofen|pills?|house ?plants?|lily|lilies|salt"
               r"|antifreeze|rubber|plastic|string|thread|beads?|foil|curtain weight|magnet)")
_POISONS_ZH = (r"(?:巧克力|牛油果|鳄梨|酒|烟头|香烟|烟草|洋葱|大蒜|咖啡|杀虫剂|农药|老鼠药|漂白|洗洁精|消毒液|消毒水|油漆|电池|胶水|毒|人(?:吃|用)的药|止痛药|盆栽|绿萝|盐"
               r"|塑料|橡皮|线头|硬币|樟脑)")
_FUMES_KO = r"(?:연기|가스|매연|유독|독성|테프론|테플론|코팅|살충제|락스|탈취제|향수|모기향|향초|페인트|헤어 ?스프레이)"
_FUMES_EN = (r"(?:fumes?|smoke|teflon|non-?stick|ptfe|gas(?: leak)?|aerosol|hair ?spray|air freshener|febreze|bug spray|cleaner|bleach|perfume|paint|candle"
             r"|incense|insecticide|pan|pot|skillet|air ?fryer|oven|toxic \w{1,10})")
_FUMES_ZH = r"(?:油烟|浓烟|烟雾|煤气|不粘锅|不沾锅|特氟龙|发胶|喷雾|香薰|蚊香|甲醛|二手烟|杀虫剂|消毒水|香水|油漆|清洁剂|锅)"

_ANIMAL_EN = (r"(?:cats?|dogs?|kitten|puppy|kitty|ferret|rat|hawk|snake|other bird|terrier|husky|retriever|shepherd|poodle|bulldog|labrador|beagle|chihuahua"
              r"|dachshund|corgi|spaniel|tabby|siamese)")
_ANIMAL_KO = (r"(?:고양이|냥이|(?<![가-힣\d])(?<!한 )(?<!두 )(?<!세 )(?<!네 )(?<!몇 )(?<!러 )(?<!섯 )개(?=한테|에게|가|랑)|강아지|멍멍이|댕댕이|(?<![가-힣])쥐|햄스터|페럿|다른 ?새|족제비"
              r"|말티즈|푸들|리트리버|진돗개|시바견|치와와|포메|비숑|코숏)")
_ANIMAL_ZH = r"(?:猫|狗|老鼠|仓鼠|雪貂|别的鸟|另一只|泰迪|哈士奇|柯基|金毛|布偶|橘座|拉布拉多|边牧|博美)"

_EYE_KO = r"(?<![가-힣])눈(?:알|동자|꺼풀|두덩)?"
_VENT_KO = r"(?:항문|총배설강|똥꼬|응꼬|엉덩이|배설강|꽁무니|꼬리 ?밑|꼬리 ?아래)"
_VENT_EN = r"(?:vent(?! cover)|cloaca|butt|bum|rear end|back end|backside|bottom of (?:his|her|the) (?:tail|body)|under (?:his|her|the|its) tail|behind(?= [.,!]|[.,!]|$))"
_VENT_ZH = r"(?:泄殖腔|肛门|屁股|屁屁|排泄口|尾巴下面)"
_POOP_KO = r"(?:(?<![가-힣])변(?![화경명비덕함신하])|대변|(?<![가-힣])똥|응가|배설물|응아)"
_POOP_EN = r"\b(?:poo\w{0,4}|droppings?|stools?|feces|faeces)\b"
_POOP_ZH = r"(?:便便|大便|粪便|屎|粑粑|排泄物|拉(?:出来)?的|(?<![方顺随不])便(?!宜|利|捷|秘|是|会|能))"
_EGG_KO = r"(?<![가-힣])알(?:[을이은는도만]|(?= ))"

# 이 말이 있으면 센다.
_WORDS = {
    "breathing": _any(
        rf"숨[을이도은는]? ?{_W}{{0,2}}?(?:못 ?쉬|안 ?쉬|가쁘|가빠|가쁜|헐떡|차[하 ]|차요|거칠|거친|힘들|몰아|막히|막혀|멎|멈)",
        rf"숨[을이도은는]? ?{_W}{{0,1}}?(?:편하|편안하|고르|쉬)지 ?{_W}{{0,1}}?(?:않|못)",
        r"숨 ?쉬(?:는|기|질|지)[^.!?]{0,14}(?:힘들|힘든|어려|이상|거칠|거친|버거|못|않|불편|가빠|빨라)", r"숨 ?소리[^.!?]{0,12}(?:거칠|거친|이상|쌕|그르|들려|들리|나요|커|크)",
        r"숨[을이]? ?(?:쉴|쉬(?:는|면)) ?(?:때|데|서)?[^.!?]{0,16}(?:꼬리|소리|까딱|들썩|벌리|벌려)",
        r"호흡[^.!?]{0,10}(?:곤란|가빠|가쁘|빠르|빨라|힘들|거칠|이상|불규칙|없|안|멈|멎)", r"쌕쌕|쌔액|그르렁|그렁그렁|헐떡|헥헥|켁켁|개구 ?호흡|꼬리[^.!?]{0,20}(?:까딱|위아래|들썩)",
        r"\b(?:hard|struggl\w{1,4}|trouble|difficult\w{0,2}|can['’]?t|cannot|labou?red|gasp\w{0,3}|heav(?:y|ily))[^.!?]{0,14}\bbreath(?!able)\w{0,4}",
        r"\bbreath(?!able)\w{0,4}[^.!?]{0,24}(?:\bhard|heav|\bfast|weird|funny|loud|trouble|labou?red|difficult|open|rapid|nois|shallow|click|strange|quick)",
        r"(?:n['’]?t|\bnot|\bstopped|\bno longer|\bbarely|\bhardly) (?:really |even |properly )?breath(?!able)\w{0,4}",
        r"\b(?:gasp|wheez|pant)(?:s|ed|ing|es|e)?\b|\btail[^.!?]{0,10}\b(?:bob|pump|flick)\w{0,4}|\b(?:out|short) of (?:breath|air)|\bchest\b[^.!?]{0,14}heav\w{1,3}"
        r"|\b(?:clicking|whistling|rasp\w{1,4}|crackling)\b[^.!?]{0,30}(?:breath|inhal|exhal)\w{0,4}",
        r"呼吸[^。！？]{0,14}(?:困难|急|快|费力|吃力|重|声|音|不畅|不过来|不了|怪|奇怪|又急|响|停)", r"(?:没(?:有)?(?:了)?|不|停止(?:了)?)(?:会|再|怎么)?呼吸(?!道)",
        r"喘|上不来气|尾巴[^。！？]{0,8}(?:一翘|上下|一点一点|一抖|一上一下)|憋气|呼噜呼噜|呼哧"),
    "bleeding": _any(
        r"빨간 ?(?:게|것이|물)[^.!?]{0,12}(?:떨어|흐르|나와|묻)",
        rf"(?<![가-힣])피(?:[가도는를]|(?= )) ?{_W}{{0,2}}?(?:나(?!지|무)|났|난 |흐르|흘|흥건|멎|멈|안 ?(?:멈|멎)|뚝|떨어|묻|맺|철철|비쳐|비치|보여(?!주))",
        r"출혈|지혈|피투성이|핏자국|핏방울|피범벅",
        r"\b(?:still|keeps|kept) dripping\b|\bred all over\b", r"\bble(?:ed(?:s|ing)?|d)\b|\bblood\b(?![- ]?(?:red|feathers?|tests?|work|line|panel|sample|type))",
        r"\b(?:broke\w{0,2}|snapped|damaged|ripped)\b[^.!?]{0,16}blood feather",
        r"红色的?(?:东西|液体)[^。！？]{0,6}(?:滴|流)", r"流血|出血|(?:有|是|全是|都是|滴|冒|渗|出了?点?|止不?住|没止住?)血(?!缘|统|羽|常规|检|压|型)|血[^。！？]{0,10}又(?:流|出|冒|渗)|血(?:止不住|没|流|一直|不停|又|停)|止血|淌血"),
    "seizure": _any(
        rf"옆으로 ?{_W}{{0,1}}?(?:누워|쓰러|넘어)|멍(?:해|하|한)(?!멍)|(?:불러도|건드려도)[^.!?]{{0,12}}(?:가만|안 ?움직|그대로|꼼짝)|만져도[^.!?]{{0,12}}(?:안 ?움직|꼼짝|반응)",
        rf"발작|경련|경기를 ?(?:해|하|일으|했)|기절|실신|의식[이을도]? ?{_W}{{0,1}}?(?:없|잃|흐|못)|쓰러(?:졌|져|진|지)|축 ?(?:늘어|처져서 안)|(?:반응|미동)[이도을]? ?{_W}{{0,1}}?없"
        rf"|몸을? ?(?:부들부들|뒤틀)|부들부들|눈[이을]? ?뒤집|(?:안|못) ?(?:깨어|일어나)",
        r"\b(?:lying|laying|lies|laid out|found|flat|rolled|flipped|flopped)\b[^.!?]{0,24}\bon (?:his|her|its|their) (?:side|back)\b",
        r"\b(?:shaking uncontrollably|out cold|not waking)\b|\b(?:tap|poke|touch|nudge)\w{0,3}[^.!?]{0,14}\bnothing\b",
        r"\b(?:seizure\w{0,2}|seizing|seized up|convuls\w{1,5}|collaps\w{1,4}|unconscious|unresponsive|faint(?:ed|ing)|passed out|twitching|limp|lifeless)\b|keeled over"
        r"|\b(?:having|had|has|have|took|into) (?:a |some |another )?(?:(?!good|better|right|snug|tight|perfect|nice)\w{1,10} )?fits?\b(?! (?:for|in|into|through))",
        rf"\b(?:not|n['’]?t|stopped|won['’]?t) (?:respond\w{{0,3}}|react\w{{0,3}}|mov(?:e|ing)|wak(?:e|ing))\b",
        r"抽抽|一抽一抽|抽了(?:好)?几下|全身[^。！？]{0,4}抽|侧躺|四脚朝天|翻白眼|(?:碰|叫|推|喊)它?[^。！？]{0,6}(?:不动|没动静|不理|不醒)|昏过去|晕过去",
        r"抽搐|抽筋|痉挛|癫痫|晕倒|昏迷|昏倒|倒下(?!来的?水)|倒在(?:笼|地|底|那|里面|窝)|瘫(?:软|倒)|软趴趴|(?:没(?:有)?|无)(?:了)?(?:任何|什么)?反应|叫不醒|不省人事|僵(?:硬|直)"),
    "balance": _any(
        rf"(?:균형|중심)[을이도]? ?{_W}{{0,2}}?(?:못|잃|안 ?(?:잡|맞)|이상|힘들|어려|무너)|비틀|휘청|어지러|(?:고개|머리|목)[가를이도]? ?{_W}{{0,2}}?(?:돌아가|돌아간|돌아갔|꺾|비스듬|삐딱|꼬여|꼬였)|사경|뱅글뱅글",
        r"\b(?:los\w{1,3}|lost|off|no|poor|can['’]?t|cannot|n['’]?t|trouble|bad|problems? with) (?:\w{1,10} ){0,2}balanc\w{1,3}\b(?! \w{0,10} ?(?:diet|meal|food|nutri))|\b(?:unbalanced|off[- ]balance)\b(?! (?:diet|meal))",
        r"\b(?:stagger\w{0,3}|dizzy|unsteady|tipping over|walking in circles)\b|\bstumbl\w{1,3}\b(?! (?:up)?on| across)|\b(?:head|neck)\b[^.!?]{0,16}(?:twist|crooked|upside|stuck to)|\btwisted neck\b",
        r"失去平衡|平衡[^。！？]{0,3}(?:不|失|差)|(?:掌握|保持)不(?:了|好|住)平衡|站不稳|东倒西歪|(?:头|脖子|脑袋)[^。！？]{0,8}(?:扭着|正不过来|转不回|拧着)|斜颈"),
    "on_floor": _any(
        rf"(?:바닥|밑바닥|구석)(?:에만?|에서만?)? ?{_W}{{0,2}}?(?:앉|내려(?:와|가) ?{_W}{{0,1}}?있|웅크|엎드|누워|누웠|붙어|안 ?올라|못 ?올라)|(?:바닥|구석)에서?만 ?{_W}{{0,1}}?있"
        r"|바닥에 (?:계속|가만히|종일|하루 ?종일)[^.!?]{0,6}있",
        r"(?:횃대|홰)[^.!?]{0,20}못 ?(?:버티|앉|잡)|(?:밑|아래)(?:으로|에만?|에서만?)[^.!?]{0,8}(?:내려와 ?있|웅크|앉아)",
        rf"(?:횃대|(?<![가-힣])홰|나뭇가지|(?<![가-힣])봉)(?:에|를|에도) ?{_W}{{0,2}}?못 ?(?:앉|올라|잡|서 ?있)|(?:횃대|홰|(?<![가-힣])봉)에서 ?{_W}{{0,2}}?(?:떨어|미끄러)|주저앉",
        r"\b(?:sit|sits|sat|sitting|lying|lies|huddl\w{1,3}|hunch\w{1,3}|crouch\w{1,3}|stay|stays|staying|stayed|slump\w{1,3}|sleeps?|sleeping|slept|spend\w{0,3}|spent|stuck|remains?|won['’]?t leave)\b[^.!?]{0,30}"
        r"\b(?:floor|bottom|grate|ground|cage paper)\b",
        r"\b(?:he|she|it|bird|he['’]?s|she['’]?s|it['’]?s|been|is|was)\b(?: (?:is|has|been|just|always|still|now|down)){0,3} (?:on|at|down on) the (?:cage )?(?:floor|bottom)\b",
        r"(?:\bcan['’]?t|\bcannot|\bwon['’]?t|\bunable to|\bcouldn['’]?t|\bstruggl\w{1,3} to|\bnot able to)(?: \w{1,10}){0,4} perch\b(?! (?:i|we|that i) )|\b(?:fell|falls?|falling|fallen|slips?|slipping|slipped|slid) (?:right |straight )?(?:off|from)[^.!?]{0,12}\bperch",
        r"\b(?:ends? up|ended up) (?:back )?(?:down )?on the (?:paper|tray|grate|floor|bottom)",
        r"(?:笼底|笼子底|底部|角落|托盘)[^。！？]{0,8}(?:趴|蹲|坐|待|躺|不动|不上)|(?:趴|蹲|坐|待|躺|缩|睡)在?[^。！？]{0,5}(?:笼底|笼子底|底部|底下|托盘|地上|地板)"
        r"|(?:站|抓|上)不(?:上|住|了|到)[^。！？]{0,5}(?:栖木|站杆|站棍|杆|架)|(?:栖木|站杆|站棍|杆)[^。！？]{0,8}(?:站不|抓不|上不)|从[^。！？]{0,4}(?:栖木|站杆|站棍|杆)[^。！？]{0,4}(?:掉|摔|滑)"
        r"|(?:一直|总|老)(?:是)?(?:在|待在|缩在)(?:下面|底下)"),
    "not_eating": _any(
        rf"(?:밥|아무 ?것도|하나도|전혀|아예|일절|통 (?=안|못)|입도|입에도)[을를도은는]? ?{_W}{{0,3}}?(?:안|못) ?(?:먹(?!이|는 (?:음식|거|것|채소|게))|대|건드)",
        rf"(?:먹지[를도]? ?{_W}{{0,1}}?(?:않|못)|먹질 ?(?:않|못|안)|입에 ?도? ?대지|입도 ?대지|굶(?:고|었|은 ?지)|단식|거식|손도 ?안 ?대)",
        rf"(?:좋아하는|좋아하던|잘 먹던|평소)[^.!?]{{0,20}}(?:안|못) ?먹(?!이)|(?:하루|이틀|사흘|며칠|어제|아침|오늘|종일|시간)[^.!?]{{0,16}}(?:안|못) ?먹(?!이|는 (?:음식|거|것|게))",
        rf"(?:밥|먹이|사료|모이)(?: ?그릇|통)?[이가은는]? ?{_W}{{0,3}}?(?:그대로|안 ?줄|줄지 ?않)|(?:간식|씨|사료|먹이|밥|줘도)[^.!?]{{0,16}}(?:고개를 ?돌|외면|쳐다도|거들떠)",
        r"\b(?:bowl|dish|cup|food|seeds?)\b[^.!?]{0,14}\b(?:still full|untouched|exactly the same|hasn['’]?t moved)\b|\bturns? (?:away from (?:everything|(?:his |her |its |the |all )?food)|(?:his|her|its) (?:head|beak) away)"
        r"|\b(?:off|uninterested in|ignor\w{1,3}|no interest in) (?:his |her |its |the )?(?:food|seeds?|treats|millet)\b|\bmeals? in a row\b[^.!?]{0,14}refus",
        rf"{_NT} (?:been |even |really |just |to |want(?:ed)? to |touch(?:ed|ing)? |tak(?:e|en|ing) |finish(?:ed)? )*(?:eat(?:en|ing)? (?:anything|at all|for|since|in|all day|today|much|his|her|or)|food\b(?! (?:safe|grade|color))|(?:his|her|its|any|the) (?:food|seeds?|meals?|breakfast|dinner|favou?rite))",
        r"\b(?:no appetite|zero appetite|lost (?:his|her|its|all) appetite|starving)\b|haven['’]?t seen (?:him|her|it) eat|ate nothing|eaten nothing|eating nothing(?! but)|nothing[^.!?]{0,10}\b(?:to eat|eaten)\b(?! but)",
        r"(?:什么都|一点(?:都|也)|完全|彻底|几天|两天|三天|一天|昨天|今天|早上|一直|突然|连[^。！？]{0,8}都)[^。！？]{0,10}(?:不|没|没有)(?:肯|愿意|想|再)?(?:吃(?!完|胡萝卜)|进食|碰)"
        r"|绝食|拒食|没(?:有)?胃口|一口(?:都|也|没)|粒米未进|(?:不|没)(?:进食|吃东西|吃饭|吃食)|吃不(?:下|了|进)",
        r"(?:食盆|食盒|饭碗|碗|饲料|谷子|粮|小米)[^。！？]{0,12}(?:没动|没少|原样|还是满|一点没|纹丝)|(?:扭头|转头|闭着嘴)[^。！？]{0,6}(?:不|就走)"),
    "cannot_swallow": _any(
        r"(?:(?<![가-힣])물(?!통|그릇|병)|먹이|사료|먹은|음식)[^.!?]{0,16}(?:도로|다시|그대로|다) ?(?:흘러|흘리|뱉|새어)",
        rf"삼키(?:지|질|기)[^.!?]{{0,8}}(?:못|않|힘들|어려)|못 ?삼[키켜켰]|안 ?(?:넘어가|내려간|내려가)|넘기(?:지|질)[^.!?]{{0,4}}(?:못|않)|목에 ?{_W}{{0,1}}?(?:걸(?!어)|막)|사레|켁켁",
        r"\b(?:dribbl\w{1,3}|spills?|runs?|falls?|drops?|comes?)\b[^.!?]{0,14}\b(?:out of (?:his|her|its) (?:beak|mouth)|out the side)\b|\bdribbles? back out\b|\bthroat\b[^.!?]{0,20}(?:n['’]?t|not|block\w{0,3}|stuck|swollen)",
        rf"(?:{_NT}|\btrouble|\bhard to|\bhard time|\bdifficult\w{{0,2}}|\bstruggl\w{{1,3}}|\bpain\w{{0,3}})[^.!?]{{0,14}}\bswallow\w{{0,3}}\b|\b(?:choking|choked|gagging|gagged|gags|chokes)\b(?! hazards?| risks?)|stuck in (?:his|her|its|the) (?:throat|neck)"
        r"|(?:can['’]?t|cannot|won['’]?t|unable to) (?:get|keep) (?:anything|food|it|water) down|won['’]?t go down",
        r"(?:咽|吞)[^。！？]{0,4}不(?:下|进|了)|吞咽|(?:难以|无法|不能)[^。！？]{0,3}(?:咽|吞)|(?:喉咙|嗓子|脖子|食道)[^。！？]{0,6}(?:堵|卡|肿)|噎|卡(?:在)?(?:喉咙|嗓子)"
        r"|(?:喝|吃|嘴)[^。！？]{0,12}(?:又|都|全|直接)(?:从[^。！？]{0,4})?(?:流|漏|掉)(?:了)?出来"),
    "poison": _any(
        rf"{_POISONS_KO}[을를이가도에]? ?{_W}{{0,3}}?(?:먹었|먹은|먹어 ?버|먹고 ?(?:있|나)|(?:주워|집어|훔쳐|몰래) ?먹|삼켰|삼킨|핥|쪼았|쪼아 ?먹|갉아|갉았|뜯어 ?먹|뜯었|마셨|들이마|들이켰|뿌렸|뿌린|맡았|맡은)",
        rf"{_FUMES_KO}[^.!?]{{0,40}}(?:마셨|맡(?:았|은|고)|들이마|났|나서|나고|찼|가득|탔|태웠|태워|과열|올라|뿌렸|뿌린)", r"(?:프라이팬|후라이팬|냄비|에어 ?프라이어)[^.!?]{0,14}(?:탔|태웠|태워|타서|과열|연기)"
        r"|(?<!일 )(?<!게임 )중독(?!성)|(?<![가-힣])독[을이]? (?:먹|퍼)|잘못 ?(?:먹었|먹은|삼)|이물질?[을를]? ?(?:먹었|먹은|삼)",
        rf"\b(?:ate|eaten|swallowed|chewed|licked|drank|got into|nibbled|ingested|bit into|chomped|(?:him|her|it|caught \w{{1,12}}|he['’]s|she['’]s|been) (?:eating|chewing|licking|drinking))\b[^.!?]{{0,30}}\b{_POISONS_EN}",
        rf"\b(?:burn(?:ed|t)|burning|overheated|sprayed|smoked|smoking|filled|inhal\w{{1,3}}|breath(?:ed|ing)|exposed|left (?:on|the)|smell(?:s|ed)?|leak\w{{0,3}}|used)\b[^.!?]{{0,40}}\b{_FUMES_EN}\b",
        rf"\b{_FUMES_EN}\b[^.!?]{{0,40}}\b(?:burn(?:ed|t)|overheated|smoked|smoking|inhal\w{{1,3}}|breath(?:ed|ing)|filled|everywhere|in the (?:air|room|house|kitchen)|leaked)\b|\b(?:pan|pot|skillet)\b[^.!?]{{0,60}}\bsmells?\b|\bpoison(?:ed|ing)\b",
        rf"(?:吃|吞|舔|啃|喝|咬|误食)(?:了|到|掉|下)(?!吗)[^。！？]{{0,8}}{_POISONS_ZH}|偷(?:吃|喝)[^。！？]{{0,8}}{_POISONS_ZH}|{_POISONS_ZH}[^。！？]{{0,8}}(?:被它|给它)?(?:吃|吞|舔|啃|喝|咬)(?:了|掉|下)",
        rf"{_FUMES_ZH}[^。！？]{{0,16}}(?:吸|闻(?:到|了)|冒烟|满|烧(?:干|焦|糊|着)|熏|喷了|泄漏|烟)|(?:喷了|烧(?:干|焦|糊)了?|吸(?:入|到|了|进)|点了|刚喷)[^。！？]{{0,10}}(?:{_FUMES_ZH}|烟|气|粉)|中毒|误食"),
    "animal_bite": _any(
        rf"{_ANIMAL_KO}(?:한테|에게|가|이|랑|들이|들한테)?[^.!?]{{0,20}}(?:물(?:렸|려(?!고|는|받)|린|었|고(?!기))|할퀴|할퀸|긁(?:었|혔)|덮(?:쳤|쳐)|쳤|때렸|공격|발톱|낚아|입에)",
        rf"\b{_ANIMAL_EN}\b[^!?\n]{{0,40}}\b(?:(?<!a )(?<!little )(?<!tiny )bit(?! of)|bites?|bitten|scratch(?:ed|es)|attack\w{{0,3}}|grabbed|got (?:him|her|it|hold)|pounced|caught|swiped|swatted|clawed|in (?:his|her|its) mouth|snapped|chomped|mauled)\b",
        rf"\b(?:bit|bitten|scratched|attacked|grabbed|mauled|clawed)\b[^.!?]{{0,14}}\bby\b[^.!?]{{0,14}}(?:{_ANIMAL_EN}|animal|bird)\b|\b(?:cat|dog)['’]s mouth\b",
        rf"{_ANIMAL_ZH}[^。！？]{{0,10}}(?:咬|抓(?!板)|挠|扑|叼|拍)|被[^。！？]{{0,6}}(?:咬|抓伤|叼)|牙印|爪印"),
    "fall": _any(
        rf"떨어(?:졌|져(?! ?(?:지내|살|나가))|진(?! ?(?:곳|데|거리))|지면서|지고|지는|뜨렸)|추락|낙조|굴러 ?떨어|(?:유리|창문|벽|거울|천장|(?<![가-힣])문|선풍기|머리)[에를을이가]?[^.!?]{{0,12}}(?:부딪|쾅|꽝|박(?:았|고 ?(?:나|떨|쓰))|쿵|충돌|받았)"
        rf"|부딪(?:혔|쳤|혀|쳐|힌|친|히|치)|머리[를을]? ?{_W}{{0,1}}?(?:다쳤|맞|찧|쳤|쳐|때렸)|밟(?:혔|았|힌)|(?:(?<![가-힣])(?:방|현관|창|자동)?문|문틈|틈)[에]? ?{_W}{{0,1}}?(?:끼었|끼여|끼인|꼈|낑)",
        r"\b(?:fell|fallen|falling|falls|crash(?:ed|es|ing)|slammed|bonk\w{0,3}|banged|collided|tumbled|flew (?:straight |right |full speed )?into|flown into|flew (?:\w{1,10}[ -]){0,3}into (?:a|the|my|our) (?:\w{1,10} ){0,2}(?:window|wall|mirror|door|glass|fan|ceiling|cabinet|tv|fridge|lamp)|knocked (?:off|down|over|into)|hit by|landed (?:hard|badly)|dropped (?:him|her|it)(?! off)|stepped on|head (?:injury|trauma)|concussion)\b"
        r"|\bhit (?:(?:his|her|its|the|a|it|my) ){0,2}(?:head|window|wall|mirror|glass|door|ceiling|fan)\b|\b(?:fan|door|window|ball)\b[^.!?]{0,24}\bhit (?:him|her|it|the bird)\b|\b(?:he|she|it|bird) hit (?:it|the)\b|\bran into (?:the|a) (?:window|wall|door|glass|mirror)|\bsmack\w{0,3} (?:into|his head|her head|the)",
        r"摔|掉(?:下|到|在|落|进)|坠落|(?<![下上])跌(?!价)|撞(?:到|上|了|在|玻璃|墙|窗|头)|磕(?:到|了|头)|(?:砸|夹|踩)(?:到|了|伤|住)(?!栖|站|我)|被打(?:到|中)"),
    "burn": _any(
        rf"물집|화상|(?<![가-힣])(?:데었|데였|데인|뎄|데여)|(?:뜨거운|끓는|펄펄)[^.!?]{{0,16}}(?:닿|빠졌|빠져|앉|쏟|튀|엎|들어갔|밟|떨어|뎄|데)|(?:난로|(?<![가-힣])불|촛불|다리미|전구|냄비|(?<![가-힣])국|기름|인덕션|가스레인지)(?:에|을|를) ?{_W}{{0,1}}?(?:데|탔|타서|그을|닿|앉|빠)",
        r"\bblister\w{0,3}|\bjust boiled\b|\b(?:burn(?:ed|t|s)?|scald\w{0,3}|singed)\b(?! (?:(?:a|an|some|the|my|scented|off|of|through) )*(?:pan|pot|food|toast|candles?|incense|wood|calories|energy|wax|essential|off|of|out|marks?|sage))",
        r"\b(?:landed|stepped|walked|sat|fell|flew|splash\w{1,3}|spill\w{1,3}|dipped|touched|knocked|stuck|jumped)\b[^.!?]{0,30}\b(?:hot|boiling|simmering|stove|burner|hob|iron|candle|kettle|soup|heater|oven|tea|coffee)\b",
        r"烫(?:伤|到|了|着)|烧伤|灼伤|起(?:了)?(?:水)?泡(?!泡)|(?:开水|热水|热油|热汤|滚烫|火锅|热锅)[^。！？]{0,8}(?:溅|泼|碰到|洒|踩|掉)|(?:踩|掉|落|飞|跳|碰)(?:到|进|在)[^。！？]{0,6}(?:热锅|热水|开水|热汤|熨斗|灶|电磁炉|暖气|取暖器|炉|火)"),
    "injury": _any(
        rf"(?:뼈|다리|날개|발|발목)[가이]?[^.!?]{{0,8}}(?:부러|골절|꺾(?:였|여|인)|덜렁)|골절|(?:살|피부|다리|날개|발|상처|배|목|가슴)[이가]? ?{_W}{{0,1}}?찢(?:어졌|어진|겼|어져)|상처[^.!?]{{0,10}}(?:깊|크|벌어|심|속)"
        rf"|(?<![가-힣])(?:속살|살|뼈)[이가]? ?(?:다 |훤히 |하얗게 )?(?:보여|보이|드러|패)|(?<![가-힣])베(?:였|인)|찔(?:렸|린)",
        r"\b(?:broken|broke|fractur\w{1,3}|snapped|dangling)\b[^.!?]{0,14}\b(?:leg|wing|bone|toe|foot)\b(?! feathers?)|\b(?:leg|wing|bone|toe|foot)\b(?! feathers?)[^.!?]{0,14}\b(?:broken|broke|fractur\w{1,3}|snapped|dangling|wrong angle)|\b(?:leg|wing|toe|foot)\b[^.!?]{0,40}\blooks? (?:broken|snapped|bent)"
        r"|\b(?:gash|deep (?:cut|wound)|open wound|puncture\w{0,2}|laceration|wounds?|wounded)\b(?! up| around)|\btorn (?:skin|open|leg|wing|foot|toe)",
        r"骨折|骨头[^。！？]{0,5}(?:断|露|出来)|(?:腿|翅膀|脚)[^。！？]{0,4}(?:断(?!奶)|折(?!叠|起|好))|伤口[^。！？]{0,8}(?:深|大|裂|开|肉)|(?:皮|肉|脚|伤)[^。！？]{0,3}裂开|(?:割|划|刺)(?:伤|破)|皮开肉绽|口子"),
    "eye_injury": _any(
        rf"{_EYE_KO}[을를이가에]? ?{_W}{{0,2}}?(?:다쳤|다친|찔|긁|쪼(?:였|여|인)|찢|맞았|터졌|(?:못|안) ?(?:떠|뜨))|(?:쪼|긁|찔|부딪|다쳐)[^.!?]{{0,12}}(?<![가-힣])눈",
        r"\b(?:poked|scratched|pecked|hurt|hit|injur\w{1,3}|cut|stabbed|punctured)\b[^.!?]{0,16}\beyes?\b(?! (?:contact|level))|\beyes?\b[^.!?]{0,16}\b(?:poked|scratched|pecked|injur\w{1,3}|hurt|cut|bleeding|punctured|stabbed|swollen shut)\b|\bblood\b[^.!?]{0,14}\beye",
        r"\b(?:can['’]?t|won['’]?t|cannot|not) open[^.!?]{0,10}\beye",
        r"眼(?:睛|球|皮|珠)?[^。！？]{0,6}(?:受伤|弄伤|戳|啄|抓伤|刺|划|破|撞|睁不开|流血|白印)|(?:戳|啄|抓|刺|划)(?:到|了|伤|破)?[^。！？]{0,4}眼"),
    "cannot_use_limb": _any(
        rf"(?:한쪽|한) ?(?:발|다리)로만|(?:(?<![가-힣])발(?!톱)|다리|날개)[^.!?]{{0,10}}(?:힘이 ?(?:없|안|풀)|축 ?(?:처|늘어))",
        rf"(?:다리|(?<![가-힣])발(?!톱)|날개|날갯죽지)(?:를|을|가|이|도)? ?{_W}{{0,2}}?(?:못 ?(?:쓰|써|움직|펴|펼|디|딛|들|접)|안 ?(?:움직|펴|펼|써|접)|마비|질질|끌고|끌어|쓰지 ?(?:를 )?못|움직이지|펴지 ?(?:를 )?못|절뚝|절어|절고)|절뚝|마비",
        rf"(?:\bcan['’]?t|\bcannot|\bunable to|\bwon['’]?t|n['’]?t|\bnot|\bstopped) (?:even |really |be able to |able to )?(?:use|using|move|moving|lift|raise|put(?:ting)?|bear|bend|flap|close|grip|extend|fold|stand on|weight)\b[^.!?]{{0,24}}\b(?:legs?|wings?|foot|feet|claw|weight|side)\b",
        r"(?:\bcan['’]?t|\bcannot|\bunable to|\bcouldn['’]?t) (?:walk|stand up|stand(?! (?:the|when|being|it|on my|to|him|her|his))|grip)\b|\b(?:legs?|wings?|foot|feet)\b[^.!?]{0,20}(?:paraly\w{1,4}|\blimp\b|\bdrag\w{0,4}|useless|not working|n['’]?t (?:work|mov)\w{0,3}|numb|not mov\w{1,3}|hanging down)"
        r"|\b(?:leg|wing|foot)\b[^.!?]{0,30}(?:can['’]?t|won['’]?t|cannot) (?:lift|move|use|fold|bend|raise) it|paraly[sz]\w{1,3}|\bdragging\b[^.!?]{0,14}(?:leg|wing|foot)|\blimping\b|\bhop\w{0,4}\b[^.!?]{0,14}\bone (?:foot|leg)\b|\bonly (?:the )?one side moves",
        r"(?:腿|脚|爪|翅膀|翅|下肢)[^。！？]{0,8}(?:动不了|不能动|不会动|不动|没力|无力|使不上|瘫|拖|抬不|张不|展不|用不|不敢|耷拉|垂着|站不)|瘫痪|(?:拖|瘸)(?:着)?[^。！？]{0,4}(?:腿|脚|翅)|瘸|单脚(?:跳|走|蹦)"),
    "egg_binding": _any(
        rf"{_EGG_KO} ?{_W}{{0,4}}?(?:못 ?(?:낳(?!게|도록)|빼)|안 ?(?:나오|나와|낳(?!게|도록|으면 ?좋|았으면|으려))|막(?:혔|힌|혀)|걸(?:렸|린|려)|끼었|끼인|꼈)|알 ?막힘|{_EGG_KO}[^.!?]{{0,20}}(?:낳지 ?(?:를 )?못|나오지|힘[을만]? ?(?:주|줘|줌)|낑낑)"
        r"|산란[^.!?]{0,14}(?:못|힘|막혔|용쓰|용을)|(?:배|엉덩이|꽁지)[^.!?]{0,12}(?:힘[을만]? ?(?:주|줘)|용쓰)|(?<![가-힣])배가? ?(?:너무 |많이 )?(?:빵빵|불룩|부풀)",
        r"\begg[- ]?(?:bound|binding)\b|\begg\b[^.!?]{0,50}(?:can['’]?t|cannot|won['’]?t) (?:get|push|come)\b[^.!?]{0,6}\bout\b|\begg\b[^.!?]{0,40}\b(?:stuck|jammed|strain\w{0,3}|push(?:ing|es)?|won['’]?t come|not (?:come|coming|pass)\w{0,3})|\beggs?\b[^.!?]{0,20}n['’]?t (?:com|pass)\w{0,3}"
        r"|\b(?:strain|push)ing\b[^.!?]{0,30}\begg|\b(?:trying|struggling|unable|can['’]?t|cannot)\b[^.!?]{0,14}\b(?:lay|pass)\b|\bstraining\b|\bbearing down\b|\b(?:was|over)\s?(?:due|supposed)( to lay)",
        r"(?:蛋|卵)[^。！？]{0,12}(?:下不|生不|出不|卡|难产|用力|使劲|排不)|(?:下|生|产)不(?:出|下)[^。！？]{0,4}(?:蛋|来)|卡蛋|难产|(?:用力|使劲)[^。！？]{0,10}(?:蛋|下|生)|(?:肚子|腹部)[^。！？]{0,8}(?:鼓|胀|用力|使劲)"),
    "prolapse": _any(
        rf"탈장|탈항|탈출증|{_VENT_KO}[^.!?]{{0,20}}(?:나와|나왔|나온|빠져|튀어|삐져|매달|달려|덩어리|살이|뒤집)|(?<![가-힣])(?:장|창자|내장|살덩이|붉은 살)[이가]? ?{_W}{{0,1}}?(?:빠져|튀어|삐져|나와|나온|나왔)",
        rf"\bprolaps\w{{0,3}}|\b{_VENT_EN}[^.!?]{{0,40}}\b(?:stick|hang|protrud|poking|bulg|coming out|popp|came out)\w{{0,4}}|\b(?:stick|hang|protrud|poking|bulg|coming|popp|came)\w{{0,4}}[^.!?]{{0,20}}\b(?:out of|from|out|under)[^.!?]{{0,14}}\b{_VENT_EN}"
        r"|\b(?:pink|red|fleshy|swollen) tissue\b|\btissue (?:is |was )?(?:hanging|sticking|coming|poking|protruding)|\binsides\b[^.!?]{0,14}\bout\b|\b(?:lump|mass|red|pink|something|flesh\w?|bubble)\b[^.!?]{0,20}\b(?:hanging|sticking|coming|poking|bulging|popping|out)\b[^.!?]{0,14}\bbottom\b",
        rf"脱肛|脱垂|{_VENT_ZH}[^。！？]{{0,12}}(?:(?:东西|肉|肠)[^。！？]{{0,6}}(?:出来|外|掉|挂)|掉出来?[^。！？]{{0,8}}(?:肉|肠|东西)|(?:挂|拖|垂|露)着?[^。！？]{{0,6}}(?:东西|肉|红)|脱(?!毛)|突出|凸|翻|缩不回|鼓出)|肠子[^。！？]{{0,6}}(?:出来|掉)"),
    "droppings_red_black": _any(
        rf"{_POOP_KO}[^.!?]{{0,16}}(?:빨갛|빨간|빨개|붉|검(?:은|어|붉|게|고|정)|까맣|까만|까매|시커|거무|(?<![가-힣])피(?!해|하|부)|혈|적색|흑색|짜장|타르)|(?:빨간|붉은|검은|까만|까만색|검은색|빨간색|시커먼|검붉은|피 ?섞인) ?{_W}{{0,1}}?(?:배?변(?![화경])|똥|응가|배설물|응아)|혈변|흑변",
        rf"{_POOP_EN}[^.!?]{{0,30}}\b(?:red|black|blood\w{{0,2}}|tarry|tar|dark(?! green)|maroon|coal|ink|rust\w{{0,2}}|crimson)\b|\b(?:red|black|bloody|tarry|dark(?! green)|maroon)\b[^.!?]{{0,16}}{_POOP_EN}",
        rf"{_POOP_ZH}[^。！？]{{0,14}}(?:红|黑|血|柏油|酱油)|(?:红|黑|血)色?的?(?:便(?!宜)|屎|粪|大便|粑粑)|便血|拉血"),
    "droppings_fewer": _any(
        rf"{_POOP_KO}(?:을|를|이|도|가|은)? ?{_W}{{0,3}}?(?:안 ?(?:싸(?!게|도록)|나(?:와|오|온)|봐|보여|보이|눠|눴|쌌|했)|못 ?(?:싸(?!게)|보|봤|눠)|없(?!애|앨|이|나|는 ?(?:곳|데))|줄(?:었|어)|(?:거의|하나도)|한두 ?개|적어)|변비"
        rf"|(?:변|똥|응가)[^.!?]{{0,24}}(?:밖에 ?(?:없|안|못)|뿐|(?:한|두|세|서너|몇) ?(?:개|번|덩이)(?:만|밖))|배변[을도이]? ?{_W}{{0,1}}?(?:안|못|없) ?(?:해|했|하|나|봐|봤)?|(?:싸지|누지) ?(?:를 )?(?:않|못)|(?:변|똥|응가|배변)[^.!?]{{0,14}}(?:확 줄|뚝 떨어)",
        rf"\b(?:no|zero|hardly any|barely any|any|far fewer|way fewer|fewer|much less|less|not (?:one|a single)|only (?:one|two|a couple(?: of)?|\d)) (?:\w{{1,10}} )?{_POOP_EN}|\b(?:has|have|is|did|was)(?:n['’]?t| not) (?:\w{{1,8}} ){{0,2}}(?:poop(?:ed|ing|s)?|gone to the bathroom)\b(?! (?:on|in|where)\b)|\b(?:stopped|barely|hardly) pooping\b"
        rf"|{_POOP_EN}[^.!?]{{0,20}}\b(?:stopped|none|far fewer|way (?:less|fewer|down)|missing)\b|constipat\w{{0,3}}|\b(?:only|just|maybe|counted|barely)\b[^.!?]{{0,24}}\b(?:one|two|three|four|1|2|3|4|couple)\b[^.!?]{{0,14}}{_POOP_EN}"
        r"|\b(?:tray|paper|liner)\b[^.!?]{0,30}?(?:['’]s| is| was| has been| stayed)(?: (?!to\b|hard\b|easy\b)\w{1,10}){0,2} (?:clean|empty|spotless|bare)\b",
        r"(?:没(?:有)?|不|无)(?:怎么|见它?|看到它?)?(?:拉(?!稀|肚|伸|链)|排便|大便|便便)|(?:便便|大便|粪便|屎|粑粑|排便)[^。！？]{0,8}(?:没有?(?!味|问题|异|变)|少|不拉|几乎|减|一两)|便秘|拉不出|没[^。！？]{0,5}(?:拉屎|拉便|拉粑|排便|拉过|拉$)"
        r"|(?:才|就|只)(?:有|拉)?(?:了)?[^。！？]{0,3}(?:坨|泡)|(?:垫纸|托盘|底盘)[^。！？]{0,4}(?:还(?:是)?|很|一直|都是)(?:干净|空)"),
    "overheated": _any(
        r"더위 ?(?:를 |에 )?먹|열사병|일사병|(?:덥|더운|더워|더웠|뜨거|땡볕|햇볕|햇빛|직사광선|폭염|차 ?안|베란다|옥탑|3[3-9] ?도|4\d ?도)[^.!?]{0,40}(?:헐떡|헥헥|날개|(?:입|부리)[을를]? ?벌|늘어|늘어졌|지쳐|뜨끈|축 )"
        rf"|날개를? ?{_W}{{0,2}}?(?:벌리|벌려|들고|띄우|펼치)[^.!?]{{0,14}}(?:헐떡|헥헥|(?:입|부리)|(?<![가-힣])숨)|(?:헐떡|헥헥|(?:입|부리)[을를]? ?벌)[^.!?]{{0,20}}(?:날개|겨드랑이)",
        r"\boverheated\b|\boverheating\b|\bheat ?stroke|\bheat exhaustion|\b(?:hot|heat|sun|heatwave|warm|1[01]\d|9\d)\b[^.!?]{0,60}(?:\bpant|\bgasp|\bwings? (?:\w{1,8} ){0,3}(?:out|away|spread|open|held|drooped)|(?:beak|mouth) (?:is |wide |hanging )?open|\blethargic|\blimp\b|\bweak\b|\bcollaps)"
        r"|\bwings?\b[^.!?]{0,24}(?:out|away|spread|open|held|lifted)[^.!?]{0,24}(?:pant|gasp|breath|mouth|beak)|\b(?:pant|gasp)\w{0,3}[^.!?]{0,30}\bwings?\b|\b(?:beak|mouth)\b[^.!?]{0,20}\bwings?\b",
        r"中暑|热(?:坏|晕|射病)|(?:太阳|暴晒|晒|高温|闷热|太热|很热|好热|热得|热到|车里|车内|3[3-9]度|4\d度)[^。！？]{0,16}(?:喘|张(?:着|开)?嘴|翅|蔫|软)|翅[^。！？]{0,8}(?:喘|张嘴)|(?:喘|张(?:着|开)?嘴)[^。！？]{0,10}翅"),
    "crop_not_emptying": _any(
        r"(?:소낭|모이 ?주머니|모래주머니|크롭|목 ?밑 ?주머니)[^.!?]{0,30}(?:안 ?(?:비|꺼|내려|줄|빠)|그대로|(?:비|꺼지|내려가|줄어들|빠지)[^.!?]{0,3} ?(?:않|못)|빵빵|차 ?있|정체|남아|딱딱|불룩|부풀|가득)|이유식[^.!?]{0,12}소화가? ?(?:안|못)",
        r"\bcrop\b[^.!?]{0,40}\b(?:full|empty\w{0,3}|empties|still|slow|stasis|hard|squishy|swollen|not|never|bulg\w{1,3}|same)\b|\bcrop\b[^.!?]{0,20}n['’]?t|\b(?:sour|slow|full|hard|swollen) crop\b|\b(?:lump|food)\b[^.!?]{0,20}\bin (?:the|his|her) crop",
        r"(?:嗉囊|嗉子|食囊|素囊|脖子下面)[^。！？]{0,14}(?:不(?:消|空|排|下)|没(?:有)?(?:消|空|排|下)|还是|满|鼓|胀|硬|积食)|积食"),
    # 오늘 단계지만 되풀이되거나 다른 증상과 겹치면 지금이 되고, 먹이를 가까이 두라고 하면 안 된다.
    "vomiting": _any(
        rf"(?<![가-힣])토(?:를|도|(?= )) ?(?:{_W})?(?:하|해|했|함|한|나)|(?<![가-힣])(?:토를|토한|토해|토하|토했)|구토|게워|게우|(?:먹은|먹던|삼킨) ?(?:걸|것을?|거)[^.!?]{{0,12}}(?:뱉|올려|올렸|토)|역류",
        r"\b(?:vomit\w{0,4}|throw(?:s|ing)? up|threw up|thrown up|puk\w{1,3}|barf\w{0,3}|regurgitat\w{1,3}|sick up|bringing up (?:\w{1,10} ){0,4}(?:food|seed|his|her|breakfast))\b|\b(?:brought|bringing|came|coming|comes) (?:(?:it|food|everything|seeds?|his|her|breakfast|dinner|feed|right|all|back) ){1,3}up\b",
        r"呕|反胃|反流|(?<!吞)吐(?!司|槽|舌|壳|皮|籽|出来的?壳|谷壳|了?个?泡)|甩头[^。！？]{0,10}(?:黏|粘|食物)"),
}

# 일상에서도 하는 말. 같은 문장에 오른쪽의 말이 있으면 일상의 이야기로 본다.
_MAYBE = {
    "breathing": [(
        _any(r"(?:입|부리)[을를]? ?(?:조금 |계속 |크게 )?벌(?:리고|린 ?채|려서)", r"\bopen[- ]?(?:mouth|beak)(?:ed)?\b|\b(?:mouth|beak)\b[^.!?]{0,10}\b(?:hanging |wide )?open\b", r"张(?:着|开)?(?:大)?(?:嘴|口)"),
        _any(r"하품|받아 ?먹|노래", r"\b(?:yawn\w{0,3}|begg?\w{0,4}|sing\w{0,3}|open(?:s|ed)? the)\b", r"打哈欠|哈欠|要吃|讨食|唱"))],
    "seizure": [(
        _any(r"\b(?:on (?:his|her|its|their) (?:side|back))\b", r"(?:옆으로|배를 보이고) ?누"), _any(
            r"자요|자고|잠|귀여", r"\b(?:sleeps?|sleeping|feathers?|scratch\w{0,3}|pet(?:s|ting)?|touch\w{0,3}|rub\w{0,4}|play\w{0,3}|plays|cute|mist|spray|patch|color|of the cage)\b", r"睡|可爱"))],
    "balance": [
        (_any(r"고개[가를이]? ?(?:\S{1,12} ){0,2}?(?:기울|갸우뚱)|머리[가를이]? ?(?:\S{1,12} ){0,2}?기울", r"\btilt\w{0,3}[^.!?]{0,10}\bhead\b|\bhead\b[^.!?]{0,16}\b(?:tilt\w{0,3}|sideways|to one side)\b", r"歪(?:着)?(?:头|脖|脑袋)|(?:头|脖子|脑袋)[^。！？]{0,8}(?:歪|斜)"),
         _any(r"귀여|귀엽|신기|들으|들려|말 ?걸|노래|부르면|쳐다|호기심", r"\b(?:when(?:ever)? (?:i|we|he hears|she hears)|curious\w{0,2}|cute|listen\w{0,3}|music|at me|whistl\w{1,3}|adorable|hears?)\b", r"看我|听(?!话)|可爱|萌|好奇|叫它名字")),
        (_any(r"\bwobbl\w{1,3}\b"), _any(
            r"\b(?:perch|stand|swing|toy|ladder|cage|table|screw|dish|bowl|branch)\w{0,2} (?:\w{1,8} ){0,3}wobbl", r"\bwobbly (?:\w{1,8} )?(?:perch|toy|stand|swing|ladder|table|branch)|\bfix\b|\btighten")),
        (_any(r"빙글빙글", r"\bspinning\b", r"打转|晃来晃去|摇摇晃晃|转圈"),
         _any(r"장난감|놀(?!라|랐)|춤|그네|신나", r"\b(?:toys?|perch(?:es)?|swing\w{0,3}|stand|ladder|wheel|table|play\w{0,3}|danc\w{1,3}|screws?|cage)\b", r"玩具|秋千|围着我|跳舞|高兴|开心|玩"))],
    "on_floor": [(
        _any(r"(?:횃대|홰)(?:에|를) ?(?:\S{1,12} ){0,2}?안 ?(?:앉|올라)", r"\bwon['’]?t (?:go|sit|get|step|perch)\b[^.!?]{0,14}\bperch", r"不(?:肯|愿意|喜欢)?(?:上|站)[^。！？]{0,3}(?:栖木|站杆)"),
        _any(r"새 ?횃대|새로|바꾼|바꿨", r"\b(?:new|different|bought|material|rope|sand)\b", r"新|换"))],
    "not_eating": [
        (_any(r"(?<![가-힣])(?:안|못) ?먹(?!이|으면 ?안)", rf"{_NT} (?:been |even |really |just |to |want(?:ed)? to |being )*(?:eat(?:en|ing)?|ate|touch(?:ed|ing)?)\b", r"(?:不|没有?|拒绝)(?:怎么|太)?(?:肯|愿意|想|再|爱|喜欢)?(?:吃|进食)(?!完|撑|惯)"),
         _any(r"먹는 ?(?:음식|거|것|게|채소|과일|식물|간식|씨앗)|(?:당근|사과|채소|야채|과일|상추|케일|브로콜리|고추|피망|바나나|포도|딸기|오이|호박|펠렛|펠릿|알곡|해바라기씨|간식|영양제|비타민|칼슘|오징어뼈|갑오징어뼈|난각|계란|콩|잎채소|쌈채소|시금치|옥수수|배추|블루베리|망고|귤|비트|토마토|고구마)[은는을를]? ?(?:\S{1,12} ){0,2}?(?:안|못) ?먹"
              r"|먹이면|편식",
              r"\b(?:what|which|foods?|things|list|parrots|birds|budgies|cockatiels|lovebirds|conures)\b[^.!?]{0,40}\b(?:can(?:['’]?t| ?not| \w{1,8} not)|should(?:n['’]?t| not| \w{1,8} not)|must(?:n['’]?t| not)|not (?:safe|allowed|supposed)|never)\b"
              r"|\b(?:eat(?:ing|en)?|touch(?:es|ed|ing)?)\b (?:\w{1,10} ){0,3}?(?:veg\w{0,8}|greens|carrots?|fruits?|pellets?|broccoli|kale|spinach|apples?|bananas?|peppers?|sprouts|chop|lettuce|berries|blueberries|grapes?|corn|peas|cucumber|mango|egg|supplements?|cuttlebone|nuts|almonds?|beans|rice|pasta|squash|sweet potato(?:es)?|celery|paper|wood|toys?)\b|\bpick(?:y|ier)\b",
              r"不(?:能|可以|该|应该|要|宜)吃|吃(?:青菜|蔬菜|菜|水果|苹果|胡萝卜|滋养丸|西兰花|玉米|香蕉|葡萄|黄瓜|辣椒|菠菜|橙|草莓|蓝莓|鸡蛋|蛋黄|墨鱼骨|钙|绿叶|南瓜|红薯|生菜|豆|坚果|瓜子)|挑食|哪些|什么(?:东西|食物|水果|蔬菜)?(?:不能|能)")),
    ],
    "cannot_use_limb": [
        (_any(r"못 ?날|날지 ?(?:를 )?못|안 ?날", r"(?:can['’]?t|cannot|unable to|won['’]?t|not|n['’]?t|stopped|barely) (?:\w{1,8} ){0,2}fly(?:ing)?\b", r"飞不(?:起|了|动)|不会飞|不能飞|不飞"),
         _any(r"윙 ?컷|윙 ?클|클리핑|컷팅|커팅|잘랐|잘라|자른|어려서|아직(?!도)|새끼|아기|연습|훈련|날개 ?깃", r"\b(?:clip\w{0,4}|trim\w{0,4}|(?:wings?|feathers?) (?:are |were |is )?cut|flight feathers|too young|baby|fledg\w{0,4}|never learned|learn\w{0,3}|teach\w{0,3}|chick)\b", r"剪羽|剪了|剪过|剪翅|太小|幼鸟|雏|还没学|学飞|教")),
        (_any(r"\b(?:holds?|holding|keeps?) (?:it|(?:his|her|its|one) (?:foot|leg)) up\b|\bon one (?:leg|foot)\b", r"한 ?(?:발|다리)로 ?(?:서|만)|(?:발|다리)를? ?들고", r"单脚站|缩着(?:一只)?脚"),
         _any(r"\b(?:sleep\w{0,3}|nap\w{0,4}|rest\w{0,3}|asleep|relax\w{0,3}|night|normal|why do)\b", r"자요|잘 ?때|자고|졸|잠|쉴 ?때|귀여|귀엽|원래|먹을 ?때|먹어요", r"睡|休息|打盹"))],
    "egg_binding": [(
        _any(r"想(?:下|生)蛋|要下蛋"), _any(r"不想|不让|别|避免|防止|怎么让|阻止"))],
}

# 이 증상이 아닌 것이 분명한 말. 이 증상을 찾을 때만 지우고 본다. 지우는 것은 부정이 붙은 그 동사까지다.
_ADVERB = r"(?:(?:좀|많이|자꾸|계속|너무|뚝|확|다|조금|조금씩|하나|하나씩|엄청|잘|매일|바닥에|바닥으로|날개에서|몸에서|꼬리에서|천장에서|새장에서|요즘|어제|오늘|아침에|밤에|하루에|며칠|전부터|갑자기|또|다시|[한두세네열몇]|다섯|여러|\d{1,3} ?개씩?|\d{1,3} ?장씩?|개씩?|장씩?|개나) ?){0,4}"
_AUX = r"(?: (?:is|are|has|have|keeps?|just|all|always|already|been|were|was|started|to|constantly|kept|that|get|gets|getting|starting|sometimes|often))"
_OTHERWISE = {
    "breathing": _any(
        r"숨[은는도을]? ?(?:잘|편하게|편히|고르게|편안하게) ?쉬(?:어|고|는(?!지)|네|ㅂ니다|십)", r"숨[이도은]? ?안 ?(?:차|가쁘|가빠)\S{0,3}", r"헐떡(?:이|거리)지(?:는|도)? ?않\S{0,3}|숨소리[도는]? ?(?:이상|거칠)[^.!? ]{0,3}지(?:는|도)? ?않\S{0,3}",
        r"\b(?:not|isn['’]?t|wasn['’]?t|no|without|never|doesn['’]?t)(?: \w{1,8}){0,1} (?:pant|gasp|wheez)\w{0,3}|\bno (?:trouble|difficulty|problems?) breathing\b|(?<!t )(?<!t even )(?<!t really )(?<!never )(?<!barely )(?<!hardly )\bbreathing (?:is |looks |seems |sounds )?(?:fine|normal\w{0,2}|ok|okay|well|good)\b",
        r"(?:没(?:有)?|不)(?:再|怎么)?喘(?!气)|呼吸(?:很|都|也)?(?:正常|平稳|顺畅)"),
    "bleeding": _any(
        r"(?<![가-힣])피[는가도]? ?(?:하나도 |전혀 |딱히 |따로 )?(?:안 ?(?:나(?:요|고|는|네|서|지만|와|왔)|났|보(?:여|이)|묻)|없(?:어|었|고|는|네|습|지만|이)|나지(?:는|도)? ?않\S{0,3})|(?<![가-힣])피 ?(?:검사|뽑|를 ?뽑)",
        r"\b(?:no|not|isn['’]?t|wasn['’]?t|never|without|didn['’]?t|doesn['’]?t)(?: (?:any|actually|been|see|seeing|signs? of|visible|sign of)){0,2} (?:bleed(?:ing)?|blood)\b(?! (?:feather|test))",
        r"(?:没(?:有)?|不|未)(?:再|见|看到|怎么|会)?(?:流血|出血|血)|怎么[^。！？]{0,8}不[^。！？]{0,2}(?:出|流)血|验血|抽血|血检"),
    "seizure": _any(
        r"(?:발작|경련|기절)[은는을를도]? ?(?:안 ?(?:하|해|했)|하지(?:는|도)? ?않|없)\S{0,3}|(?:장난감|거울|음악|노래)에(?:는|도)? ?반응[이은도]? ?없\S{0,2}|멍멍",
        r"\b(?:no|not|isn['’]?t|never|without|hasn['’]?t|didn['’]?t)(?: (?:any|had|having|have|a|had a))* (?:seiz\w{1,4}|collaps\w{1,3}|limp|faint\w{0,3}|fits?)\b|\b(?:not|n['’]?t) (?:react\w{0,3}|respond\w{0,3}) to (?:the |his |her |any |new )*(?:toys?|music|mirror|tv|training)\b|\bn['’]?t move (?:the|his|her) (?:cage|toys?)|\b(?:likes?|loves?) to \w{1,5}[^.!?]{0,14} on (?:his|her|its) back|\bon (?:his|her|its) back in my hands?\b",
        r"(?:没(?:有)?|不)(?:再)?(?:抽搐|抽筋|晕倒)|对(?:玩具|音乐|镜子|手机)[^。！？]{0,4}没(?:有)?反应|把[^。！？]{1,8}倒在"),
    "balance": _any(r"(?:비틀|휘청)(?:거리|대|이)?지(?:는|도)? ?않\S{0,3}|안 ?비틀\S{0,3}", r"\b(?:not|isn['’]?t|no|never|doesn['’]?t)(?: \w{1,8}){0,1} (?:wobbl|stagger|stumbl|tilt)\w{0,4}", r"(?:没(?:有)?|不)(?:再)?(?:歪头|打转|摇晃)|营养[^。！？]{0,4}平衡"),
    "on_floor": _any(
        r"바닥(?:재|에 ?(?:깔|까는|뿌리))\S{0,3}|(?:제가|저는|저도|내가|나는) ?(?:거실 |방 )?바닥에 ?앉\S{0,3}|횃대에서 ?안 ?떨어\S{0,3}|바닥에(?:는|도)? ?(?:안|내려가지 ?않) ?\S{0,4}", r"\b(?:i|we|kids?)(?:['’]?m|['’]?re)?(?: \w{1,8}){0,2} (?:sit|sitting|sat|lying|sleep|sleeping) (?:\w{1,8} ){0,2}on the (?:floor|ground)\b|\b(?:not|isn['’]?t|never|doesn['’]?t) (?:sit |sitting |stay |staying |lie |lying )?(?:on|at) the (?:bottom|floor)\b"
        r"|\bfloor of (?:the|my|our) (?:\w{1,7} ?){0,1}(?:room|kitchen|office|house)\b|\b(?:can|could|will|would|do|does|might) (?:he|she|it|they|birds?|parrots?|budgies) fall\b|\b(?:seeds?|hulls?|toys?|food|poop|droppings|feathers?|mess|paper|liner)\b(?: (?!and\b|but\b|sit|stay|lie\b|lying|he\b|she\b|it\b|then\b|hunch|huddl)\w{1,8}){0,4} (?:on|at|in) the (?:\w{1,6} )?(?:floor|bottom|ground)\b",
        r"我(?:也|就|们|常|经常)?(?:坐|蹲|躺)在地[上板]"),
    "not_eating": _any(
        r"안 ?먹이\S{0,2}|못 ?먹게\S{0,2}", r"\b(?:not|n['’]?t|never) (?:eat\w{0,3} )?(?:food[- ]safe|stop eating|forget to eat)\b|\b(?:has|have) (?:not|n['’]?t) stopped eating\b|\bn['’]?t stop eating\b", r"不停(?:地)?吃|吃个不停"),
    "cannot_swallow": _any(r"삼키(?:는 ?건|기는?) ?(?:잘|괜찮)\S{0,2}|목에 ?거는", r"\bno (?:trouble|problems?) swallowing\b|\bswallow(?:s|ing) (?:is )?(?:fine|ok|okay)\b", r"吞咽(?:很|都)?正常"),
    "poison": _any(
        rf"{_POISONS_KO}[은는을를]? ?안 ?먹\S{{0,3}}|(?:먹이지|먹지|뿌리지) ?(?:않|말|마)\S{{0,3}}", rf"\b(?:not|n['’]?t|never)(?: (?:actually|really|even|been|yet|ever|have|has|be))? (?:eaten|eat|ate|swallowed|chewed|smoked|sprayed|burned|used)\b", rf"(?:没(?:有)?|不会|不)(?:吃|喝|舔|咬|喷)(?:到|过)?{_POISONS_ZH}"),
    "animal_bite": _any(
        rf"{_ANIMAL_KO}[^.!?]{{0,8}}(?:안 ?물|물지 ?않|물린 ?(?:적|건|것)[은는이도]? ?(?:없|아니))\S{{0,3}}", rf"\b(?:not|n['’]?t|never)(?: (?:actually|really|even|been|yet|ever|have|has|be))? (?:bit|bite|bitten|scratch\w{{0,3}}|attack\w{{0,3}}|catch|caught)\b|\bscratch(?:ing)? (?:post|pad|board)\b|\bcaught (?:my|our|his|her) (?:attention|eye)\b|\bbit (?:me\b|my (?:shoes?|hand|finger|arm|toe|leg|kid|son|daughter|couch|sofa)\b)",
        r"(?:没(?:有)?|不会)(?:被)?(?:咬|抓)|抓板"),
    "fall": _any(
        rf"(?:기운|체중|몸무게|무게|식욕|입맛|깃털|털|솜털|온도|기온|체온|습도|기력|활동량|사료|먹이|모이|간식|씨앗|씨|껍질|변|똥|장난감|그릇|모이통|물통|나사|부품|펠렛|펠릿|알곡|부스러기|깃|먹이 ?그릇|밥그릇|물그릇|수건|비듬|각질|가루|물건|핸드폰|가격|성적|방울|발톱|각질)[이가은는도을를]? ?{_ADVERB}떨어(?:지|졌|져|진|질)\S{{0,2}}(?![^.!?]{{0,12}}(?:맞았|맞아서|부딪|깔|다쳤|다친))|(?:횃대|그네)[이가] ?{_ADVERB}떨어(?:지|졌|져|진)\S{{0,2}}|(?<![가-힣])물[이도은]? ?{_ADVERB}떨어(?:지|졌|진)\S{{0,2}}|\d ?(?:g|그램|도|%|퍼센트|℃|킬로)[가이]? ?(?:정도 |나 |이나 )?떨어\S{{0,2}}",
        r"떨어진 ?(?:깃털|깃|털|솜털|씨앗?|사료|먹이|모이|펠렛|펠릿|알곡|부스러기|음식|간식|장난감|껍질|변|똥)\S{0,2}|떨어진 ?(?:것|거|걸)(?:을|를|도)? ?(?:주워|먹|치우|치워|청소)\S{0,2}|(?:창문|창가|에어컨|tv|티비|서로|멀리|조금|좀|미터|\dm|\dcm) ?(?:에서|와|랑|과)? ?떨어(?:진 ?(?:곳|데|거리|자리)|져 ?(?:있|지내|살|두|뒀)|뜨려 ?(?:놓|두|뒀))\S{0,2}|정 ?떨어\S{0,2}|(?:떨어지|부딪히|부딪치)(?:지|진)(?:는|도|를)? ?않\S{0,3}|안 ?(?:떨어지|떨어졌|부딪)\S{0,2}",
        rf"\b(?:feathers?|down|fluff|fluffies|toys?|seeds?|food|bowls?|cups?|perch(?:es)?|leaves|temperatures?|temps?|weight|price|screws?|parts?|branch(?:es)?|hulls?|dander|crumbs|pellets|bells?|ladder|swing|poop|droppings|humidity|numbers?){_AUX}{{0,4}} (?:fell|falls?|falling|fallen|dropped)\b(?!(?: \w{{1,8}})? on(?:to)? (?:him|her|his|it\b|the bird|my bird|top))",
        r"\b(?:fell|falling|falls?|fallen) (?:asleep|in love|for|short|apart)\b|\b(?:not|n['’]?t|never)(?: \w{1,8}){0,1} (?:fall\w{0,3}|fell|hit|crash\w{0,3}|dropped)\b|\bcrash(?:es|ed|ing)? (?:out|early)\b|\b(?:can|could|will|would|do|does|might) (?:he|she|it|they|birds?|parrots?|budgies) fall\b|\b(?:fallen|shed|dropped) feathers?\b|\bknocked over (?:his|her|the|its) (?:bowl|cup|water|food|toy|dish)",
        r"(?:羽毛|绒毛|毛|羽|玩具|饲料|粮食?|食物|谷壳|壳|瓜子|东西|碗|便便|粑粑|螺丝|皮屑|体重|铃铛|(?<!从)(?<!从.)(?<!从..)(?<!从...)(?:秋千|站杆|栖木)|水盒|食盒|食盆|水盆|滋养丸|数字|温度)(?:昨天|今天|刚才|都|一直|总是|老是|会|全|又|经常|自己|大量|不停地?|开始|每天|被它|容易|也|很|弄){0,3}(?:掉|摔|落|跌)[下到在落得了光]{0,2}|掉(?:毛|羽|绒|了?(?:很多|好多|不少|一地|几根|一根)(?:的)?(?:羽|毛|绒))|(?:掉|落)(?:在|到)?(?:了)?(?:地上|地板上?|笼底|笼子里|底下|下来?)?的(?:羽毛|毛|食物|饲料|瓜子|滋养丸)|(?:没(?:有)?|不会)(?:摔|撞|掉)|掉(?:下来)?的(?:羽毛|毛)"),
    "burn": _any(r"(?:안|데이지 ?않) ?(?:데었|데였|뎄)\S{0,2}", r"\b(?:not|n['’]?t|never|no)(?: \w{1,8}){0,1} burn\w{0,3}\b|\bburn(?:s|ed)? (?:me|out|my (?:hand|finger|tongue|dinner|toast|food))\b", r"(?:没(?:有)?|不会)(?:被)?(?:烫|烧)"),
    "injury": _any(r"(?:부러지|찢어지)지(?:는|도)? ?않\S{0,3}|안 ?(?:부러|찢)\S{0,2}|(?:깊|크|심하)지(?:는|도)? ?않\S{0,3}", r"\b(?:no|not|n['’]?t|never|without)(?: (?:any|visible|open|other|obvious|look|looks|be|been|actually|a))? (?:broken|broke|wounds?|cuts?|punctures?)\b(?! if)", r"(?:没(?:有)?|不)(?:骨折|伤口|受伤|断)"),
    "eye_injury": _any(r"눈 ?(?:맞춤|높이)\S{0,2}|눈[은는을도]? ?안 ?(?:다쳤|다치)\S{0,2}", r"\b(?:(?:not|n['’]?t|never)(?: actually| really)?|(?:will|would|can|could|does|do) (?:it|this|that|they|the \w{1,10}|\w{1,10} lights?|lights?|sun|flash)) (?:hurt|injure|damage)\w{0,3} (?:\w{1,8} ){0,2}eyes?\b", r"(?:会不会|会|不会|没(?:有)?)[^。！？]{0,3}伤(?:到|害)?[^。！？]{0,3}眼"),
    "cannot_use_limb": _any(r"(?:절뚝|마비)(?:거리|되)?지(?:는|도)? ?않\S{0,3}|안 ?절뚝\S{0,2}", r"\b(?:not|isn['’]?t|no|never|doesn['’]?t|wasn['’]?t)(?: \w{1,8}){0,1} (?:limp|drag|paraly)\w{0,5}|\b(?:not|n['’]?t) clip\w{0,4}(?: \w{1,8}){0,3}", r"(?:没(?:有)?|不)(?:再)?瘸"),
    "egg_binding": _any(
        rf"{_EGG_KO}? ?(?:\S{{1,12}} ){{0,2}}?(?:안|못|그만|덜) ?낳(?:게|도록|았으면|으면 ?좋|으려)\S{{0,2}}|산란[을를]? ?(?:억제|막(?!혔|혀|힌|힘)|방지|줄이)\S{{0,2}}|알 ?낳는 ?(?:걸|것을|거) ?막\S{{0,2}}",
        r"\b(?:stop\w{0,4}|prevent\w{0,3}|discourag\w{1,3}|avoid\w{0,3}|keep|reduce|reducing|less|fewer|don['’]?t want|no more|quit)(?: (?:my|her|the|a|bird|budgie|cockatiel|tiel|hen|female|girl|from|any|more|to|constant\w{0,2}|frequent|excessive|chronic|further|future|unwanted|she|them|these|so|many|of|producing|having)){0,6} (?:egg[- ]?)?(?:lay\w{0,3}|eggs?)\b", r"(?:不想|不让|别让|避免|防止|阻止|怎么让[^。！？]{0,4}(?:不|别|停止|少))[^。！？，,]{0,6}(?:下|生|产)?蛋|(?:没(?:有)?|不)(?:卡蛋|难产)"),
    "prolapse": _any(
        r"(?:나온|나와|나왔|빠진) ?(?:게|것은?|건) ?없\S{0,2}", r"\btissue (?:paper|box|roll)\b|\b(?:air|heating|heat|ac|dryer) vents?\b|\b(?:nothing|not|n['’]?t)(?: \w{1,8}){0,2} (?:sticking|coming|hanging|poking) out\b|\bbehind (?:the|a|my|his|her) (?:couch|sofa|fridge|toy|cage|curtain|door|tv|shelf)\b", rf"{_VENT_ZH}[^。！？]{{0,8}}(?:掉毛|没毛|毛掉|羽毛)|没(?:有)?东西(?:掉|脱)出"),
    "droppings_red_black": _any(
        rf"{_POOP_KO}[^.!?]{{0,10}}(?:검지|붉지|빨갛지|까맣지)(?:는|도)? ?않\S{{0,3}}|검은 ?(?:종이|배변 ?(?:판|패드)|판|바닥)\S{{0,2}}", rf"\b(?:no|not|n['’]?t|never|without)(?: (?:any|see|seeing|look|looks|looking|visible|a|at all|have|has))? (?:red|black|blood\w{{0,2}}|tarry|dark)\b|\b(?:red|black|dark) (?:paper|tray|liner|cage|mat|couch|shirt|sofa|carpet|bird)\b", rf"(?:没(?:有)?|不)(?:发|变|带|见)?(?:红|黑|血)|(?:红|黑)色的?(?:垫|纸|笼|沙发|衣)"),
    "droppings_fewer": _any(
        rf"{_POOP_KO}[을를도이은는]? ?{_W}{{0,2}}?(?:냄새|얼룩|자국)\S{{0,2}} ?{_W}{{0,1}}?(?:없|안|줄)\S{{0,2}}|(?:어깨|소파|옷|손|방|아무 ?데|침대|바닥)[에서나]{{0,3}} ?{_W}{{0,1}}?(?:똥|응가|변)[을를]? ?(?:안|못) ?(?:싸|누)\S{{0,2}}|(?:똥|응가|변)[을를도]? ?(?:잘 )?(?:안|못) ?(?:지워|닦|치)\S{{0,2}}|변[이은는도]? ?이상[이은는]? ?없\S{{0,2}}|(?:변|똥)[에은는]? ?(?:문제|이상|피)[가는이도]? ?없\S{{0,2}}",
        rf"\b(?:not|n['’]?t|never|stop\w{{0,4}})(?: (?:to|him|her|it|them|my \w{{1,10}}|from)){{0,2}} poop(?:ing)? (?:on (?:me|us|my|people|the (?:couch|sofa|bed|carpet|furniture))|everywhere|all over)\b|\bpoop (?:smell|stains?)\b|\bno (?:changes?|problems?|issues?|blood) (?:in|with) (?:his |her |the )?{_POOP_EN}|\b(?:to|and|then|must|should|always|how to|you) (?:keep|clean)\w{{0,3}}[^.!?]{{0,14}}\b(?:tray|paper|liner)\b",
        r"(?:便便|大便|粪便|粑粑)[^。！？]{0,4}(?:没(?:有)?(?:味|臭|问题|异)|不臭)|不(?:在|到处|随地|乱)[^。！？]{0,6}(?:拉|大便|便便)|不乱拉"),
    "overheated": _any(r"(?:헐떡|덥)[^.!? ]{0,3}지(?:는|도)? ?않\S{0,3}", r"\b(?:prevent|avoid|not|n['’]?t|no)(?: (?:let him|let her|him|her|it))? (?:overheat\w{0,3}|heat ?stroke|panting)\b", r"(?:防止|避免|预防|没(?:有)?|不会)[^。！？]{0,4}(?:中暑|热坏)"),
    "crop_not_emptying": _any(r"(?:소낭|모이 ?주머니)[^.!?]{0,8}잘 ?(?:비|내려)\S{0,2}", r"\bcrop (?:is |has )?(?:empty|emptied|emptying (?:fine|well|normally))\b(?! (?:slow|not))", r"嗉囊[^。！？]{0,3}(?:空了|排空了|都空|正常)"),
    "vomiting": _any(
        r"(?:토|구토)[는은을를도]? ?(?:안 ?(?:하|해|했)|하지(?:는|도)? ?않|한 ?적[은도이]? ?(?:없|한 ?번도))\S{0,3}|안 ?토\S{0,2}|(?<![가-힣])토 ?[일월화수목금]", r"\b(?:no|not|isn['’]?t|never|without|hasn['’]?t|doesn['’]?t|didn['’]?t)(?: (?:any|been|actually))* (?:vomit\w{0,3}|throw(?:n|ing)? up|threw up|regurgitat\w{1,3}|puk\w{1,3})\b",
        r"(?:没(?:有)?|不|未)(?:再)?(?:呕吐|吐)"),
}

# 피가 멈췄다고 분명히 말했는가. 다시·계속·아니라는 말이 글 어디에든 있으면 아니다.
_STOPPED = _any(
    r"(?:피|출혈)[^.!?]{0,24}(?:멈췄|멈춘|멎었|멎은|그쳤)|(?:멈췄|멎었|그쳤)(?:어|습|는데|고|네)|지혈(?:됐|되었|은 ?됐|했)", r"\b(?:bleeding|blood|bled)\b[^.!?]{0,40}\b(?:stopped|clotted)\b|\bstopped (?:the )?bleeding\b",
    r"血[^。！？]{0,8}(?:止住|已经止|停了|不流了)|止住了?血|已经止血|止住了")
_NOT_STOPPED = _any(
    r"(?:안|못) ?(?:멈|멎|그치|그쳤|지혈)|지(?:를|는|가|도)? ?(?:않|못)|다시|또|계속|자꾸|아직|여전|반복|다가|조금씩|(?:멈췄|멎었|그쳤)다 |싶더니|방금|(?<![가-힣])막 |조금 ?전|줄 ?알|멈춘 ?(?:줄|건지|건가)|(?:멈췄|멎었)(?:나|는지|을까|다가|나요)",
    r"n['’]?t\b|\b(?:not|never|again|still|keeps?|kept|start\w{0,3}|restart\w{0,3}|came back|coming back|comes back|hasnt|wont|if it|but then|on and off|just|moments? ago|cannot|no)\b", r"刚|没(?:有)?(?:完全)?(?:止|停)|止不住|不停|不止|又|再|还在|还是|仍|反复|一直|开始流|没止|时不时")

_BLOOD = _any(r"(?<![가-힣])피(?:[가도는를]|(?= ))|출혈|지혈", r"\b(?:blood|bled|bleed\w{0,3})\b", r"血")

_AGAIN = _any(r"자꾸|계속|여러 ?번|또|연달|(?:두|세|네|\d) ?번|하루 ?종일|매번", r"\b(?:again|keeps?|kept|repeated\w{0,2}|constantly|twice|several|three|times|won['’]?t stop|all day)\b", r"又|一直|反复|好几次|不停|连续|多次|(?:两|三|四|五|几)次|老是|总是")
_COURTSHIP = _any(r"거울|발정|구애|장난감에|저한테|제 ?손|애정", r"\b(?:mirror|toys?|courtship|hormonal|mate|bond\w{0,3}|at me|on me|to me|for me|my hand|love)\b", r"镜子|发情|求偶|对着我|示爱|玩具|给我")

# 헐떡이거나 더운 곳에 있다. 증상으로 세지는 않아도 따뜻하게 하거나 덮으라고 하지 않는다.
_HOT = _any(
    r"헐떡|헥헥|켁켁|개구 ?호흡|(?:입|부리)[을를]? ?(?:\S{1,12} )?벌|숨[을이도]? ?(?:\S{1,12} )?(?:가쁘|가빠|가쁜|차[요 ])|숨[을이도]? ?빨|호흡[이도]? ?(?:\S{1,12} )?(?:빠|가쁘|가빠)|더위|더운|더워|더웠|덥(?!지)|뜨거운 ?(?:차|방|곳|햇|베란다)|땡볕|폭염|직사광선|열사병|일사병|과열"
    r"|(?<!\d)(?:3[2-9]|4\d)(?:\.\d)? ?(?:도(?![가-힣]*(?:기|시))|℃|°)",
    r"\b(?:pant|gasp)(?:s|ed|ing)?\b|\bopen[- ](?:mouth|beak)|\b(?:mouth|beak)\b[^.!?]{0,10}\bopen\b|\bbreath\w{0,4}[^.!?]{0,14}\b(?:fast|rapid\w{0,2}|quick\w{0,2}|heav\w{1,3})\b|\boverheat\w{0,3}|\bheat ?(?:stroke|wave|exhaustion)|\b(?:too|so|really|very|boiling|super) hot\b|\bhot (?:car|day|room|sun|garage|porch)\b|\bdirect sun"
    r"|(?<!\d)(?:3[2-9]|4\d)(?:\.\d)? ?(?:°? ?c\b|℃|degrees c)|(?<!\d)(?:9\d|1[01]\d) ?(?:°|degrees|f\b)",
    r"喘|张(?:着|开)?(?:大)?(?:嘴|口)|呼吸[^。！？]{0,6}(?:快|急)|中暑|太热|很热|好热|闷热|高温|暴晒|热(?:坏|晕|得)|车里|车内|(?<!\d)(?:3[2-9]|4\d)(?:\.\d)? ?(?:度|℃|°)")

_SENTENCES = re.compile(r"[^.!?。！？\n]+[.!?。！？\n]?")


def signs_in(text: str) -> list[str]:
    """[text]에서 알아들은 judgment_signs의 코드. 증상이 아닌 AGAIN과 HOT이 함께 있을 수 있다."""
    text = text[:_MAX_LENGTH]
    sentences = _SENTENCES.findall(text)
    found = [code for code in _WORDS if _is_heard(code, text, sentences)]
    if _BLOOD.search(text) and _STOPPED.search(text):
        # 멈췄다는 말과 다시·아직·방금이라는 말이 함께 있으면 언제나 나는 것이다.
        found = [code for code in found if code != "bleeding"]
        found.insert(0, "bleeding" if _NOT_STOPPED.search(text) else "bleeding_stopped")
    if "vomiting" in found and _AGAIN.search(text) and not _COURTSHIP.search(text):
        found.append(AGAIN)
    if _HOT.search(text):
        found.append(HOT)
    return found


def _is_heard(code: str, text: str, sentences: list[str]) -> bool:
    otherwise = _OTHERWISE[code]
    if _WORDS[code].search(text) and _WORDS[code].search(otherwise.sub(" , ", text)):
        return True
    return any(
        words.search(sentence) and not everyday.search(sentence) and words.search(otherwise.sub(" , ", sentence))
        for words, everyday in _MAYBE.get(code, ()) if words.search(text) for sentence in sentences)
