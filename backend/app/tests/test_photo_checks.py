"""사진 확인 API: 판정, 같은 사진 세기, 한도, 감수 전 문구, 올릴 수 있는 파일."""
import json
import re
import threading
from concurrent.futures import ThreadPoolExecutor
from io import BytesIO

import pytest
from PIL import Image

from app.config import get_settings
from app.services import photo_signs


def photo(color="green", fmt="JPEG", size=(64, 48), **save) -> bytes:
    out = BytesIO()
    Image.new("RGB", size, color).save(out, fmt, **save)
    return out.getvalue()


class Ai:
    """판정, 관찰, 스위치가 켜졌을 때의 분석을 구분해 답한다."""

    def __init__(self):
        self.sharp, self.target, self.visible, self.signs = True, "droppings", True, []
        self.fail_on, self.hook, self.calls = None, None, []
        self.analysis = {
            "findings": [{"aspect": "swelling", "observation": "결막염으로 보입니다", "severity": "warning",
                          "possible_causes": ["세균 감염"]}],
            "overall_status": "warning", "confidence_score": 70, "recommendations": ["항생제가 필요합니다"],
            "vet_visit_needed": True, "vet_reason": "감염입니다"}

    def __call__(self, request):
        kind = request["response_format"].get("json_schema", {}).get("name", "analysis")
        self.calls.append(kind)
        if self.hook:
            self.hook(kind)
        if self.fail_on == kind:
            return RuntimeError("down")
        return json.dumps({
            "photo_judgement": {"sharp": self.sharp, "target": self.target},
            "photo_signs": {"visible": self.visible, "signs": self.signs},
        }.get(kind, self.analysis))


@pytest.fixture
def ai(fakes):
    fakes.ai_reply = Ai()
    return fakes.ai_reply


@pytest.fixture
def send(user, pet):
    def run(data=None, *, api=user, to=pet, filename="photo.jpg", **fields):
        return api.post(f"/pets/{to['id']}/photo-checks", data={"language": "ko", **fields},
                        files={"image": (filename, photo() if data is None else data, "image/jpeg")})
    return run


def ok(response):
    assert response.status_code == 200, response.text
    return response.json()


def used(api):
    return api.get("/ai/quota").json()["vision"]["monthly_used"]


def history(api, pet):
    return api.get(f"/pets/{pet['id']}/health-checks/").json()


def limit(monkeypatch, count):
    monkeypatch.setattr(get_settings(), "free_vision_monthly_limit", count)


# ── 판정과 결과 ───────────────────────────────────────────────────────

def test_part_and_sharpness_are_judged_before_the_analysis(send, ai, user, pet):
    ai.signs = ["feces_green", "feces_loose"]
    body = ok(send())
    assert body["outcome"] == "checked"
    assert ai.calls == ["photo_judgement", "photo_signs"]

    check = body["check"]
    assert (check["check_type"], check["status"]) == ("droppings", "warning")
    assert check["result"]["target"] == "droppings"
    assert [f["observation"] for f in check["result"]["findings"]] == ["변이 초록색으로 보여요", "변의 모양이 잡혀 있지 않아요"]
    assert used(user) == 1
    # 기존 기록 API에서도 같은 결과가 보인다.
    assert [c["id"] for c in history(user, pet)] == [check["id"]]
    assert user.get(check["image_url"].replace("/uploads", "http://testserver/uploads")).status_code == 200


def test_a_part_is_stored_the_way_the_released_app_reads_it(send, ai):
    ai.target = "beak"
    check = ok(send())["check"]
    assert check["check_type"] == "part_specific"
    assert (check["result"]["mode"], check["result"]["part"]) == ("part_specific", "beak")
    [finding] = check["result"]["findings"]
    assert {type(finding[k]) for k in ("area", "observation", "severity")} == {str}


