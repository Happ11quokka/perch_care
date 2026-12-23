"""LangSmith로 실제로 나가는 것. 가짜 LangSmith 서버를 띄우고 받은 바이트를 그대로 본다.

추적 기록에는 이름, 모델, 시간, 토큰 수, 성공 여부만 있어야 한다. 클라이언트 라이브러리의 버전과
환경 변수에 기대지 않으려고 라이브러리 안쪽을 가짜로 바꾸지 않는다.
"""
import base64
import contextlib
import gc
import gzip
import json
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from io import BytesIO
from types import SimpleNamespace

import httpx
import langsmith
import pytest
import zstandard
from langsmith import run_trees
from langsmith import utils as langsmith_utils
from openai.resources.chat.completions import AsyncCompletions
from PIL import Image

from app.services import deepseek_service

QUESTION, NAME, PROFILE, EARLIER = "비밀질문 鸟儿的秘密问题怎么办啊", "비밀이름", "비밀프로필", "비밀대화"
ANSWER, SUPPLEMENT, NOTES = "비밀대답", "秘密补充", "비밀메모"
USAGE = {"prompt_tokens": 1234, "completion_tokens": 567, "total_tokens": 1801}


@pytest.fixture
def sent(monkeypatch):
    """추적을 켜고 LangSmith가 받은 것을 돌려준다: sent() -> str"""
    received = []

    class LangSmith(BaseHTTPRequestHandler):
        def do_POST(self):
            body = self.rfile.read(int(self.headers["Content-Length"])) if self.headers["Content-Length"] else b"".join(
                iter(self._chunk, b""))
            encoding = self.headers.get("Content-Encoding", "")
            if encoding == "zstd":
                body = zstandard.ZstdDecompressor().stream_reader(BytesIO(body), read_across_frames=True).read()
            elif encoding == "gzip":
                body = gzip.decompress(body)
            received.append(body.decode("utf-8"))
            self.send_response(202)
            self.end_headers()

        do_PATCH = do_POST

        def _chunk(self) -> bytes:
            size = int(self.rfile.readline(), 16)
            data = self.rfile.read(size)
            self.rfile.readline()
            return data

        def do_GET(self):  # /info
            self.send_response(404)
            self.end_headers()

        def log_message(self, *args):
            pass

    server = ThreadingHTTPServer(("127.0.0.1", 0), LangSmith)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    url = f"http://127.0.0.1:{server.server_port}"
    for key, value in {
        "LANGSMITH_TRACING": "true", "LANGCHAIN_TRACING_V2": "true",
        "LANGSMITH_ENDPOINT": url, "LANGCHAIN_ENDPOINT": url,
        "LANGSMITH_API_KEY": "test", "LANGCHAIN_API_KEY": "test",
        # 가리는 기능을 끄는 값이 들어 있어도 같아야 한다.
        "LANGSMITH_ALLOW_UNPROCESSED_PAYLOADS": "true",
        "LANGSMITH_HIDE_INPUTS": "false", "LANGSMITH_HIDE_OUTPUTS": "false", "LANGSMITH_HIDE_METADATA": "false",
    }.items():
        monkeypatch.setenv(key, value)
    _forget_clients()

    def read() -> str:
        for client in [o for o in gc.get_objects() if type(o) is langsmith.Client]:
            client.flush()
        return "\n".join(received)

    yield read
    read()
    server.shutdown()
    monkeypatch.undo()
    _forget_clients()


def _forget_clients():
    from app.services import ai_trace

    langsmith_utils.get_env_var.cache_clear()
    run_trees._CLIENT = None
    ai_trace._client.cache_clear()


@pytest.fixture
def usage(fakes, monkeypatch):
    """OpenAI처럼 토큰 수를 함께 돌려준다. 스트림에서는 마지막 조각에 온다."""
    fake = AsyncCompletions.create

    async def create(self, **request):
        response = await fake(self, **request)
        if not request.get("stream"):
            response.usage = SimpleNamespace(**USAGE)
            return response

        async def chunks():
            async for chunk in response:
                yield chunk
            if request.get("stream_options", {}).get("include_usage"):
                yield SimpleNamespace(choices=[], usage=SimpleNamespace(**USAGE))

        return chunks()

    monkeypatch.setattr(AsyncCompletions, "create", create)


@pytest.fixture
def deepseek(monkeypatch):
    real = httpx.AsyncClient

    def answer(request):
        return httpx.Response(200, json={"choices": [{"message": {"content": SUPPLEMENT}}], "usage": USAGE})

    monkeypatch.setattr(deepseek_service, "SEND_TO_DEEPSEEK", True)  # 다시 켜도 기록에는 숫자만 남아야 한다
    monkeypatch.setattr(deepseek_service.settings, "deepseek_api_key", "test")
    monkeypatch.setattr(deepseek_service.httpx, "AsyncClient",
                        lambda **options: real(transport=httpx.MockTransport(answer), **options))


@pytest.fixture
def bird(user, new_pet):
    return new_pet(user, name=NAME)


def photo() -> bytes:
    out = BytesIO()
    Image.new("RGB", (64, 48), "green").save(out, "JPEG")
    return out.getvalue()


