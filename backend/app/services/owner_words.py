"""보호자가 쓴 글에서 지금 병원에 가야 하는 증상을 낱말로 알아듣는다. AI를 부르지 않는다.

AI가 놓쳐도 병원에 연락하라는 말이 나가고, 하면 안 되는 응급 안내(따뜻하게, 먹이를 가까이)가 나가지 않게 하는
안전망이다. 증상과 단계는 judgment_signs의 표에 있고 여기에는 그 증상을 말하는 낱말만 있다. 판단 카드에는 쓰지 않는다.

결과는 셋이다. 증상을 알아들었거나(now), 증상의 낱말은 있는데 아니라는 말("피는 안 나요")이나 일상의 말("깃털이
떨어져요")로 보이거나(maybe), 아무 낱말도 없다. 예외는 now를 maybe로 낮출 뿐 없던 일로 만들지 않는다. maybe면 답은
그대로 두고 끝에 병원 안내 한 줄을 붙이고, 그 증상의 보온·먹이 제한을 지킨다. 그러니 예외를 늘려서 헛경고를 맞추지
않는다. 처음 보는 글에서 얼마나 틀리는지는 test_judgment_signs에 적혀 있다.

글의 길이만큼만 걸려야 하므로 되풀이({0,14}, \\S{1,12})에는 모두 끝이 있다.
"""
import re
from typing import NamedTuple

from app.services.judgment_signs import AGAIN, HOT

_MAX_LENGTH = 2000  # 질문의 최대 길이. 출시된 앱이 보내는 지난 대화에는 제한이 없다


def _any(*patterns: str) -> re.Pattern:
    return re.compile("|".join(patterns), re.IGNORECASE)


_W = r"(?:\S{1,12} )"  # 낱말 하나
_NT = r"(?:n['’]?t|not|never|cannot|can ?not|unable to|refus\w{1,4}|stopped|no longer|quit)"

_POISONS_KO = (r"(?:초콜릿|초콜렛|아보카도|(?<![가-힣])술|맥주|소주|와인|담배|꽁초|양파|마늘|커피|카페인|살충제|농약|쥐약|락스|세제|소독제|소독약|페인트|(?<![가-힣])납|건전지|배터리"
               r"|나프탈렌|방향제|본드|접착제|사람 ?약|타이레놀|진통제|화분|잎사귀|소금|니켈|구리|동전|아연|퀵 ?링크|낚시 ?추|봉돌|커튼 ?추|과카몰리|과카몰레|포푸리)")
_POISONS_EN = (r"(?:chocolate|avocado|alcohol|beer|wine|cigarettes?|tobacco|onions?|garlic|coffee|caffeine|insecticide|pesticide|bug spray"
               r"|bleach|detergent|disinfectant|cleaner|paint|lead(?! to)|zinc|batter(?:y|ies)|glue|poison\w{0,5}|toxic|harmful|tylenol|advil|ibuprofen|pills?|house ?plants?|lily|lilies|salt"
               r"|antifreeze|rubber|plastic|string|thread|beads?|foil|curtain weight|magnet|guacamole|potpourri|quick ?links?|fishing (?:weights?|sinkers?)|sinkers?)")
_POISONS_ZH = (r"(?:巧克力|牛油果|鳄梨|酒|烟头|香烟|烟草|洋葱|大蒜|咖啡|杀虫剂|农药|老鼠药|漂白|洗洁精|消毒液|消毒水|油漆|电池|胶水|毒|人(?:吃|用)的药|止痛药|盆栽|绿萝|盐"
               r"|塑料|橡皮|线头|硬币|樟脑|锌|铅(?!笔)|快挂)")
