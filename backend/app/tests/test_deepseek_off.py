"""API 키가 있어도 DeepSeek에는 아무것도 보내지 않는다. 중국어 질문에는 남은 길로 중국어로 답한다."""
import asyncio
import json
from io import BytesIO

import httpx
import pytest
from PIL import Image

from app.config import get_settings
from app.jobs import daily_reminder, weekly_insights
from app.services import deepseek_service

QUESTION = "鹦鹉打喷嚏怎么办"


@pytest.fixture(autouse=True)
def requests(monkeypatch):
    """DeepSeek 키를 넣고, 서버가 httpx로 바깥에 보내려는 것을 모두 모은다. OpenAI는 fakes가 대신한다."""
    sent = []

    async def send(self, request, **options):
        sent.append(str(request.url))
        raise httpx.ConnectError("blocked")

    monkeypatch.setattr(httpx.AsyncClient, "send", send)
    monkeypatch.setattr(deepseek_service.settings, "deepseek_api_key", "test")
    monkeypatch.setattr(get_settings(), "demo_api_key", "demo")
    return sent


def photo():
    out = BytesIO()
    Image.new("RGB", (64, 48), "green").save(out, "JPEG")
    return {"image": ("a.jpg", out.getvalue(), "image/jpeg")}


ANSWER = "<!-- META:category=general|severity=none|vet=false -->\n\n请保持温暖和安静。"
DEMO = {"X-Demo-Key": "demo"}
CHECK = {"language": "zh", "notes": QUESTION}
QUESTIONS = {
    "encyclopedia": lambda user, pet: user.post("/ai/encyclopedia", json={"query": QUESTION, "pet_id": pet["id"]}),
    "stream": lambda user, pet: user.post("/ai/encyclopedia/stream", json={"query": QUESTION, "pet_id": pet["id"]}),
    "한자가 섞인 한국어": lambda user, pet: user.post("/ai/encyclopedia", json={"query": "앵무새(鹦鹉)가 추워해요"}),
    "demo": lambda user, pet: user.post("/demo/chat/stream", headers=DEMO, json={"query": QUESTION, "language": "zh"}),
}
PHOTOS = {
    **{mode: lambda user, pet, mode=mode: user.post(
        f"/pets/{pet['id']}/health-checks/analyze", data={"mode": mode, "part": "eye", **CHECK}, files=photo())
       for mode in ("full_body", "part_specific", "droppings", "food")},
    "food without a bird": lambda user, pet: user.post(
        "/ai/vision/analyze", data={"mode": "food", **CHECK}, files=photo()),
    **{f"demo {mode}": lambda user, pet, mode=mode: user.post(
        "/demo/vision/analyze", headers=DEMO, data={"mode": mode, **CHECK}, files=photo())
       for mode in ("full_body", "droppings", "food")},
}


@pytest.mark.parametrize("name", QUESTIONS)
def test_questions_are_answered_without_deepseek(user, pet, fakes, requests, caplog, name):
    fakes.ai_reply = ANSWER
    r = QUESTIONS[name](user, pet)
    assert r.status_code == 200
    events = [json.loads(line.removeprefix("data: ")) for line in r.text.splitlines() if line]
    assert "请保持温暖和安静。" in "".join(e.get("answer") or e.get("token") or "" for e in events)
    assert requests == []
    assert "DeepSeek" not in caplog.text
    system = fakes.ai_requests[-1]["messages"][0]["content"]
    assert "Chinese Cultural Supplement" not in system
    assert ("respond ENTIRELY in Chinese" in system) is (QUESTION in str(fakes.ai_requests[-1]["messages"][-1]))


@pytest.mark.parametrize("name", PHOTOS)
def test_photos_are_checked_without_deepseek(user, pet, fakes, requests, caplog, name):
    fakes.ai_reply = json.dumps({"visible": True, "signs": [], "needs_vet_now": False, "findings": []})
    assert PHOTOS[name](user, pet).status_code in (200, 201)
    assert requests == []
    assert "DeepSeek" not in caplog.text


@pytest.mark.parametrize("job", [weekly_insights, daily_reminder])
def test_jobs_do_not_use_deepseek(user, new_pet, fakes, requests, job):
    new_pet(user, name="鹦鹉")
    fakes.ai_reply = json.dumps({"summary": "本周记录不多。", "recommendations": []})
    asyncio.run(job.run())
    assert requests == []