@pytest.mark.parametrize("answer, reason", [
    ({"sharp": False}, "blurry"),
    ({"target": "none"}, "no_subject"),
    ({"visible": False}, "target_not_visible"),
])
def test_unusable_photo_is_not_counted_or_saved(send, ai, user, pet, answer, reason):
    vars(ai).update(answer)
    assert ok(send()) == {"outcome": "retake", "reason": reason, "check": None, "monthly_limit": None, "resets_at": None}
    assert used(user) == 0
    assert history(user, pet) == []
    if reason != "target_not_visible":
        assert ai.calls == ["photo_judgement"]


def test_blurry_photo_is_not_analyzed_even_if_the_owner_picks_a_part(send, ai, user):
    ai.sharp = False
    assert ok(send(target="eye"))["reason"] == "blurry"
    assert used(user) == 0


@pytest.mark.parametrize("step", ["photo_judgement", "photo_signs"])
def test_failed_analysis_is_not_counted(send, ai, user, step):
    ai.fail_on = step
    assert send().status_code == 502
    assert used(user) == 0
    ai.fail_on = None
    assert ok(send())["outcome"] == "checked"
    assert used(user) == 1


# ── 같은 사진 ─────────────────────────────────────────────────────────

def test_changing_the_part_counts_once_and_replaces_the_result(send, ai, user, pet):
    first = ok(send())["check"]
    ai.calls.clear()
    second = ok(send(target="feather"))["check"]
    assert ai.calls == ["photo_signs"]
    assert second["id"] == first["id"]
    assert second["result"]["target"] == "feather"
    assert second["checked_at"] == first["checked_at"]
    assert used(user) == 1
    assert len(history(user, pet)) == 1


def test_resending_the_same_request_returns_the_saved_result(send, ai, user):
    first = ok(send())["check"]
    ai.calls.clear()
    assert ok(send())["check"] == first
    assert ai.calls == []
    assert used(user) == 1


def test_a_different_photo_is_always_counted(send, ai, user):
    for i, color in enumerate(["red", "blue", "white"], start=1):
        ok(send(photo(color), target="eye"))
        assert used(user) == i


def test_same_photo_works_after_the_limit_but_a_new_one_does_not(send, ai, monkeypatch):
    limit(monkeypatch, 1)
    ok(send())
    assert ok(send(target="foot"))["outcome"] == "checked"
    refused = ok(send(photo("red")))
    assert (refused["outcome"], refused["monthly_limit"]) == ("limit_reached", 1)
    assert re.match(r"\d{4}-\d\d-01T00:00:00", refused["resets_at"])


def test_failed_change_keeps_the_first_result_and_its_count(send, ai, user, pet):
    first = ok(send())["check"]
    ai.fail_on = "photo_signs"
    assert send(target="foot").status_code == 502
    ai.fail_on, ai.visible = None, False
    assert ok(send(target="foot"))["reason"] == "target_not_visible"
    assert history(user, pet) == [first]
    assert used(user) == 1


def test_an_old_result_sent_again_follows_the_present_rules(send, ai, user, pet, sql):
    """규칙이 바뀌기 전에 저장된 결과. 다시 보내면 AI를 부르지 않고 단계와 할 일만 지금의 것이 된다."""
    ai.signs = ["feces_loose", "feces_food"]  # 오늘 병원에 갈 점이 둘
    first = ok(send())["check"]
    assert first["result"]["advice"] == "call_now"
    sql("""UPDATE ai_health_checks SET status = 'warning', result = (result::jsonb || CAST(:old AS jsonb))""",
        old=json.dumps({"advice": "ask_today", "recommendations": ["예전 글"]}))
    assert history(user, pet)[0]["result"]["advice"] == "ask_today"
    ai.calls.clear()
    assert ok(send())["check"]["result"] == first["result"]
    assert ai.calls == []


def test_deleting_the_result_does_not_return_the_count(send, ai, user, pet):
    check = ok(send())["check"]
    assert user.delete(f"/pets/{pet['id']}/health-checks/{check['id']}").status_code == 204
    ai.fail_on = "photo_signs"
    assert send().status_code == 502
    assert used(user) == 1


