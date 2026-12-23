"""보호자가 쓴 글에서 지금 병원에 가야 하는 증상을 낱말로 알아듣는다. AI를 부르지 않는다.

AI가 놓쳐도 병원에 연락하라는 말이 나가고, 하면 안 되는 응급 안내(따뜻하게, 먹이를 가까이)가 나가지 않게 하는
안전망이다. 증상과 단계는 judgment_signs의 표에 있고 여기에는 그 증상을 말하는 낱말만 있다. 판단 카드에는 쓰지 않는다.

없는 증상을 들었다고 하면 "위급하면 연락하세요"가 한 번 더 나올 뿐이고, 놓치면 안내가 빠진다. 그래서 넓게 듣는다.
처음 보는 글에서 얼마나 놓치는지는 test_judgment_signs에 적혀 있다.
"""
import re


def _any(*patterns: str) -> re.Pattern:
    return re.compile("|".join(patterns), re.IGNORECASE)


_POISONS_KO = (r"(?:초콜릿|초콜렛|아보카도|(?<![가-힣])술|맥주|소주|와인|담배|꽁초|양파|마늘|커피|카페인|살충제|농약|쥐약|락스|세제|소독제|소독약|페인트|납|건전지|배터리"
               r"|나프탈렌|방향제|본드|접착제|사람 ?약|타이레놀|진통제|화분|잎사귀|소금|니켈|구리|동전)")
_POISONS_EN = (r"(?:chocolate|avocado|alcohol|beer|wine|cigarettes?|tobacco|onions?|garlic|coffee|caffeine|insecticide|pesticide|bug spray"
               r"|bleach|detergent|disinfectant|cleaner|paint|lead|zinc|batter(?:y|ies)|glue|poison\w*|toxic|tylenol|advil|ibuprofen|pills?|house ?plants?|lily|lilies|salt)")
_POISONS_ZH = r"(?:巧克力|牛油果|鳄梨|酒|烟头|香烟|烟草|洋葱|大蒜|咖啡|杀虫剂|农药|老鼠药|漂白|洗洁精|消毒液|消毒水|油漆|电池|胶水|毒|人(?:吃|用)的药|止痛药|盆栽|绿萝|盐)"

