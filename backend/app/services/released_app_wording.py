"""출시된 앱에 보내는 AI의 글을 고친다. 응답의 모양은 그대로다.

수의사 검토 전이라 병 이름, 정상·위험 판정, 병원에 가지 않아도 된다는 말, 약은 보내지 않는다.
말하면 안 되는 말의 목록은 answer_wording, 사진에서 말할 수 있는 문장은 photo_signs에 있다.
바로 병원에 가라는 말은 다른 말과 함께 빠지더라도 정해 둔 문장으로 반드시 나간다.
"""
import re

from app.services import answer_wording, first_aid, owner_signs, photo_signs

# 앱이 회색 "확인 필요"로 보이는 값. "normal"은 초록색 "정상"으로 보여서 쓰지 않는다.
NOT_JUDGED = "not_visible"

_BULLET = re.compile(r"\s*(?:(?:[-*•]|\d+[.)]|#+)\s+)*")
_SEVERITY = re.compile(r"severity\s*=\s*(\w+)", re.IGNORECASE)
_VET = re.compile(r"병원|수의사|\bvets?\b|veterinar|clinic|hospital|医院|兽医", re.IGNORECASE)

_REMEMBERED = 40  # 앱은 10개까지 보낸다

# ── 백과사전 ─────────────────────────────────────────────────────────

def hear(question: str, history: list[dict[str, str]]) -> owner_signs.Heard:
    """질문과, 앱이 함께 보낸 이 대화의 앞부분에서 보호자가 한 말에서 알아들은 것. 언제 한 말인지는 오지 않는다."""
    before = [owner_signs.Said(said.get("content") or "") for said in history[-_REMEMBERED:] if said.get("role") == "user"]
    return owner_signs.hear(owner_signs.Said(question), before, [])


class AnswerFilter:
    """답을 한 줄씩 모아 확인한 뒤 내보낸다. 첫 줄의 META 태그는 그대로 둔다.

    filter.feed(조각) + ... + filter.finish()
    """

    def __init__(self, language: str, question: str = "", history: list[dict[str, str]] = []):
        """[history]는 앱이 함께 보낸 이 대화의 앞부분. 보호자가 한 말만 본다."""
        self._language = language
        self._told = answer_wording.told_diagnoses(question)
        self._about_medicine = answer_wording.asks_about_medicine(question)
        heard = hear(question, history)
        self._limits = heard.limits
        # AI가 critical이라고 하지 않아도 병원에 연락하라는 말이 먼저 나간다.
        self._urgent = heard.urgent
        self._maybe = heard.maybe
        self._buffer = ""
        self._started = False      # 앱에 보이는 글이 나갔는가
        self._after_blank = False
        self._severity = None      # AI가 META에 적은 정도
        self._mentions_vet = False
        self._withheld = False     # 판정하는 말을 뺐다
        self._cut_first = False    # 하면 안 되는 응급 안내여서 첫 줄을 뺐다
        self._told_now = False     # 바로 병원에 연락하라는 말이 맨 앞에 있다
        self._fixed: set[str] = set()  # 이미 넣은 정해 둔 문장

    def feed(self, text: str) -> str:
        *lines, self._buffer = (self._buffer + text).split("\n")
        return "".join(self._line(line) for line in lines)

    def finish(self) -> str:
        out = self._line(self._buffer)
        if not self._started:  # AI가 아무것도 쓰지 않았다
            out += self._vet_first() + self._medicine_first()
        # 뺄 것을 빼고 남은 것이 없어도 빈 답을 보내지 않는다.
        only_vet = self._maybe or (
            self._cut_first and not self._withheld and answer_wording.VET_NOW[self._language] not in self._fixed)
        if self._withheld or not only_vet and (
                not self._started or self._severity == "warning" and not self._mentions_vet):
            out += self._gap() + self._write_once(answer_wording.CANNOT_JUDGE)
        if only_vet:
            out += self._gap() + self._write_once(answer_wording.VET_IF_URGENT)
        return out

    def _gap(self) -> str:
        return self._write("") if self._started and not self._after_blank else ""

    def _line(self, line: str) -> str:
        if not self._started and line.lstrip().startswith("<!--") and "-->" in line:
            tag, _, rest = line.lstrip().partition("-->")
            severity = _SEVERITY.search(tag)
            self._severity = severity and severity[1].lower()
            if self._severity == "critical":
                self._urgent, self._maybe = True, False
            return f"{tag}-->\n{self._vet_first()}{self._medicine_first()}{self._line(rest)}"
        if answer_wording.VET_IF_URGENT[self._language] in line:  # AI가 앞의 답을 따라 썼다. 맨 끝에 한 번만 둔다
            line = line.replace(answer_wording.VET_IF_URGENT[self._language], "").strip().lstrip("-*• ")
        if not line.strip():
            return self._gap()
        if self._urgent or self._about_medicine:
            return self._vet_first() + self._medicine_first() + self._line(line)

        bullet = _BULLET.match(line)[0]
        checked = [
            (sentence, "vet" if self._told_now and answer_wording.mentions_vet(sentence)
             else reason or ("unsafe" if first_aid.breaks(sentence, self._limits) else None))
            for sentence, reason in answer_wording.reasons(line[len(bullet):], told=self._told)]
        removed = [sentence for sentence, reason in checked if reason]
        if not removed:
            return self._write(line)
        text = ("" if self._language == "zh" else " ").join(sentence for sentence, reason in checked if not reason)
        if text.count("**") % 2:
            text = text.replace("**", "")
        self._cut_first = self._cut_first or not self._started and any(reason == "unsafe" for _, reason in checked)
        out = self._write_once(answer_wording.VET_NOW) if any(map(answer_wording.loses_vet, removed)) else ""
        if any(ch.isalnum() for ch in text):
            out += self._write(bullet + text)
        reasons = {reason for _, reason in checked}
        if "medicine" in reasons:
            out += self._write_once(answer_wording.ASK_VET_ABOUT_MEDICINE, bullet)
        self._withheld = self._withheld or "verdict" in reasons
        return out

    def _vet_first(self) -> str:
        if not self._urgent:
            return ""
        self._urgent, self._told_now = False, True
        return self._write_once(answer_wording.VET_NOW) + self._write("")

    def _medicine_first(self) -> str:
        """약을 물으면 AI가 무엇이라고 답하든 정해 둔 말부터 보인다."""
        if not self._about_medicine:
            return ""
        self._about_medicine = False
        return self._write_once(answer_wording.ASK_VET_ABOUT_MEDICINE) + self._write("")

    def _write_once(self, texts: dict[str, str], bullet: str = "") -> str:
        text = texts[self._language]
        if text in self._fixed:
            return ""
        self._fixed.add(text)
        return self._write(bullet + text)

    def _write(self, line: str) -> str:
        self._mentions_vet = self._mentions_vet or bool(_VET.search(line))
        out = "\n" + line if self._started else line
        self._started = True
        self._after_blank = not line
        return out