def test_same_file_from_another_user_is_their_own_photo(send, ai, user, new_user, new_pet):
    ok(send())
    other = new_user()
    ok(send(api=other, to=new_pet(other)))
    assert (used(user), used(other)) == (1, 1)


# ── 동시에 보낼 때 ─────────────────────────────────────────────────────

def test_simultaneous_photos_do_not_pass_the_limit(send, ai, user, monkeypatch):
    limit(monkeypatch, 2)
    # 자리를 잡은 두 요청이 모두 AI를 기다리는 동안 나머지가 한도를 확인한다.
    both_waiting = threading.Barrier(2, timeout=20)
    ai.hook = lambda kind: both_waiting.wait() if kind == "photo_judgement" else None
    with ThreadPoolExecutor(5) as pool:
        bodies = list(pool.map(lambda i: ok(send(photo((i * 40, 0, 0)))), range(5)))
    assert sorted(b["outcome"] for b in bodies) == ["checked", "checked", "limit_reached", "limit_reached", "limit_reached"]
    assert used(user) == 2


def test_same_photo_sent_twice_at_once_counts_once(send, ai, user, pet, monkeypatch):
    limit(monkeypatch, 1)
    both_waiting = threading.Barrier(2, timeout=20)
    ai.hook = lambda kind: both_waiting.wait() if kind == "photo_judgement" else None
    with ThreadPoolExecutor(2) as pool:
        bodies = list(pool.map(lambda target: ok(send(target=target)), ["eye", "foot"]))
    assert [b["outcome"] for b in bodies] == ["checked", "checked"]
    assert used(user) == 1
    assert len(history(user, pet)) == 1


def test_one_failure_does_not_return_the_count_the_other_request_uses(send, ai, user, monkeypatch):
    """실패한 요청이 자리를 비우면 함께 진행하던 같은 사진이 공짜가 된다."""
    failed, waiting = threading.Event(), threading.Event()

    def hook(kind):
        if kind == "photo_judgement":
            if waiting.is_set():
                raise RuntimeError("down")   # 뒤에 온 요청은 실패한다
            waiting.set()
            assert failed.wait(20)           # 먼저 온 요청은 그동안 기다린다

    ai.hook = hook
    with ThreadPoolExecutor(1) as pool:
        slow = pool.submit(send)
        assert waiting.wait(20)
        assert send().status_code == 502
        failed.set()
        assert ok(slow.result())["outcome"] == "checked"
    assert used(user) == 1


def test_old_and_new_flow_share_the_limit(send, ai, user, pet, monkeypatch):
    limit(monkeypatch, 1)
    ok(send())
    old = user.post(f"/pets/{pet['id']}/health-checks/analyze", data={"mode": "part_specific", "part": "eye"},
                    files={"image": ("a.jpg", photo("red"), "image/jpeg")})
    assert old.status_code == 403


def test_reservation_left_by_a_stopped_server_is_cleared(send, ai, user, pet, sql):
    ok(send())
    sql("UPDATE ai_vision_logs SET overall_status = NULL, in_flight = 1, created_at = now() - interval '11 minutes'")
    ok(send(photo("red")))
    assert used(user) == 1


# ── 감수 전 문구 ──────────────────────────────────────────────────────

def test_without_the_switch_only_reviewed_sentences_come_out(send, ai):
    ai.target, ai.signs = "eye", ["eye_swollen", "결막염입니다", "eye_wet"]
    check = ok(send())["check"]
    assert check["result"]["wording"] == "observed"
    assert [f["observation"] for f in check["result"]["findings"]] == ["눈 주위가 부어 보여요", "눈 주위가 젖어 있어요"]
    assert check["status"] == "warning"
    assert not {"vet_reason", "possible_conditions", "vet_visit_needed"} & set(check["result"])