def ask(user, bird, path):
    return user.post(path, json={
        "query": QUESTION, "pet_id": bird["id"], "pet_profile_context": PROFILE,
        "history": [{"role": "user", "content": EARLIER}, {"role": "assistant", "content": EARLIER}]})


def check_photo(user, bird, mode):
    return user.post(f"/pets/{bird['id']}/health-checks/analyze", data={"mode": mode, "language": "zh", "notes": NOTES},
                     files={"image": ("비밀파일.jpg", photo(), "image/jpeg")})


CALLS = {
    "ai_encyclopedia_ask": lambda user, bird: ask(user, bird, "/ai/encyclopedia"),
    "ai_encyclopedia_ask_stream_core": lambda user, bird: ask(user, bird, "/ai/encyclopedia/stream"),
    "ai_vision_health_check": lambda user, bird: check_photo(user, bird, "food"),
}


def private(user, bird) -> list[str]:
    me = user.get("/users/me/profile").json()
    return [QUESTION, "秘密", "비밀", PROFILE, ANSWER, SUPPLEMENT, NOTES, bird["id"], me["id"], me["email"],
            base64.b64encode(photo()).decode()[:40], "data:image", "앵박사", "鸟友圈"]


def escaped(text: str) -> str:
    return json.dumps(text)[1:-1]


@pytest.mark.parametrize("name", CALLS)
@pytest.mark.parametrize("failing", [False, True])
def test_a_trace_holds_only_numbers(user, bird, fakes, usage, deepseek, sent, name, failing):
    fakes.ai_reply = RuntimeError(f"{QUESTION} {bird['id']}") if failing else json.dumps(
        {"identified_items": [{"name": ANSWER, "safety": "safe", "note": ANSWER}], "nutrition_balance": ANSWER},
        ensure_ascii=False)
    with contextlib.suppress(RuntimeError):  # 백과사전은 오류를 그대로 올린다(앱에는 500)
        CALLS[name](user, bird)

    trace = sent()
    # 이 장치가 추적을 정말 잡는지
    assert name in trace and "deepseek_chinese_supplement" in trace
    for word in private(user, bird):
        assert word not in trace and escaped(word) not in trace
    assert ("RuntimeError" in trace) is failing
    # DeepSeek은 성공했으니 토큰 수가 언제나 있다. AI 호출이 성공하면 둘 다 있다.
    assert trace.count('"input_tokens":1234') == trace.count('"output_tokens":567') == (1 if failing else 2)
    assert "gpt-4o" in trace and "deepseek-flash" in trace


@pytest.mark.parametrize("failing", [False, True])
def test_a_photo_trace_holds_only_numbers(user, bird, fakes, usage, sent, failing):
    fakes.ai_reply = RuntimeError(NOTES) if failing else json.dumps(
        {"visible": True, "signs": ["body_fluffed"], "needs_vet_now": False})
    check_photo(user, bird, "full_body")

    trace = sent()
    assert "ai_photo_signs" in trace
    for word in [*private(user, bird), "body_fluffed", "蓬起", "full_body"]:
        assert word not in trace and escaped(word) not in trace
    assert ("RuntimeError" in trace) is failing
    assert ('"input_tokens":1234' in trace) is not failing


def test_a_trace_has_no_other_fields(user, bird, fakes, usage, sent):
    ask(user, bird, "/ai/encyclopedia")
    parts = [part for part in sent().split("\r\n") if part.startswith("{")]
    [run] = [json.loads(part) for part in parts if '"name":"ai_encyclopedia_ask"' in part.replace(" ", "")]
    assert (run["name"], run["run_type"]) == ("ai_encyclopedia_ask", "llm")
    assert run["start_time"] < run["end_time"]
    assert set(run) <= {"id", "trace_id", "dotted_order", "session_name", "name", "run_type", "start_time", "end_time",
                        "extra", "tags", "inputs", "outputs", "events"}
    rest = [json.loads(part) for part in parts if part != json.dumps(run)]
    extra = run.get("extra") or next(part for part in rest if "metadata" in part)
    assert extra == {"metadata": {
        "ls_provider": "openai", "ls_model_name": "gpt-4o-mini",
        "usage_metadata": {"input_tokens": 1234, "output_tokens": 567, "total_tokens": 1801}}}


def test_an_answer_does_not_wait_for_a_broken_trace(user, bird, fakes, monkeypatch, caplog):
    from app.services import ai_trace

    def broken():
        raise ValueError(QUESTION)

    monkeypatch.setattr(ai_trace, "tracing_is_enabled", broken)
    assert ask(user, bird, "/ai/encyclopedia").json()["answer"] == "테스트 답변"
    assert "AI trace not sent: ValueError" in caplog.text


def test_nothing_is_sent_when_tracing_is_off(user, bird, fakes, sent, monkeypatch):
    for name in ("LANGSMITH_TRACING", "LANGCHAIN_TRACING_V2"):
        monkeypatch.setenv(name, "false")
    langsmith_utils.get_env_var.cache_clear()
    ask(user, bird, "/ai/encyclopedia")
    assert sent() == ""