_WORDS = {
    "breathing": _any(
        r"呼噜|吭哧|憋得慌",
        r"숨[을이도]? ?(?:\S+ ){0,2}?(?:못 ?쉬|가쁘|가빠|가쁜|헐떡|차[하 ]|차요|거칠|거친|힘들|몰아|막히|막혀)",
        r"숨 ?쉬(?:는|기|질|지)[^.!?]{0,14}(?:힘들|힘든|어려|이상|거칠|거친|버거|못|불편)", r"숨 ?소리[^.!?]{0,12}(?:거칠|거친|이상|쌕|그르|들려|들리|나요|커|크)",
        r"숨 ?(?:쉴|쉬(?:는|면)) ?(?:때|데|서)?[^.!?]{0,16}(?:꼬리|소리|까딱|들썩|벌리|벌려)", r"(?:입|부리)[을를]? ?(?:\S+ )?벌(?:리고|린 ?채|려서)",
        r"호흡[^.!?]{0,10}(?:곤란|가빠|가쁘|빠르|빨라|힘들|거칠|이상|불규칙)", r"쌕쌕|쌔액|그르렁|그렁그렁|헐떡|헥헥|개구 ?호흡|꼬리[^.!?]{0,8}까딱",
        r"(?:hard|struggl\w+|trouble|difficult\w*|can['’]?t|cannot|labou?red|gasp\w*|heav(?:y|ily))[^.!?]{0,14}\bbreath\w*",
        r"\bbreath\w*[^.!?]{0,24}(?:hard|heav|fast|weird|funny|loud|trouble|labou?red|difficult|open|rapid|noisy|shallow|click|strange|quick)",
        r"\b(?:gasp|wheez|pant)\w*|\btail[^.!?]{0,10}(?:bob|pump|flick)\w*|\b(?:out|short) of (?:breath|air)|open[- ]?(?:mouth|beak)|(?:mouth|beak)[^.!?]{0,10}(?:hanging |wide )?open",
        r"呼吸[^。！？]{0,14}(?:困难|急促|快|费力|吃力|重|声|不畅|不过来|不了|怪|奇怪)", r"喘|张(?:着|开)?(?:大)?(?:嘴|口)|上不来气|尾巴[^。！？]{0,8}(?:一翘|上下|一点一点|一抖|一动)|憋气"),
    "bleeding": _any(
        r"빨간 ?(?:게|것이|물)[^.!?]{0,12}(?:떨어|흐르|나와|묻)",
        r"\b(?:still|keeps|kept) dripping\b|\bred all over\b|\b(?:broke\w*|snapped|damaged|ripped)\b[^.!?]{0,16}blood feather",
        r"红色的?(?:东西|液体)[^。！？]{0,6}(?:滴|流)",
        r"(?<![가-힣])피[가도]? ?(?:\S+ ){0,2}?(?:나(?!지)|났|흐르|흘|흥건|멎지|멈추(?:지|질)|안 ?(?:멈|멎)|뚝|떨어|묻|맺|철철|보여)", r"출혈|지혈|피투성이|핏자국|피범벅",
        r"\bble(?:ed\w*|d)\b|\bblood\b(?![- ]?(?:red|feather|test|work))", r"流血|出血|(?:有|是|全是|都是|滴|冒|渗)血|血(?:止不住|流|一直|不停)|止血"),
    "seizure": _any(
        r"옆으로 ?(?:\S+ )?누워|멍(?:해|하|한)|(?:불러도|건드려도|만져도)[^.!?]{0,12}(?:가만|안 ?움직|그대로|꼼짝)",
        r"\b(?:on (?:his|her|its|their) (?:side|back)|shaking uncontrollably|out cold|not waking)\b|\b(?:tap|poke|touch|nudge)\w*[^.!?]{0,14}\bnothing\b",
        r"抽抽|全身[^。！？]{0,4}抽|侧躺|四脚朝天|翻白眼|(?:碰|叫|推)它[^。！？]{0,6}(?:不动|没动静|不理)",
        r"발작|경련|경기를|기절|실신|의식|쓰러(?:졌|져|진|지)|축 ?(?:늘어|처져서 안)|(?:반응|미동)[이도을]? ?(?:\S+ )?없|몸을? ?(?:부들부들|뒤틀)|부들부들|눈[이을]? ?뒤집|(?:안|못) ?(?:깨어|일어나)",
        r"\b(?:seiz\w+|convuls\w+|collaps\w+|unconscious|unresponsive|faint(?:ed|ing)?|passed out|twitching|limp|lifeless)\b|\bfits?\b(?! in)|keeled over"
        r"|(?:not|n['’]?t|stopped|won['’]?t) (?:respond\w*|react\w*|mov(?:e|ing)|wak(?:e|ing))",
        r"抽搐|抽筋|痉挛|癫痫|晕倒|昏迷|昏倒|倒下|倒在|瘫(?:软|倒)|(?:没(?:有)?|无)(?:了)?(?:任何|什么)?反应|叫不醒|不省人事|僵(?:硬|直)"),
    "balance": _any(
        r"(?:脑袋|头|脖子)[^。！？]{0,8}歪",
        r"균형|중심[을이]? ?(?:\S+ )?(?:못|잃|안)|비틀|휘청|어지러|(?:고개|머리|목)[가를이]? ?(?:\S+ ){0,2}?(?:기울|갸우뚱|돌아가|꺾|비스듬|삐딱)|사경|빙글빙글|뱅글뱅글",
        r"\b(?:balanc\w+|wobbl\w+|stagger\w*|dizzy|unsteady|tipping over|stumbl\w+)\b|\bhead\b[^.!?]{0,16}(?:tilt|twist|sideways|to one side|crooked|upside)|tilt\w*[^.!?]{0,10}head|walking in circles|spinning",
        r"平衡|站不稳|摇摇晃晃|东倒西歪|歪(?:着)?(?:头|脖)|(?:头|脖子)[^。！？]{0,6}(?:歪|斜|扭|转)|打转|晃来晃去"),
    "on_floor": _any(
        r"(?:횃대|홰|봉)[^.!?]{0,20}(?:못|안) ?(?:버티|있|앉|잡)|(?:밑|아래)(?:으로|에만?|에서만?)[^.!?]{0,8}(?:내려와|앉|웅크|있)",
        r"(?:grip|hold|stay|balance|get)\b[^.!?]{0,14}\bperch|\b(?:ends? up|stuck|stays?)\b[^.!?]{0,10}\bdown\b|\bdown on the (?:paper|tray|grate|floor)",
        r"(?:一直|总|老)(?:是)?(?:在|待在|缩在)(?:下面|底下)",
        r"(?:바닥|밑바닥|구석)(?:에만?|에서만?)? ?(?:\S+ ){0,2}?(?:앉|내려(?:와|가) ?(?:\S+ )?있|웅크|엎드|누워|누웠|붙어|안 ?올라|못 ?올라)|(?:바닥|구석)에서?만 ?(?:\S+ )?있|바닥에 (?:계속|가만히|종일|하루 ?종일)[^.!?]{0,6}있", r"(?:횃대|홰|봉|나뭇가지)[에를도에서]* ?(?:\S+ ){0,2}?(?:못|안) ?(?:\S+ ?)?(?:앉|올라|잡|서|있)|(?:횃대|홰|봉)[^.!?]{0,10}(?:떨어|미끄러)|주저앉",
        r"\b(?:floor|bottom)\b[^.!?]{0,20}(?:cage|enclosure)|\bcage (?:floor|bottom)\b|(?:sitting|sits|lying|huddled|staying|stays|sat|laying)[^.!?]{0,14}(?:floor|bottom|ground)|(?:can['’]?t|cannot|won['’]?t|unable to|not|n['’]?t|fall\w* off)[^.!?]{0,14}\bperch",
        r"(?:笼底|笼子底|底部|地上|地板|角落)[^。！？]{0,8}(?:趴|蹲|坐|待|躺|不动|不上)|(?:趴|蹲|坐|待|躺|缩)在?[^。！？]{0,5}(?:笼底|笼子底|底部|底下|底|地上|地板)|(?:站|抓|上)不(?:上|住|了|到)[^。！？]{0,5}(?:栖木|站杆|站棍|杆|架)|(?:栖木|站杆|站棍|杆)[^。！？]{0,8}(?:站不|抓不|上不|掉)"),
    "not_eating": _any(
        r"(?:밥|먹이|사료|모이)(?: ?그릇|통)?[이가은는]? ?(?:\S+ ){0,3}?(?:그대로|안 ?줄|줄지)|(?:간식|씨|사료|먹이|밥|줘도)[^.!?]{0,16}(?:고개를 ?돌|외면|쳐다도|거들떠)",
        r"\b(?:bowl|dish|cup|food|seeds?)\b[^.!?]{0,14}\b(?:still )?(?:full|untouched|exactly the same|hasn['’]?t moved)\b|\bturns? (?:away from|(?:his|her|its) (?:head|beak) away|down)\b|\b(?:off|uninterested in|ignor\w+|no interest in) (?:his |her |its |the )?(?:food|seeds?|treats|millet)",
        r"(?:食盆|食盒|饭碗|碗|饲料|谷子|粮|小米)[^。！？]{0,12}(?:没动|没少|原样|还是满|一点没|纹丝)|(?:扭头|转头|闭着嘴)[^。！？]{0,6}(?:不|就走)",
        r"(?:밥|먹이|사료|모이|간식|아무 ?것도|하나도|전혀|아예|통|일절|입도|입에도)[을를도은는에]? ?(?:\S+ ){0,3}?(?:안|못) ?(?:먹|대|건드)", r"(?<![은는을를] )(?<!잘 )(?<![가-힣])(?:안|못) ?먹(?!이|었던)", r"(?:먹지[를도]? ?(?:\S+ )?(?:않|못|안)|먹질 ?(?:않|못|안)|입에 ?도? ?(?:안|대지)|입도 ?(?:안|대지)|굶|단식|식음|거식|손도 ?안 ?대)",
        r"(?:not|n['’]?t|stopped|refus\w+|won['’]?t|hasn['’]?t|no longer|quit)[^.!?]{0,14}\b(?:eat\w*(?! (?:\w+ ){0,2}(?:veg\w*|greens|carrots?|fruits?|pellets|broccoli))|ate|food|touch\w*[^.!?]{0,12}(?:food|bowl|seed))|\b(?:no appetite|zero appetite|starving)\b|haven['’]?t seen (?:him|her|it) eat|(?:bowl|food|seeds?)[^.!?]{0,16}untouched|ate nothing|eaten nothing|eating nothing|nothing[^.!?]{0,10}\beat",
        r"(?:不|没|没有|都不|拒绝|停止)(?:怎么)?(?:肯|愿意|想|再)?(?:吃|进食|碰|动)(?!完|青菜|蔬菜|菜|水果|苹果|胡萝卜|滋养丸)|绝食|拒食|没(?:有)?胃口|一口(?:都|也|没)[^。！？]{0,4}|粒米未进"),
    "cannot_swallow": _any(
        r"(?:물|먹이|사료|먹은|음식)[^.!?]{0,16}(?:도로|다시|그대로|다) ?(?:흘러|흘리|나와|뱉|새어)",
        r"\b(?:dribbl\w+|spill\w*|runs?|falls?|drops?|comes?)\b[^.!?]{0,14}\b(?:back out|out of (?:his|her|its) (?:beak|mouth))\b|\bthroat\b[^.!?]{0,20}(?:n['’]?t|not|block\w*|stuck|swollen)",
        r"(?:又|都|全|直接)(?:从[^。！？]{0,4})?(?:流|漏|掉)(?:了)?出来|喉咙[^。！？]{0,6}(?:堵|卡|肿)",
        r"삼키(?:지|질|기)[^.!?]{0,8}(?:못|않|힘들|어려)|못 ?삼키|안 ?넘어가|넘기(?:지|질)[^.!?]{0,4}(?:못|않)|목에 ?(?:\S+ )?(?:걸|막)|사레",
        r"\bswallow\w*|\b(?:chok|gag)\w*|stuck in (?:his|her|its|the) (?:throat|neck)|won['’]?t go down",
        r"(?:咽|吞)[^。！？]{0,4}不(?:下|进|了)|吞咽|(?:难以|无法|不能)[^。！？]{0,3}(?:咽|吞)|(?:卡|噎)(?:在|住|着|到)"),
    "poison": _any(
        r"(?:초콜릿|초콜렛|아보카도|양파|마늘|커피|담배|꽁초|살충제|농약|세제|락스|페인트|배터리|화분|(?<![가-힣])술)[^.!?]{0,20}(?:먹(?:었|은|어 ?버|고 ?(?:있|나))|삼켰|핥|쪼|갉|뜯|마셨|마신)",
        _POISONS_KO + r"[을를이가도에]? ?(?:\S+ ){0,3}?(?:먹(?:었|은|어 ?버|고)|삼켰|핥|쪼았|쪼아|갉|물었|뜯|마셨|마신|뿌렸|뿌리|맡|들이|닿|칠)", r"(?:연기|가스|매연|유독|독성|테프론|테플론|코팅)[^.!?]{0,24}(?:마셨|맡|들이|났|나서|나고|찼|가득|탔|태|냄새|과열|올라)", r"(?:프라이팬|후라이팬|냄비|에어 ?프라이어)[^.!?]{0,14}(?:탔|태웠|태워|타서|과열|연기)|중독|독[을이]? (?:먹|퍼)|(?:헤어 ?)?스프레이[^.!?]{0,10}(?:뿌|맡|맞)|잘못 ?(?:먹|삼)|이물질?[을를]? ?(?:먹|삼)",
        r"\b(?:ate|eaten|eating|swallowed|chewed|chewing|licked|drank|got into|nibbled|ingested|bit into|chomped)\b[^.!?]{0,30}" + _POISONS_EN,
        r"\b(?:fumes?|smoke|teflon|non-?stick|ptfe|gas leak|aerosol|hair ?spray|air freshener|febreze)\b|\bpoison(?:ed|ing)\b|sprayed[^.!?]{0,24}(?:near|room|next|around)|(?:pan|pot|skillet)[^.!?]{0,14}(?:burn|smok|overheat)",
        r"(?:吃|吞|舔|啃|喝|咬|误食)(?:了|到|掉|下)?[^。！？]{0,8}" + _POISONS_ZH + r"|" + _POISONS_ZH + r"[^。！？]{0,8}(?:被它|给它)?(?:吃|吞|舔|啃|喝|咬)(?:了|掉|下)", r"(?:油烟|浓烟|烟雾|煤气|不粘锅|不沾锅|特氟龙|发胶|喷雾|香薰|蚊香|甲醛|二手烟)|中毒|误食|吸(?:入|到|了)[^。！？]{0,6}(?:烟|气|粉)|(?:锅|糊)[^。！？]{0,6}(?:冒烟|烧干|烧焦|烧糊)"),
    "animal_bite": _any(
        r"(?:말티즈|푸들|리트리버|진돗개|시바|치와와|포메|비숑|코숏|댕이)[^.!?]{0,20}(?:물|할퀴|입|덮)",
        r"\b(?:terrier|husky|retriever|shepherd|poodle|bulldog|lab|labrador|beagle|chihuahua|dachshund|corgi|spaniel|tabby|siamese)\b[^.!?]{0,40}\b(?:bit|bite|grabbed|mouth|paw|scratch\w*|pounced|caught|swiped|snapped)|\b(?:in|from) (?:his|her|its|the) (?:mouth|jaws|teeth)\b",
        r"(?:泰迪|哈士奇|柯基|金毛|布偶|橘座|拉布拉多|边牧|博美)[^。！？]{0,10}(?:咬|抓|挠|扑|叼|拍)|(?:牙印|爪印)",
        r"(?:고양이|냥이|(?<![가-힣\d])개(?=한테|에게|가|랑)|강아지|멍멍이|댕댕이|쥐|햄스터|페럿|다른 ?새|족제비)(?:한테|에게|가|이|랑|들이|들한테)?[^.!?]{0,20}(?:물(?:렸|려|린|었|고)|할퀴|할퀸|긁|덮(?:쳤|쳐)|공격|발톱|낚아|입에)",
        r"\b(?:cat|dog|kitten|puppy|kitty|ferret|rat|hawk|other bird)\b[^.!?]{0,40}\b(?:bit|bite|bitten|scratch\w*|attack\w*|grabbed|got (?:him|her|it|hold)|pounced|caught|swiped|swatted|claw\w*|in (?:his|her|its) mouth|snapped|chomped)\b|\b(?:bit|bitten|scratched|attacked|grabbed|mauled|clawed)\b[^.!?]{0,14}\bby\b[^.!?]{0,14}(?:cat|dog|kitten|puppy|animal|ferret|bird)",
        r"(?:猫|狗|小狗|小猫|老鼠|仓鼠|别的鸟|另一只)[^。！？]{0,10}(?:咬|抓|挠|扑|叼|拍)|被[^。！？]{0,6}(?:咬|抓伤|叼)"),
    "fall": _any(
        r"머리[를을]? ?(?:\S+ )?(?:쳤|쳐|때렸|부딪)",
        r"\b(?:tumbled|knocked (?:off|down|over|into)|hit by|landed (?:hard|badly))\b",
        r"(?:떨어(?:졌|져|진|지면서)|추락|낙조|굴러)(?!지)|(?:유리|창문|벽|거울|천장|문|선풍기|머리)[에를을이가]?[^.!?]{0,12}(?:부딪|박(?:았|고|아|은)|쿵|충돌|받았)|부딪(?:혔|쳤|혀|쳐|힌|친)|머리[를을]? ?(?:\S+ )?(?:다쳤|맞|찧)|밟(?:혔|았|힌)|(?:문|틈)[에]? ?(?:\S+ )?(?:끼|낑)",
        r"\b(?:fell|fallen|falling|crash\w*|slammed|smack\w*|bonk\w*|banged|collided|flew (?:straight |right |full speed )?into|flown into|hit (?:his|her|its|the|a) (?:head|window|wall|mirror|glass|door|ceiling|fan)|dropped (?:him|her|it)|stepped on|head (?:injury|trauma)|concussion|ran into)\b",
        r"(?:摔|掉(?:下|到|在|落)|坠落|跌)(?:了|下来|下|到|落|在|伤)?|撞(?:到|上|了|在|玻璃|墙|窗|头)|磕(?:到|了|头)|(?:砸|夹|踩)(?:到|了|伤|住)"),
    "burn": _any(
        r"물집",
        r"\bblister\w*|\bjust boiled\b|\b(?:landed|stepped|walked|sat) (?:on|in|into)\b[^.!?]{0,14}\b(?:stove|burner|hob|iron|candle|kettle|soup|pan|heater|oven)\b|\b(?:spill\w*|knocked)\b[^.!?]{0,16}\b(?:tea|coffee|soup|kettle|boiling)",
        r"起(?:了)?(?:水)?泡|(?:踩|碰|落|站)(?:到|在)?[^。！？]{0,4}(?:熨斗|灶|炉|电磁炉|锅|暖气|取暖器)",
        r"화상|(?<![가-힣])(?:데었|데였|데인|뎄|데여)|(?:뜨거운|끓는|펄펄)[^.!?]{0,16}(?:닿|빠|앉|쏟|튀|엎|들어|밟|떨어|뎄|데)|(?:난로|불|촛불|다리미|전구|냄비|(?<![가-힣])국|기름)에? ?(?:\S+ )?(?:데|탔|타서|그을|닿|앉|빠)",
        r"\b(?:burn(?:ed|t|s)?|scald\w*|singed)\b(?! (?:(?:a|an|some|the|my|scented) )*(?:pan|pot|food|toast|candles?|incense|wood))|\b(?:boiling|hot) (?:water|oil|soup|tea|coffee|stove|pan|pot|burner|iron)\b",
        r"烫(?:伤|到|了|着)|烧伤|灼伤|(?:开水|热水|热油|热汤|滚烫|火锅|热锅)[^。！？]{0,8}(?:里|溅|泼|碰|洒|踩|掉)|(?:踩|掉|落|飞)(?:到|进|在)[^。！？]{0,6}(?:热锅|热水|开水|热汤|炉|火)"),
    "injury": _any(
        r"(?:뼈|다리|날개|발|발목)[가이]?[^.!?]{0,8}(?:부러|골절|꺾(?:였|여|인)|덜렁)|골절|찢(?:어졌|어진|겼|어져)|상처[^.!?]{0,10}(?:깊|크|벌어|심|속)|(?:살|뼈)[이가]? ?(?:\S+ )?(?:보여|보이|드러|패)|벌어진 상처|베(?:였|인)|찔(?:렸|린)",
        r"\b(?:broken|broke|fractur\w*|snapped|dangling)\b[^.!?]{0,14}(?:leg|wing|bone|toe|foot)|(?:leg|wing|bone|toe|foot)[^.!?]{0,14}\b(?:broken|broke|fractur\w*|snapped|dangling|wrong angle)|\b(?:gash|deep (?:cut|wound)|open wound|puncture|torn|laceration|wound)\b",
        r"骨折|骨头[^。！？]{0,5}(?:断|露|出来)|(?:腿|翅膀|脚)[^。！？]{0,4}(?:断|折)|伤口[^。！？]{0,8}(?:深|大|裂|开|肉)|裂开|(?:割|划|刺)(?:伤|破)|皮开肉绽"),
    "eye_injury": _any(
        r"(?:쪼|긁|찔|맞|부딪|다쳐)[^.!?]{0,12}눈|눈[을]? ?(?:못|안) ?(?:떠|뜨)",
        r"\b(?:can['’]?t|won['’]?t|cannot|not) open[^.!?]{0,10}\beye",
        r"眼[^。！？]{0,6}(?:睁不开|流血)",
        r"눈(?:알|동자|꺼풀|두덩)?[을를이가에]? ?(?:\S+ ){0,2}?(?:다쳤|다친|찔|긁|쪼(?:였|여|인)|찢|맞(?:았|아)|터)",
        r"\b(?:poked|scratched|pecked|hit|injur\w+|hurt|cut|stabbed|punctured)\b[^.!?]{0,16}\beyes?\b|\beyes?\b[^.!?]{0,16}\b(?:poked|scratched|pecked|injur\w+|hurt|cut|bleeding|punctured|stabbed)\b",
        r"(?:眼睛|眼球|眼皮|眼)[^。！？]{0,6}(?:伤|戳|啄|抓|刺|划|破|撞)|(?:伤|戳|啄|抓|刺|划)(?:到|了|伤|破)?[^。！？]{0,4}眼"),
    "cannot_use_limb": _any(
        r"(?:한쪽|한) ?(?:발|다리)로만|(?:발|다리|날개)[^.!?]{0,10}(?:힘이 ?(?:없|안|풀)|축 ?(?:처|늘어))",
        r"\b(?:put|bear|bearing|putting)\b[^.!?]{0,16}\bweight\b|\bhop\w*\b[^.!?]{0,14}\bone\b|\bholds? (?:it|(?:his|her|its|one) (?:foot|leg)) up\b|\b(?:lift|raise|flap|use|move|fold)\b[^.!?]{0,14}\b(?:it|wings?|legs?|foot)\b(?= (?:at all|anymore|any more))|\bhanging down\b",
        r"(?:脚|腿|爪)[^。！？]{0,8}(?:不敢|不能|没法)[^。！？]{0,3}(?:着地|落地|用力|踩|站)|单脚(?:跳|走|蹦)|翅膀[^。！？]{0,6}(?:耷拉|垂|抬不)",
        r"(?:다리|발|날개|날갯죽지)(?:를|을|가|이|도)? ?(?:\S+ ){0,2}?(?:못 ?(?:쓰|써|움직|펴|펼|디|딛|들|접|날)|안 ?(?:움직|펴|펼|써|접)|마비|질질|끌|쓰지 ?(?:를 )?못|움직이지|펴지|절뚝|절어|절고)|절뚝|마비",
        r"(?:can['’]?t|cannot|unable to|won['’]?t|not|n['’]?t|stopped)[^.!?]{0,20}\b(?:legs?|wings?|foot|feet|fly|walk|grip|stand)\b|\b(?:legs?|wings?|foot|feet)\b[^.!?]{0,20}(?:paraly\w+|limp|drag\w*|useless|not working|n['’]?t (?:work|mov)\w*|numb|not mov\w*)|paraly\w+|\bdragging\b[^.!?]{0,14}(?:leg|wing|foot)|\blimping\b",
        r"(?:腿|脚|爪|翅膀|翅|下肢)[^。！？]{0,8}(?:动不了|不能动|不会动|不动|没力|无力|使不上|瘫|拖|抬不|张不|展不|用不|站不)|瘫痪|(?:拖|瘸)(?:着)?[^。！？]{0,4}(?:腿|脚|翅)|瘸|飞不(?:起|了|动)"),
    "egg_binding": _any(
        r"알[^.!?]{0,20}(?:안 ?낳|아직|예정|지났)[^.!?]{0,20}(?:힘|웅크|부풀|배)",
        r"\bstrain\w*\b|\b(?:due|supposed) to lay\b",
        r"(?:肚子|腹部|屁股)[^。！？]{0,8}(?:鼓|胀|用力|使劲)",
        r"알[을이도]? ?(?:\S+ ){0,4}?(?:못 ?(?:낳|나|빼)|안 ?(?:나오|나와|낳)|막|걸(?:렸|린|려)|끼)|알 ?막힘|알[^.!?]{0,20}(?:낳지|나오지|낳으려|힘[을만]? ?(?:주|줘|줌)|낑낑)|산란[^.!?]{0,10}(?:못|힘|막)|(?:배|엉덩이)[^.!?]{0,12}(?:힘[을만]? ?(?:주|줘))|배가? ?(?:\S+ )?(?:빵빵|불룩|부풀)",
        r"\begg[- ]?(?:bound|binding)\b|\beggs?\b[^.!?]{0,40}(?:stuck|strain\w*|push\w*|won['’]?t come|can['’]?t|not (?:com|pass)|n['’]?t (?:com|pass|lay|laid)\w*|unable|trying)|(?:strain|push)\w*[^.!?]{0,30}\begg|(?:trying|struggling|unable|can['’]?t)[^.!?]{0,14}\b(?:lay|pass)\b",
        r"(?:蛋|卵)[^。！？]{0,12}(?:下不|生不|出不|卡|难产|用力|使劲|排不|没下)|(?:下|生|产)不(?:出|下)[^。！？]{0,4}(?:蛋|来)|卡蛋|难产|(?:用力|使劲)[^。！？]{0,10}(?:蛋|下|生)|想(?:下|生)蛋"),
    "prolapse": _any(
        r"(?:泄殖腔|肛门|屁股|排泄口)[^。！？]{0,14}(?:翻|外面|缩不回)",
        r"탈장|탈항|탈출증|(?:항문|총배설강|똥꼬|응꼬|엉덩이|배설강|꽁무니|밑)[^.!?]{0,20}(?:나와|나왔|빠져|튀어|삐져|매달|덩어리|살)|(?:장|살덩이|붉은 살)[이가]? ?(?:\S+ )?(?:빠져|튀어|삐져|나와)",
        r"\bprolaps\w*|\b(?:vent|cloaca|butt|bum|bottom|rear|behind|back end|backside)\b[^.!?]{0,40}(?:stick|hang|protrud|poking|bulg|coming out|popp|came out|out of)|(?:stick|hang|protrud|poking|bulg|coming|popp|came)\w*[^.!?]{0,20}(?:out of|from|out)[^.!?]{0,14}(?:vent|cloaca|butt|bum|bottom|rear|behind)|\btissue\b",
        r"(?:脱肛|脱垂|泄殖腔|肛门|屁股|屁屁|排泄口)[^。！？]{0,12}(?:出来|脱|掉|突|凸|露|挂|鼓|肉)|脱肛|脱垂"),
    "droppings_red_black": _any(
        r"\b(?:poo\w*|droppings?|stools?)\b[^.!?]{0,20}\b(?:tar|coal|ink|rust\w*|crimson)\b",
        r"(?:便便|大便|粪便|屎|粑粑)[^。！？]{0,14}(?:红|黑|血|柏油|酱油)",
        r"(?:변|똥|응가|배설물|대변|응아)[^.!?]{0,16}(?:빨갛|빨간|빨개|붉|검(?:은|어|붉|게|고|정)|까맣|까만|까매|시커|거무|피|혈|적색|흑색|짜장|타르)|(?:빨간|붉은|검은|까만|시커먼|검붉은|피 ?섞인) ?(?:\S+ )?(?:변|똥|응가|배설물|응아)|혈변|흑변",
        r"\b(?:poop?s?|droppings?|stools?|feces|faeces|poo)\b[^.!?]{0,30}\b(?:red|black|blood\w*|tarry|dark|maroon)\b|\b(?:red|black|bloody|tarry|dark)\b[^.!?]{0,16}\b(?:poop?s?|droppings?|stools?|feces|faeces|poo)\b",
        r"(?:便便|大便|粪便|屎|粑粑|拉的|排泄物|便)[^。！？]{0,8}(?:红|黑|血)|(?:红|黑|血)色?的?(?:便|屎|粪|大便|粑粑)|便血|血便|拉血"),
    "droppings_fewer": _any(
        r"(?:변|똥|응가|배설물)[^.!?]{0,24}(?:밖에 ?(?:없|안|못)|뿐|(?:한|두|세|서너|몇) ?(?:개|번|덩이)(?:만|밖))|(?:변|똥|응가)[을를]? ?(?:\S+ )?(?:안|못) ?(?:싸|누|봐|봤|쌌)",
        r"\b(?:only|just|maybe|counted|barely)\b[^.!?]{0,24}\b(?:one|two|three|four|1|2|3|4|couple)\b[^.!?]{0,14}\b(?:poo\w*|droppings?)|\b(?:tray|paper|liner|cage bottom)\b[^.!?]{0,24}\b(?:clean|empty|spotless|bare)\b",
        r"没[^。！？]{0,5}(?:拉屎|拉便|拉粑|排便|拉过|拉$)|(?:才|就|只)(?:有|拉)?(?:了)?[^。！？]{0,3}(?:坨|泡|粒|次|点)[^。！？]{0,3}(?:便|屎|粑)?|(?:垫纸|托盘|底盘)[^。！？]{0,8}(?:干净|空)",
        r"(?:변|똥|응가|배변|대변|배설물|응아)(?:을|를|이|도|가|은)? ?(?:\S+ ){0,3}?(?:안 ?(?:싸|나|봐|보|눠|눴|쌌|했)|못 ?(?:싸|보|눠)|없|줄(?:었|어)|(?:거의|하나도)|한두 ?개|적어)|변비|(?:싸지|누지|보지) ?(?:를 )?(?:않|못)[^.!?]{0,6}(?:변|똥)?|(?:변|똥|응가|배변)[^.!?]{0,14}(?:싸지|누지|보지|확 줄|뚝 떨어)",
        r"(?:no|not|n['’]?t|stopped|zero|hardly any|barely|few(?:er)?|less|only (?:one|two|a couple))[^.!?]{0,22}\b(?:poo\w*|droppings?|stools?|feces|faeces)\b|\b(?:poo\w*|droppings?)\b[^.!?]{0,20}\b(?:stopped|none|far fewer|way (?:less|fewer|down)|missing)\b|constipat\w*",
        r"(?:没(?:有)?|不|无)(?:怎么)?(?:拉(?!稀)|排便|大便|便便)|(?:便便|大便|粪便|屎|粑粑|排便)[^。！？]{0,8}(?:没(?:有)?|少|不拉|几乎|减|一两)|便秘|拉不出"),
    "overheated": _any(
        r"\b(?:sun|heat|hot|warm)\b[^.!?]{0,60}\b(?:pant|gasp|wings)\w*|\b(?:pant|gasp)\w*[^.!?]{0,30}\bwings?\b",
        r"(?:태양|햇[볕빛]|베란다|차)[^.!?]{0,20}(?:뒀|놔|두었)[^.!?]{0,40}(?:헐떡|입|날개|축)",
        r"더위|열사병|일사병|과열|(?:덥|더운|더워|뜨거|땡볕|햇볕|햇빛|직사광선|폭염|차 ?안)[^.!?]{0,30}(?:헐떡|헥헥|날개|입|부리|벌리|벌려|늘어|지쳐|뜨끈)|날개를? ?(?:\S+ ){0,2}?(?:벌리|벌려|들고|띄우|펼치)[^.!?]{0,14}(?:헐떡|헥헥|입|숨|있)",
        r"\b(?:overheat\w*|heat ?stroke|heat exhaustion|too hot|so hot|boiling hot|hot (?:car|day|room|sun|in)|heatwave|direct sun)\b|\bwings?\b[^.!?]{0,24}(?:out|away|spread|open|held|lifted)[^.!?]{0,24}(?:pant|gasp|breath|mouth|beak)|\bpant\w*[^.!?]{0,30}\bwings?\b",
        r"中暑|过热|热(?:坏|晕|射病|得|到)|(?:太阳|暴晒|晒|高温|闷热|太热|很热|车里|车内)[^。！？]{0,16}(?:喘|张|翅|嘴|蔫|软)|(?:张|撑|架|展)(?:开|着|起)?(?:着)?翅膀[^。！？]{0,8}(?:喘|张|热)|翅膀[^。！？]{0,6}(?:张|撑|架)开"),
    "crop_not_emptying": _any(
        r"(?:소낭|모이 ?주머니|모래주머니|크롭)[^.!?]{0,30}(?:안 ?(?:비|꺼|내려|줄|빠)|그대로|(?:비|꺼지|내려가|줄어들|빠지)[^.!?]{0,3} ?(?:않|못)|빵빵|차 ?있|정체|남아|딱딱|불룩|부풀|가득)",
        r"\bcrop\b[^.!?]{0,40}(?:full|empty\w*|empties|still|slow|stasis|hard|squishy|swollen|not|n['’]?t|never|bulg\w*|same)|\b(?:sour|slow) crop\b",
        r"(?:嗉囊|嗉子|食囊|素囊)[^。！？]{0,14}(?:不(?:消|空|排|下)|没(?:有)?(?:消|空|排|下)|还是|满|鼓|胀|硬|积食)|积食"),
    # 오늘 단계지만 다른 증상과 겹치면 지금이 되고, 먹이를 가까이 두라고 하면 안 된다.
    "vomiting": _any(
        r"呕|甩头[^。！？]{0,10}(?:黏|粘|食物)",
        r"\b(?:brought|bringing|came|coming) (?:it |food |everything |his |her )*(?:back )?up\b",
        r"(?<![가-힣])(?:토(?:를|도)? ?(?:\S+ )?(?:하|해|했|함|한)|토[를을]|토한|토해|토하)|구토|게워|게우|(?:먹은|먹던|삼킨) ?(?:걸|것을?|거)[^.!?]{0,12}(?:뱉|올려|올렸|토)|역류",
        r"\b(?:vomit\w*|throw(?:s|ing)? up|threw up|thrown up|puk\w+|barf\w*|regurgitat\w*|sick up|bringing up)\b",
        r"呕吐|吐(?!司|槽|舌)|反胃|反流"),
}

