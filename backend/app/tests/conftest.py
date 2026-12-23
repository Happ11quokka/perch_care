"""서버 API 테스트 환경. 쓰는 법은 README.md 참고.

- 실행할 때마다 임시 Postgres를 띄우고 끝나면 지운다. 유닉스 소켓으로만 열려서
  포트가 겹치지 않고, 바깥 DB 주소가 끼어들 자리도 없다.
- 빈 DB에 마이그레이션을 모두 적용한 원본을 만들고, 테스트마다 새로 복제해서 쓴다.
- DB fixture를 쓰지 않는 테스트에서는 Postgres를 띄우지 않는다.
"""
import asyncio
import inspect
import atexit
import os
import shutil
import signal
import subprocess
import sys
import tempfile
import time
from pathlib import Path
from types import SimpleNamespace

import asyncpg
import pytest

from app.config import Settings, get_settings

BACKEND = Path(__file__).resolve().parents[2]
# 소켓 경로는 103자를 넘을 수 없어 짧은 /tmp를 쓴다.
TMP = Path(tempfile.mkdtemp(prefix="perch-test-", dir="/tmp"))
atexit.register(shutil.rmtree, TMP, ignore_errors=True)
# 시간 초과 등으로 종료 신호를 받아도 Ctrl-C처럼 Postgres를 정리하고 끝낸다.
signal.signal(signal.SIGTERM, signal.default_int_handler)


def _url(database: str) -> str:
    return f"postgresql+asyncpg://postgres@/{database}?host={TMP}"


def require_test_database(url: str) -> None:
    """이번 실행이 띄운 임시 Postgres가 아니면 테스트 전체를 멈춘다."""
    if url != _url("perch_test"):
        pytest.exit("테스트는 임시 Postgres에서만 실행합니다. 다른 DB 주소가 설정되어 있습니다.", returncode=3)


# 앱을 import하기 전에 설정을 고정한다. .env와 셸에 있는 값(운영 DB 주소, API 키)은 쓰지 않는다.
Settings.model_config["env_file"] = None
for _key in [k for k in os.environ if k.lower() in Settings.model_fields]:
    del os.environ[_key]
(TMP / "uploads").mkdir()
os.environ.update(
    DATABASE_URL=_url("perch_test"),
    JWT_SECRET="test-secret-only-for-throwaway-databases",
    OPENAI_API_KEY="test-key",
    UPLOAD_DIR=str(TMP / "uploads"),
    LANGCHAIN_TRACING_V2="false",  # LangSmith로 기록을 보내지 않는다
    LANGSMITH_TRACING="false",
    TZ="UTC",  # 운영 서버와 같은 시간대
)
time.tzset()
require_test_database(get_settings().database_url)

from fastapi.testclient import TestClient  # noqa: E402
from openai.resources.chat.completions import AsyncCompletions  # noqa: E402
from sqlalchemy import text  # noqa: E402
from sqlalchemy.ext.asyncio import create_async_engine  # noqa: E402
from sqlalchemy.pool import NullPool  # noqa: E402

from app.database import async_session_factory  # noqa: E402
from app.limiter import limiter  # noqa: E402
from app.main import app  # noqa: E402
from app.services import notify_service, push_service  # noqa: E402
from app.utils import email, security  # noqa: E402

# TestClient는 요청마다 이벤트 루프가 달라서 커넥션을 재사용할 수 없다.
async_session_factory.configure(bind=create_async_engine(_url("perch_test"), poolclass=NullPool))


# ── DB ──────────────────────────────────────────────────────────────

def _admin(*statements: str) -> None:
    async def run():
        conn = await asyncpg.connect(host=str(TMP), user="postgres", database="postgres")
        try:
            for statement in statements:
                await conn.execute(statement)
        finally:
            await conn.close()

    asyncio.run(run())