def test_switch_turns_on_the_full_analysis_and_off_again(send, ai, operator, user, pet):
    ai.target, ai.signs = "eye", ["eye_swollen"]
    switch = "/admin/feature-switches/assertive_medical_text"
    assert operator.put(switch, json={"state": "on"}).is_success
    assert ok(send())["check"]["result"]["vet_reason"] == "감염입니다"
    # 방문 요약과 앵박사에게는 켜져 있어도 관찰 문장만 간다.
    summary = user.get(f"/reports/vet-summary/{pet['id']}", headers={"Accept-Language": "ko"}).json()
    assert [c["lines"] for c in summary["photo_checks"]] == [["눈 주위가 부어 보여요"]]

    assert operator.put(switch, json={"state": "off"}).is_success
    after = json.dumps(ok(send())["check"], ensure_ascii=False)
    assert "감염" not in after and "항생제" not in after


@pytest.mark.parametrize("language", photo_signs.LANGUAGES)
def test_every_sign_can_be_described_without_naming_a_condition(language):
    definitive = {
        "ko": r"진단|질병|질환|감염|염증|[가-힣]염(이|으로|입)|골절|종양|기생충|정상|건강|위험|응급|치료|약을",
        "en": r"diagnos|disease|infect|inflam|fracture|tumou?r|parasite|normal|healthy|danger|emergency|treat (it|with)|medic",
        "zh": r"诊断|疾病|感染|炎|骨折|肿瘤|寄生虫|正常|健康|危险|紧急|治疗|用药",
    }[language]
    for target, signs in photo_signs.SIGNS.items():
        for codes in ([], list(signs)):
            result = photo_signs.describe(target, codes, language)
            text = " ".join([f["observation"] for f in result["findings"]] + result["recommendations"])
            # "건강하다는 뜻은 아니에요"는 건강하다는 말이 아니다.
            text = re.sub(r"건강하다는 뜻은 아니|not mean the bird is healthy|并不表示它是健康的", "", text)
            assert text and not re.search(definitive, text), text


# ── 올릴 수 있는 파일 ──────────────────────────────────────────────────

@pytest.mark.parametrize("fmt", ["JPEG", "PNG", "WEBP"])
def test_real_photos_are_accepted_whatever_they_are_called(send, ai, fmt):
    url = ok(send(photo(fmt=fmt), filename="photo.txt"))["check"]["image_url"]
    assert url.endswith(".jpg")


@pytest.mark.parametrize("data", [
    b"", b"<html>hi</html>", b"\xff\xd8\xff" + b"not a photo" * 50, photo()[:300], photo(fmt="GIF"),
], ids=["empty", "html", "fake-header", "cut-off", "gif"])
def test_files_that_are_not_photos_are_refused_before_anything_else(send, ai, user, data):
    assert send(data).status_code == 400
    assert ai.calls == []
    assert used(user) == 0


def test_too_large_file_is_refused_while_receiving(send, ai, monkeypatch):
    monkeypatch.setattr(get_settings(), "max_upload_size", 50_000)
    assert send(b"\xff\xd8\xff" + b"0" * 50_000).status_code == 413
    assert send(b"\xff\xd8\xff" + b"0" * 5_000_000).status_code == 413
    assert ok(send())["outcome"] == "checked"


def test_photo_with_too_many_pixels_is_refused(send, ai):
    assert send(photo(fmt="PNG", size=(9000, 9000))).status_code == 400


def test_location_is_removed_from_the_stored_photo(send, ai, user):
    exif = Image.Exif()
    exif.get_ifd(0x8825)[1] = "N"
    exif[0x010E] = "home"
    url = ok(send(photo(exif=exif)))["check"]["image_url"]
    stored = user.get(f"http://testserver{url}").content
    assert not dict(Image.open(BytesIO(stored)).getexif())


def test_bad_fields_and_other_peoples_birds(send, ai, new_user, client):
    assert send(target="food").status_code == 422
    assert send(language="fr").status_code == 422
    assert send(api=new_user()).status_code == 404
    assert client.post("/pets/00000000-0000-0000-0000-000000000000/photo-checks").status_code in (401, 403)
    assert ai.calls == []