# 증상을 빼고 말하는 부분. 다른 부분에서 말한 증상은 그대로 듣는다.
_NOT_HAPPENING = _any(
    # 떨어진 것이 새가 아니다: 기운이 떨어졌어요, 사료가 떨어졌어요
    r"(?:기운|체중|몸무게|무게|식욕|입맛|깃털|털|온도|기온|체온|습도|사료|먹이|모이|간식|변|똥|정)[이가은는도]? ?(?:\S+ ){0,2}?떨어\S*",
    r"\b(?:fell|falling|fall) (?:asleep|in love|out|behind)\b|\bfeathers?\b[^.!?]{0,14}\b(?:fell|fall\w*|dropp\w+)\b|\bbalanced? (?:diet|meal|food)\b",
    r"(?<![가-힣])피[는가도]? ?(?:\S+ )?(?:안 ?(?:나|났|보)|없|나지 ?(?:는 )?않)", r"(?:토|구토|발작|경련)[는은을를도]? ?(?:안 ?(?:하|해|했)|하지 ?(?:는 )?않|한 ?적 ?(?:은 )?(?:없|한 ?번도))",
    r"(?:숨|호흡)[은는도]? ?(?:잘|편|괜찮|안 ?(?:가쁘|차))\S*",
    r"\b(?:no|not|isn['’]?t|wasn['’]?t|never|without|hasn['’]?t|doesn['’]?t) (?:any |actually |been )?(?:bleed\w*|blood|vomit\w*|throw(?:n|ing)? up|seiz\w*|wheez\w*|pant\w*|limp\w*|fall\w*|fallen|trouble breathing|burn\w*)",
    r"(?:没(?:有)?|不|未)(?:再|见)?(?:流血|出血|呕吐|吐|抽搐|喘|摔|受伤|中毒)")
# 멈춘 작은 피. 지금이 아니라 오늘이다(bleeding_stopped).
_STOPPED = _any(
    r"(?:피|출혈)[^.!?]{0,24}(?:멈췄|멈춘|멎었|멎은|그쳤|멈추긴|멎긴)|지혈(?:됐|되었|은 ?됐|했)", r"\b(?:bleeding|blood|bled)\b[^.!?]{0,30}\b(?:has stopped|stopped|clotted)\b|stopped (?:the )?bleeding",
    r"血[^。！？]{0,6}(?:止住了|已经止|停了|不流了)|止住了?血|已经止血")


def signs_in(text: str) -> list[str]:
    """[text]에서 알아들은 judgment_signs의 코드."""
    text = text[:2000]
    stopped = _STOPPED.search(text)
    text = _NOT_HAPPENING.sub(" , ", text)
    found = [code for code, words in _WORDS.items() if words.search(text)]
    if stopped and "bleeding" in found:
        found[found.index("bleeding")] = "bleeding_stopped"
    return found