@pytest.fixture(scope="session")
def _postgres():
    """임시 Postgres를 띄우고 마이그레이션을 모두 적용한 원본 DB를 만든다."""
    if not shutil.which("initdb"):
        pytest.exit("Postgres가 필요합니다: initdb와 pg_ctl을 PATH에 넣어 주세요.", returncode=3)

    def run(*command, **env):
        done = subprocess.run(command, cwd=BACKEND, env={**os.environ, "LC_ALL": "C", **env},
                              stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        assert done.returncode == 0, f"{command[0]} 실패:\n{done.stdout}"

    data = str(TMP / "data")
    run("initdb", "-D", data, "-U", "postgres", "-A", "trust", "-E", "UTF8", "--locale=C", "--no-sync")
    options = f"-c listen_addresses='' -c unix_socket_directories={TMP} -c timezone=UTC -c fsync=off"
    run("pg_ctl", "start", "-w", "-D", data, "-l", str(TMP / "postgres.log"), "-o", options)
    try:
        _admin("CREATE DATABASE perch_template")
        # 운영 배포와 같은 `alembic upgrade head`. backend/alembic 폴더가 패키지를 가리지 않게 -I를 쓴다.
        run(sys.executable, "-I", "-c", "from alembic.config import main; main()", "upgrade", "head",
            DATABASE_URL=_url("perch_template"))
        yield
    finally:
        run("pg_ctl", "stop", "-D", data, "-m", "immediate")


@pytest.fixture
def database(_postgres):
    """마이그레이션만 끝난 새 DB. 이전 테스트의 데이터는 남지 않는다."""
    require_test_database(get_settings().database_url)
    _admin("DROP DATABASE IF EXISTS perch_test WITH (FORCE)",
           "CREATE DATABASE perch_test TEMPLATE perch_template")
    limiter.reset()


@pytest.fixture
def sql(database):
    """API로 만들거나 볼 수 없는 데이터만 직접 다룬다: sql("SELECT ... WHERE id = :id", id=...)"""
    def run(statement: str, **params) -> list[dict]:
        async def execute():
            async with async_session_factory() as session:
                result = await session.execute(text(statement), params)
                rows = [dict(row) for row in result.mappings()] if result.returns_rows else []
                await session.commit()
                return rows

        return asyncio.run(execute())

    return run


# ── 가짜 ─────────────────────────────────────────────────────────────

@pytest.fixture
def fakes(monkeypatch):
    """AI, 푸시, 메일, 소셜 토큰 검증만 바꾼다. 나머지는 실제 코드가 돈다."""
    f = SimpleNamespace(
        ai_reply="테스트 답변",      # OpenAI가 돌려줄 글. 예외를 넣으면 그 예외가 나고, 함수를 넣으면 요청마다 부른다(늦는 답은 async 함수)
        ai_requests=[],             # OpenAI에 보낸 요청
        pushes=[],                  # 보낸 푸시: token, title, body, data
        push_result=(True, False),  # (성공 여부, 만료된 토큰인지)
        emails=[],                  # 보낸 코드 메일: to, code, language
        notices=[],                 # 코드가 없는 안내 메일: to, subject, text, html
        social={},                  # 소셜 토큰 → 검증된 신원. 없는 토큰은 검증 실패
    )

    async def ai(self, **request):
        f.ai_requests.append(request)
        reply = f.ai_reply(request) if callable(f.ai_reply) else f.ai_reply
        if inspect.isawaitable(reply):
            reply = await reply
        if isinstance(reply, Exception):
            raise reply
        if request.get("stream"):
            return _ai_stream(reply)
        return SimpleNamespace(choices=[SimpleNamespace(message=SimpleNamespace(content=reply))])

    def push(token, title, body, data, access_token):
        f.pushes.append({"token": token, "title": title, "body": body, "data": data})
        return f.push_result

    monkeypatch.setattr(AsyncCompletions, "create", ai)
    monkeypatch.setattr(push_service, "is_configured", lambda: True)
    monkeypatch.setattr(push_service, "_get_access_token", lambda: "test")
    monkeypatch.setattr(push_service, "_send_single", push)
    monkeypatch.setattr(email, "send_reset_code_email",
                        lambda to_email, code, language: f.emails.append(
                            {"to": to_email, "code": code, "language": language}))
    monkeypatch.setattr(email, "send_signup_code_email",
                        lambda to_email, code, language: f.emails.append(
                            {"to": to_email, "code": code, "language": language}))
    monkeypatch.setattr(email, "_deliver",
                        lambda to_email, subject, text, html: f.notices.append(
                            {"to": to_email, "subject": subject, "text": text, "html": html}))
    for verify in ("verify_google_id_token", "verify_apple_id_token", "verify_kakao_access_token"):
        monkeypatch.setattr(security, verify, f.social.get)
    return f


@pytest.fixture
def send_pushes(database, fakes):
    """요청이 저장해 둔 푸시를 보낸다. 운영에서는 스케줄러가 5초마다 한다. 결과는 fakes.pushes에 있다."""
    return lambda: asyncio.run(notify_service.deliver_pending())


async def _ai_stream(reply: str):
    for i in range(0, len(reply), 5):
        yield SimpleNamespace(choices=[SimpleNamespace(delta=SimpleNamespace(content=reply[i:i + 5]))])


# ── 사용자와 새 ───────────────────────────────────────────────────────

def _client(ip: str) -> TestClient:
    async def app_from_ip(scope, receive, send):
        await app({**scope, "client": (ip, 50000)}, receive, send)

    # `with` 없이 써서 lifespan(create_all, 스케줄러)을 띄우지 않는다. 표는 마이그레이션으로만 생긴다.
    return TestClient(app_from_ip, base_url="http://testserver/api/v1")


@pytest.fixture
def client(database, fakes):
    """로그인하지 않은 앱: client.post("/auth/login", json=...)"""
    return _client("10.0.0.1")


@pytest.fixture
def new_user(client):
    """가입한 사용자를 만든다. 결과는 로그인된 클라이언트다: new_user().get("/pets/")"""
    count = 0

    def make(email: str | None = None) -> TestClient:
        nonlocal count
        count += 1
        # 호출 제한이 IP별이라 사용자마다 IP를 다르게 준다.
        api = _client(f"10.0.1.{count}")
        r = api.post("/auth/signup", json={"email": email or f"user{count}@example.com",
                                           "password": "password1", "nickname": f"보호자{count}"})
        assert r.status_code == 200, r.text
        api.headers["Authorization"] = f"Bearer {r.json()['access_token']}"
        return api

    return make


@pytest.fixture
def user(new_user):
    return new_user()


@pytest.fixture
def operator(database, fakes, monkeypatch):
    """운영자 키를 가진 클라이언트: operator.get("/admin/...")"""
    monkeypatch.setattr(get_settings(), "admin_api_key", "test-operator-key")
    api = _client("10.0.2.1")
    api.headers["X-Admin-API-Key"] = "test-operator-key"
    return api


@pytest.fixture
def new_pet():
    """새를 등록하고 응답을 돌려준다: new_pet(user, growth_stage="adult")"""
    def make(owner: TestClient, **fields) -> dict:
        r = owner.post("/pets/", json={"name": "코코", "species": "앵무새", **fields})
        assert r.status_code == 201, r.text
        return r.json()

    return make


@pytest.fixture
def pet(user, new_pet):
    return new_pet(user)