_FUMES_KO = r"(?:연기|가스|매연|유독|독성|테프론|테플론|코팅|살충제|락스|탈취제|향수|모기향|향초|포푸리|페인트|헤어 ?스프레이)"
_FUMES_EN = (r"(?:fumes?|smoke|teflon|non-?stick|ptfe|gas(?: leak)?|aerosol|hair ?spray|air freshener|febreze|bug spray|cleaner|bleach|perfume|paint|candle|potpourri"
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
        r"(?:입|부리)[을를]? ?(?:조금 |계속 |크게 )?벌(?:리고|린 ?채|려서)", r"\bopen[- ]?(?:mouth|beak)(?:ed)?\b|\b(?:mouth|beak)\b[^.!?]{0,10}\b(?:hanging |wide )?open\b", r"张(?:着|开)?(?:大)?(?:嘴|口)",
        rf"숨[을이도은는]? ?{_W}{{0,2}}?(?:못 ?쉬|안 ?쉬|가쁘|가빠|가쁜|헐떡|차[하 ]|차요|거칠|거친|힘들|몰아|막히|막혀|멎|멈)",
        rf"숨[을이도은는]? ?{_W}{{0,1}}?(?:편하|편안하|고르|쉬)지 ?{_W}{{0,1}}?(?:않|못)",
        r"숨[을이도은는]? ?쉬(?:는|기|질|지)[^.!?]{0,14}(?:힘들|힘든|어려|이상|거칠|거친|버거|못|않|불편|가빠|빨라)", r"숨 ?소리[^.!?]{0,12}(?:거칠|거친|이상|쌕|그르|들려|들리|나요|커|크)",
        r"숨[을이]? ?(?:쉴|쉬(?:는|면)) ?(?:때|데|서)?[^.!?]{0,16}(?:꼬리|소리|까딱|들썩|벌리|벌려)",
        r"호흡[^.!?]{0,10}(?:곤란|가빠|가쁘|빠르|빨라|힘들|거칠|이상|불규칙|없|안|멈|멎)", r"쌕쌕|쌔액|그르렁|그렁그렁|헐떡|헥헥|켁켁|개구 ?호흡|꼬리[^.!?]{0,20}(?:까딱|위아래|들썩)",
        r"\b(?:hard|struggl\w{1,4}|trouble|difficult\w{0,2}|can['’]?t|cannot|labou?red|gasp\w{0,3}|heav(?:y|ily))[^.!?]{0,14}\bbreath(?!able)\w{0,4}",
        r"\bbreath(?!able)\w{0,4}[^.!?]{0,24}(?:\bhard|heav|\bfast|weird|funny|loud|trouble|labou?red|difficult|open|rapid|nois|shallow|click|strange|quick)",
        r"(?:n['’]?t|\bnot|\bstopped|\bno longer|\bbarely|\bhardly) (?:think (?:he|she|it)(?:['’]?s| is) )?(?:really |even |properly )?breath(?!able)\w{0,4}",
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
        r"红色的?(?:东西|液体)[^。！？]{0,6}(?:滴|流)", r"流血|出血|(?:有|是|全是|都是|滴|冒|渗|出了?点?|止不?住|没止住?)血(?!缘|统|羽|常规|检|压|型)|血[^。！？]{0,10}又(?:流|出|冒|渗)|血(?:止不|没|流|一直|不停|又|停)|止血|淌血"),
    "seizure": _any(
        r"\bon (?:his|her|its|their) (?:side|back)\b", r"(?:옆으로|배를 보이고) ?누",
        rf"옆으로 ?{_W}{{0,1}}?(?:누워|쓰러|넘어)|멍(?:해|하|한)(?!멍)|(?:불러도|건드려도)[^.!?]{{0,12}}(?:가만|안 ?움직|그대로|꼼짝)|만져도[^.!?]{{0,12}}(?:안 ?움직|꼼짝|반응)",
        rf"발작|경련|경기를 ?(?:해|하|일으|했)|기절|실신|의식[이을도]? ?{_W}{{0,1}}?(?:없|잃|흐|못)|쓰러(?:졌|져|진|지)|축 ?(?:늘어|처져서 안)|(?:반응|미동)[이도을]? ?{_W}{{0,1}}?없"
        rf"|몸을? ?(?:부들부들|뒤틀)|부들부들|눈[이을]? ?뒤집|(?:안|못) ?(?:깨어|일어나)",
        r"\b(?:lying|laying|lies|laid out|found|flat|rolled|flipped|flopped)\b[^.!?]{0,24}\bon (?:his|her|its|their) (?:side|back)\b",
        r"\b(?:shaking uncontrollably|out cold|not waking)\b|\b(?:tap|poke|touch|nudge)\w{0,3}[^.!?]{0,14}\bnothing\b",
        r"\b(?:seizure\w{0,2}|seizing|seized up|convuls\w{1,5}|collaps\w{1,4}|unconscious|unresponsive|faint(?:ed|ing)|passed out|twitching|limp|lifeless)\b|keeled over"
        r"|\b(?:having|had|has|have|took|into) (?:a |some |another )?(?:(?!good|better|right|snug|tight|perfect|nice)\w{1,10} )?fits?\b(?! (?:for|in|into|through))",
        rf"(?:\bnot|n['’]?t|stopped|won['’]?t) (?:respond\w{{0,3}}|react\w{{0,3}}|mov(?:e|ing)|wak(?:e|ing))\b",
        r"抽抽|一抽一抽|抽了(?:好)?几下|全身[^。！？]{0,4}抽|侧躺|四脚朝天|翻白眼|(?:碰|叫|推|喊)它?[^。！？]{0,6}(?:不动|没动静|不理|不醒)|昏过去|晕过去",
        r"抽搐|抽筋|痉挛|癫痫|晕倒|昏迷|昏倒|倒下(?!来的?水)|倒在(?:笼|地|底|那|里面|窝)|瘫(?:软|倒)|软趴趴|(?:没(?:有)?|无)(?:了)?(?:任何|什么)?反应|叫不醒|不省人事|僵(?:硬|直)"),
    "balance": _any(
        r"(?:고개|머리)[가를이]? ?(?:\S{1,12} ){0,2}?(?:기울|갸우뚱)|빙글빙글", r"\btilt\w{0,3}[^.!?]{0,10}\bhead\b|\bhead\b[^.!?]{0,16}\b(?:tilt\w{0,3}|sideways|to one side)\b|\bwobbl\w{1,3}\b|\bspinning\b",
        r"歪(?:着)?(?:头|脖|脑袋)|(?:头|脖子|脑袋)[^。！？]{0,8}(?:歪|斜)|打转|晃来晃去|摇摇晃晃|转圈",
        rf"(?:균형|중심)[을이도]? ?{_W}{{0,2}}?(?:못|잃|안 ?(?:잡|맞)|이상|힘들|어려|무너)|비틀|휘청|어지러|(?:고개|머리|목)[가를이도]? ?{_W}{{0,2}}?(?:돌아가|돌아간|돌아갔|꺾|비스듬|삐딱|꼬여|꼬였)|사경|뱅글뱅글",
        r"\b(?:los\w{1,3}|lost|off|no|poor|can['’]?t|cannot|n['’]?t|trouble|bad|problems? with) (?:\w{1,10} ){0,2}balanc\w{1,3}\b(?! \w{0,10} ?(?:diet|meal|food|nutri))|\b(?:unbalanced|off[- ]balance)\b(?! (?:diet|meal))",
        r"\b(?:stagger\w{0,3}|dizzy|unsteady|tipping over|walking in circles)\b|\bstumbl\w{1,3}\b(?! (?:up)?on| across)|\b(?:head|neck)\b[^.!?]{0,16}(?:twist|crooked|upside|stuck to)|\btwisted neck\b",
        r"失去平衡|平衡[^。！？]{0,3}(?:不|失|差)|(?:掌握|保持)不(?:了|好|住)平衡|站不稳|东倒西歪|(?:头|脖子|脑袋)[^。！？]{0,8}(?:扭着|正不过来|转不回|拧着)|斜颈"),
    "on_floor": _any(
        r"(?:횃대|홰)(?:에|를) ?(?:\S{1,12} ){0,2}?안 ?(?:앉|올라)", r"\bwon['’]?t (?:go|sit|get|step|perch)\b[^.!?]{0,14}\bperch", r"不(?:肯|愿意|喜欢)?(?:上|站)[^。！？]{0,3}(?:栖木|站杆)",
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
        r"想(?:下|生)蛋|要下蛋",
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

# 일상에서도 흔히 하는 말. 같은 문장에 오른쪽의 말이 있으면 "혹시"다.
_WEAK = {
    "not_eating": [(
        _any(r"(?<![가-힣])(?:안|못) ?먹(?!이|으면 ?안)", rf"{_NT} (?:been |even |really |just |to |want(?:ed)? to |being )*(?:eat(?:en|ing)?|ate|touch(?:ed|ing)?)\b", r"(?:不|没有?|拒绝)(?:怎么|太)?(?:肯|愿意|想|再|爱|喜欢)?(?:吃|进食)(?!完|撑|惯)"),
        _any(r"먹는 ?(?:음식|거|것|게|채소|과일|식물|간식|씨앗)|(?:당근|사과|채소|야채|과일|상추|케일|브로콜리|고추|피망|바나나|포도|딸기|오이|펠렛|펠릿|알곡|간식|영양제|비타민|오징어뼈|계란)[은는을를]? ?(?:\S{1,12} ){0,2}?(?:안|못) ?먹|편식",
             r"\b(?:what|which|foods?|things|list|parrots|birds|budgies|cockatiels|lovebirds|conures)\b[^.!?]{0,40}\b(?:can(?:['’]?t| ?not)|should(?:n['’]?t| not)|must(?:n['’]?t| not)|not (?:safe|allowed)|never)\b"
             r"|\b(?:eat(?:ing|en)?|touch(?:es|ed|ing)?)\b (?:\w{1,10} ){0,3}?(?:veg\w{0,8}|greens|carrots?|fruits?|pellets?|broccoli|kale|spinach|apples?|bananas?|peppers?|chop|lettuce|berries|grapes?|corn|peas|cucumber|egg|cuttlebone|nuts)\b|\bpick(?:y|ier)\b",
             r"不(?:能|可以|该|应该|要|宜)吃|吃(?:青菜|蔬菜|菜|水果|苹果|胡萝卜|滋养丸|西兰花|玉米|香蕉|葡萄|黄瓜|菠菜|鸡蛋|蛋黄|墨鱼骨|生菜|坚果|瓜子)|挑食|哪些|什么(?:东西|食物|水果|蔬菜)?(?:不能|能)"))],
    "cannot_use_limb": [
        (_any(r"못 ?날|날지 ?(?:를 )?못|안 ?날", r"(?:can['’]?t|cannot|unable to|won['’]?t|not|n['’]?t|stopped|barely) (?:\w{1,8} ){0,2}fly(?:ing)?\b", r"飞不(?:起|了|动)|不会飞|不能飞|不飞"),
         _any(r"윙 ?컷|윙 ?클|클리핑|컷팅|커팅|잘랐|잘라|자른|연습|훈련", r"\b(?:clip\w{0,4}|trim\w{0,4}|(?:wings?|feathers?) (?:are |were |is )?cut|fledg\w{0,4}|learn\w{0,3}|teach\w{0,3})\b", r"剪羽|剪了|剪过|剪翅|学飞|教")),
        (_any(r"한 ?(?:발|다리)로 ?(?:서|만)|(?:발|다리)를? ?들고", r"\b(?:holds?|holding|keeps?) (?:it|(?:his|her|its|one) (?:foot|leg)) up\b|\bon one (?:leg|foot)\b", r"单脚站|缩着(?:一只)?脚"),
         _any(r"자요|잘 ?때|자고|졸|잠|쉴 ?때", r"\b(?:sleep\w{0,3}|nap\w{0,4}|rest\w{0,3}|asleep|relax\w{0,3}|night)\b", r"睡|休息|打盹"))],
}

# 그 일이 없다는 말. 부정이 바로 붙은 것만 지우고 찾는다.
_NOT = _any(
    r"(?<![가-힣])(?:피|출혈|토|구토|발작|경련)[는은을를도가이]? ?(?:하나도 |전혀 )?(?:안 ?(?:나|났|해|했|하|보|묻)\S{0,3}|없\S{0,3}|(?:나|하)지(?:는|도)? ?않\S{0,3})|(?:비틀|휘청|헐떡|절뚝)(?:거리|이)지(?:는|도)? ?않\S{0,3}",
    r"\b(?:no|not|never|without|isn['’]?t|wasn['’]?t|doesn['’]?t|didn['’]?t)(?: (?:any|been|actually|really))? (?:blood|bleed\w{0,3}|limp\w{0,3}|pant\w{0,3}|gasp\w{0,3}|wheez\w{0,3}|wobbl\w{0,3}|vomit\w{0,3}|throw(?:ing)? up|seiz\w{0,4})\b",
    r"(?:没(?:有)?|不|未)(?:再|怎么)?(?:流血|出血|喘(?!气)|呕吐|吐|瘸|抽搐)")
# 새가 아니라 물건이나 깃털이 떨어졌다는 말
_THING_FELL = _any(
    r"(?:깃털|털|깃|솜털|비듬|식욕|입맛|기운|체중|몸무게|온도|체온|사료|먹이|모이|간식|씨앗|씨|껍질|펠렛|펠릿|알곡|장난감|그릇|통|나사)[이가은는도을를]? ?"
    r"(?:(?:좀|많이|자꾸|계속|너무|다|조금씩|하나씩|매일|바닥에|요즘|어제|오늘|하루에|며칠|전부터|또|다시|[한두세네열몇]|\d{1,3} ?개씩?|개씩?|장씩?) ?){0,4}떨어(?:지|졌|져|진|질)\S{0,2}(?![^.!?]{0,12}(?:맞[았아]|부딪|깔|다쳤|다친))"
    r"|떨어진 ?(?:깃털|깃|털|솜털|씨앗?|사료|먹이|모이|펠렛|펠릿|알곡|부스러기|음식|간식|장난감|껍질|변|똥)\S{0,2}",
    r"\b(?:feathers?|down|fluff|toys?|seeds?|food|bowls?|cups?|perch(?:es)?|pellets|temperature|weight)(?: (?:is|are|has|have|keeps?|just|all|always|kept|again)){0,3} (?:fell|falls?|falling|fallen|dropped)\b(?![^.!?]{0,30}\b(?:him|her|his|it|bird|top|with|while)\b)"
    r"|\b(?:fell|falling|falls?|fallen) (?:asleep|in love)\b|\bknocked over (?:his|her|the|its) (?:bowl|cup|water|food|toy|dish)",
    r"(?:羽毛|绒毛|毛|羽|玩具|饲料|粮食?|食物|谷壳|瓜子|食盒|食盆|水盆|滋养丸)(?:昨天|今天|刚才|都|一直|总是|老是|会|全|又|经常|大量|不停地?|开始|每天|容易|也|很){0,3}(?:掉|落)[下到在落得了光]{0,2}|掉(?:毛|羽|绒)")

# 이것만으로는 무슨 일인지 알 수 없지만, 말했다면 "혹시"다. 경우를 나누지 않고 이름만 적는다.
_HINT = {
    "breathing": _any(r"(?<![가-힣])숨(?!기|겨|어|바|은|긴)|호흡", r"\bbreath(?!able)\w{0,4}|\bstruggling\b", r"呼吸|喘"),
    "bleeding": _any(r"(?<![가-힣])피(?:[가도는를]|(?= ))|출혈", r"\b(?:blood|bled|bleed\w{0,3}|gush\w{0,3})\b", r"血"),
    "fall": _any(r"떨어[지졌져진질]|넘어[지졌져진]|부딪", r"\b(?:fell|fall(?:s|ing|en)?|hit(?:s|ting)?|crash\w{0,3})\b", r"掉|摔|撞|砸"),
    "seizure": _any(r"(?<![가-힣])죽(?:어|을 ?것|는다|겠)", r"\bdying\b", r"快死"),
    "balance": _any(r"고개[를도]? ?못|못 ?가누|못 ?가눠|고꾸라", r"\b(?:can['’]?t|cannot)\b[^.!?]{0,14}\bhead\b|\btoppl\w{1,3}\b", r"头[^。！？]{0,3}不起"),
    "animal_bite": _any(r"공격|(?<![가-힣])쪼(?!개|그|금)", r"\battack\w{0,3}\b", r"啄"),
    "injury": _any(r"깔고 ?앉", r"\bsat on\b", r"坐到"),
    "droppings_fewer": _any(r"不[^。！？]{0,10}拉(?!肚|伸)"),
    "crop_not_emptying": _any(r"소낭|모이 ?주머니", r"\bcrop\b", r"嗉囊|嗉子"),
}

# 피가 멈췄다고 분명히 말했는가. 다시·계속·아니라는 말이 어디에든 있거나, 그 뒤에 피나 지금을 말하면 아니다.
_STOPPED = _any(
    r"(?:피|출혈)[^.!?]{0,24}(?:멈췄|멈춘|멎었|멎은|그쳤)|(?:멈췄|멎었|그쳤)(?:어|습|는데|고|네)|지혈(?:됐|되었|은 ?됐|했)", r"\b(?:bleeding|blood|bled)\b[^.!?]{0,40}\b(?:stopped|clotted)\b|\bstopped (?:the )?bleeding\b",
    r"血[^。！？]{0,8}(?:止住|已经止|停了|不流了)|止住了?血|已经止血|止住了")
_NOT_STOPPED = _any(
    r"(?:안|못) ?(?:멈|멎|그치|그쳤|지혈)|지(?:를|는|가|도)? ?(?:않|못)|다시|또|계속|자꾸|아직|여전|반복|다가|조금씩|(?:멈췄|멎었|그쳤)다 |싶더니|방금|(?<![가-힣])막 |조금 ?전|줄 ?알|멈춘 ?(?:줄|건지|건가)|(?:멈췄|멎었)(?:나|는지|을까|다가|나요)",
    r"n['’]?t\b|\b(?:not|never|again|still|keeps?|kept|start\w{0,3}|restart\w{0,3}|came back|coming back|comes back|hasnt|wont|if it|but then|on and off|just|moments? ago|cannot|no)\b", r"刚|没(?:有)?(?:完全)?(?:止|停)|止不住|不停|不止|又|再|还在|还是|仍|反复|一直|开始流|没止|时不时")
_STILL = _any(
    r"(?<![가-힣])피(?!곤|부|하|망)|흐르|흘러|흥건|뚝뚝|새어|지금|현재", r"\b(?:blood\w{0,2}|bled|bleed\w{0,3}|drip\w{0,4}|pour\w{0,3}|ooz\w{0,3}|flow\w{0,3}|leak\w{0,3}|now|currently)\b", r"血|流|滴|渗|冒|现在")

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


class Words(NamedTuple):
    now: list[str]    # 알아들은 증상. judgment_signs의 코드이고, 증상이 아닌 AGAIN과 HOT이 함께 있을 수 있다
    maybe: list[str]  # 증상의 낱말은 있었지만 아니라는 말이나 일상의 말과 함께 있어 알 수 없는 것


def hear(text: str) -> Words:
    text = text[:_MAX_LENGTH]
    said = _NOT.sub(" , ", text)
    now, maybe = [], []
    for code, words in _WORDS.items():
        clear = _THING_FELL.sub(" , ", said) if code == "fall" else said
        weak = [(words, everyday) for words, everyday in _WEAK.get(code, ()) if words.search(text)]
        if words.search(clear) or any(
                words.search(sentence) and not everyday.search(sentence)
                for words, everyday in weak for sentence in _SENTENCES.findall(clear)):
            now.append(code)
        elif weak or clear != text and words.search(text) or code in _HINT and _HINT[code].search(text):
            maybe.append(code)
    if _BLOOD.search(text) and (stopped := _STOPPED.search(text)):
        now = [code for code in now if code != "bleeding"]
        if _NOT_STOPPED.search(text) or _STILL.search(text, stopped.end()):
            now.insert(0, "bleeding")
            maybe = [code for code in maybe if code != "bleeding"]
        else:
            now.insert(0, "bleeding_stopped")
            maybe = [*dict.fromkeys(["bleeding", *maybe])]
    if "vomiting" in now and _AGAIN.search(text) and not _COURTSHIP.search(text):
        now.append(AGAIN)
    if _HOT.search(text):
        now.append(HOT)
    return Words(now, maybe)


def signs_in(text: str) -> list[str]:
    return hear(text).now