# ── 사진 ─────────────────────────────────────────────────────────────

def soften_check(check_type: str, result: dict) -> dict:
    """AI가 자유롭게 쓴 사진 결과(먹이, 이 규칙이 생기기 전의 기록)에서 판정, 원인, 약을 뺀다."""
    if not isinstance(result, dict) or result.get("wording"):
        return result  # 정해 둔 문장으로 만든 결과
    language = result.get("language")
    if language not in answer_wording.VET_NOW:
        language = _language_of(result)
    softened = {key: value for key, value in result.items() if key != "_confidence_raw"}
    if "confidence_score" in result:
        softened["confidence_score"] = None
    if "overall_status" in result:
        softened["overall_status"] = soften_status(check_type, result["overall_status"])
    if "findings" in result:
        softened["findings"] = [_soften_finding(check_type, f, language) for f in _dicts(result["findings"])]
    if "possible_conditions" in result:
        softened["possible_conditions"] = []
    if "identified_items" in result:
        softened["identified_items"] = [
            {**item, "note": _clean(item.get("note"), language)} for item in _dicts(result["identified_items"])]
    if "nutrition_balance" in result:
        softened["nutrition_balance"] = _clean(result["nutrition_balance"], language)

    if result.get("recommendations"):
        softened["recommendations"] = _clean_list(result["recommendations"], language) or [
            photo_signs._NEXT_STEP[photo_signs.NEUTRAL][language]]
    if result.get("vet_visit_needed") is True:
        # 이유에는 병 이름이 들어 있다. 앱은 이유가 없어도 "수의사 방문을 권장합니다"를 보인다.
        urgent = result.get("overall_status") == "critical" or answer_wording.is_urgent(str(result.get("vet_reason") or ""))
        softened["vet_reason"] = answer_wording.VET_NOW[language] if urgent else None
    return softened


def soften_status(check_type: str, status: str) -> str:
    if status == "normal":
        return NOT_JUDGED
    # 새의 상태는 "위험"이라고 정해 말하지 않는다. 먹이면 안 되는 먹이는 그대로 알린다.
    return "warning" if status == "critical" and check_type != "food" else status


def _soften_finding(check_type: str, finding: dict, language: str) -> dict:
    softened = dict(finding)
    for key in ("severity", "status"):
        if key in finding:
            softened[key] = soften_status(check_type, finding[key])
    if "observation" in finding:
        softened["observation"] = _clean(finding["observation"], language)
    for key in ("color", "texture"):
        if key in finding:
            softened[key] = _clean(finding[key], language) or "-"
    if "possible_causes" in finding:
        softened["possible_causes"] = []
    if "first_aid" in finding:
        softened["first_aid"] = _clean_list(finding["first_aid"], language)
    return softened


def _dicts(value) -> list[dict]:
    return [item for item in value if isinstance(item, dict)] if isinstance(value, list) else []


def _clean(text, language: str) -> str:
    return answer_wording.clean(text, language) if isinstance(text, str) else ""


def _clean_list(value, language: str) -> list[str]:
    cleaned = [_clean(item, language) for item in (value if isinstance(value, list) else [])]
    return [text for text in dict.fromkeys(cleaned) if text]


def _language_of(result: dict) -> str:
    """예전 기록에는 언어가 적혀 있지 않다."""
    text = str([result.get("recommendations"), result.get("findings"), result.get("identified_items")])
    if re.search("[가-힣]", text):
        return "ko"
    return "zh" if re.search("[一-鿿]", text) else "en"
