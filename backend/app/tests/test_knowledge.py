"""지식 문서: 자르기, 벡터 DB에 올리기, 찾기. OpenAI를 부르지 않는다."""
import logging

import pytest
import pytest_asyncio
from sqlalchemy import text
from sqlalchemy.ext.asyncio import async_sessionmaker, create_async_engine
from sqlalchemy.pool import NullPool

from app.database import async_session_factory
from app.services import vector_search_service
from app.tests.test_consultations import ask, reply
from scripts import load_knowledge
from scripts.load_knowledge import WouldShrink, parse_markdown_into_chunks, read_chunks, sync


def cut(content, language="ko"):
    return parse_markdown_into_chunks(content=content, source="health/a.md", category="health", language=language)


# ── 자르기 ────────────────────────────────────────────────────────────

def test_a_short_section_is_kept_and_an_empty_one_is_not():
    chunks = cut("# 응급\n\n## 감전\n전원을 먼저 끄세요.\n\n## 빈 칸\n\n---\n\n## 나눔\n### 하나\n가\n### 둘\n---\n\n## 참고 자료\n- https://example.com")
    assert [c["content"] for c in chunks] == ["# 응급\n## 감전\n전원을 먼저 끄세요.", "# 응급\n## 나눔 > 하나\n가"]


def test_every_part_of_a_long_section_says_what_it_is_about():
    chunks = cut("# 제목\n## 소제목\n" + "\n\n".join("가" * 600 for _ in range(4)) + "\n\n끝")
    assert len(chunks) > 1 and all(c["content"].startswith("# 제목\n## 소제목\n가") for c in chunks)
    assert all(len(c["content"]) <= 1500 for c in chunks)
    assert "".join(c["content"].split("\n", 2)[2] for c in chunks).replace("\n", "") == "가" * 2400 + "끝"


def test_the_real_documents_can_be_loaded():
    chunks = read_chunks().values()
    assert {c["language"] for c in chunks} == {"ko", "en", "zh"}
    assert any("触电" in c["content"] for c in chunks)
    assert not [c["section_title"] for c in chunks if "example.com" in c["content"] or len(c["section_title"]) > 500]


# ── 올리기와 찾기 ─────────────────────────────────────────────────────

@pytest_asyncio.fixture
async def store(database):
    """임시 Postgres에는 pgvector가 없다. 글로 저장하고 거리는 차이의 합으로 잰다."""
    engine = create_async_engine(async_session_factory.kw["bind"].url, poolclass=NullPool)
    async with engine.begin() as db:
        for statement in (
            "CREATE DOMAIN vector AS text",
            """CREATE FUNCTION far(a text, b text) RETURNS float8 LANGUAGE sql AS $$
                 SELECT sum(abs(x::float8 - y::float8)) FROM ROWS FROM (json_array_elements_text(a::json), json_array_elements_text(b::json)) AS t(x, y) $$""",
            "CREATE OPERATOR <=> (LEFTARG = text, RIGHTARG = text, FUNCTION = far)",
            """CREATE TABLE knowledge_chunks (id uuid PRIMARY KEY, content text NOT NULL, embedding vector NOT NULL, source varchar(500) NOT NULL,
                 category varchar(100) NOT NULL, language varchar(10) NOT NULL, section_title varchar(500) NOT NULL DEFAULT '',
                 chunk_hash varchar(64) NOT NULL UNIQUE, created_at timestamptz NOT NULL)""",
        ):
            await db.execute(text(statement))
    yield async_sessionmaker(engine)
    await engine.dispose()


@pytest.fixture
def folders(tmp_path):
    def write(**files):
        for language, documents in files.items():
            for name, content in documents.items():
                path = tmp_path / language / name
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(content, encoding="utf-8")
        return read_chunks({language: tmp_path / language for language in ("ko", "zh") if (tmp_path / language).exists()})
    return write


async def contents(store):
    async with store() as db:
        return sorted((await db.execute(text("SELECT content FROM knowledge_chunks"))).scalars())


def embedder(fail_after=None):
    seen = []

    async def embed(texts):
        if fail_after is not None and len(seen) >= fail_after:
            raise RuntimeError("api down")
        seen.extend(texts)
        return [[len(t) / 1000] for t in texts]
    embed.seen = seen
    return embed


@pytest.mark.asyncio
async def test_loading_again_replaces_the_old_sentence(store, folders):
    await sync(store, folders(ko={"health/a.md": "# 이유식\n## 온도\n43도\n## 양\n조금"}), embedder())
    embed = embedder()
    result = await sync(store, folders(ko={"health/a.md": "# 이유식\n## 온도\n40도\n## 양\n조금"}), embed)
    assert await contents(store) == ["# 이유식\n## 양\n조금", "# 이유식\n## 온도\n40도"]
    assert embed.seen == ["# 이유식\n## 온도\n40도"]  # 바뀌지 않은 조각은 다시 임베딩하지 않는다
    assert (result["embedded"], result["deleted"]) == (1, 1)


@pytest.mark.asyncio
async def test_a_failed_load_changes_nothing(store, folders, monkeypatch):
    monkeypatch.setattr(load_knowledge, "EMBEDDING_BATCH_SIZE", 1)
    await sync(store, folders(ko={"health/a.md": "# 가\n## 나\n옛글"}), embedder())
    with pytest.raises(RuntimeError):
        await sync(store, folders(ko={"health/a.md": "# 가\n## 나\n새글\n## 다\n새글"}), embedder(fail_after=1))
    assert await contents(store) == ["# 가\n## 나\n옛글"]


@pytest.mark.asyncio
async def test_a_dry_run_changes_nothing(store, folders):
    embed = embedder()
    result = await sync(store, folders(ko={"health/a.md": "# 가\n## 나\n글"}), embed, dry_run=True)
    assert (result["embedded"], embed.seen, await contents(store)) == (1, [], [])


@pytest.mark.asyncio
async def test_a_wrong_folder_does_not_empty_the_store(store, folders, tmp_path):
    many = "# 가\n" + "\n".join(f"## {n}\n글" for n in range(5))
    await sync(store, folders(ko={"health/a.md": many}), embedder())
    fewer = folders(ko={"health/a.md": "# 가\n## 0\n글"})
    with pytest.raises(WouldShrink):
        await sync(store, fewer, embedder())
    assert len(await contents(store)) == 5
    await sync(store, fewer, embedder(), shrink_ok=True)
    assert len(await contents(store)) == 1
    (tmp_path / "empty").mkdir()
    with pytest.raises(FileNotFoundError):
        read_chunks({"en": tmp_path / "empty"})


@pytest.mark.asyncio
@pytest.mark.parametrize("asker, found", [("ko", {"한국 신고", "돌봄", "照顾"}), ("zh", {"中国法律", "돌봄", "照顾"}), ("en", {"돌봄", "照顾"}), (None, {"돌봄", "照顾"})])
async def test_another_countrys_law_is_not_found(store, folders, monkeypatch, caplog, asker, found):
    await sync(store, folders(
        ko={"korea/law.md": "# 한국 신고\n## 가\n글", "care/a.md": "# 돌봄\n## 가\n글"},
        zh={"legal/law.md": "# 中国法律\n## 一\n文", "care/a.md": "# 照顾\n## 一\n文"}), embedder())
    asked = []

    async def write(query):
        asked.append(query)
        return query

    async def embed(text):
        embedded.append(text)
        return [0.0]
    embedded = []
    monkeypatch.setattr(vector_search_service, "generate_hypothetical_document", write)
    monkeypatch.setattr(vector_search_service, "create_embedding", embed)
    monkeypatch.setattr(vector_search_service, "_vector_search_available", True)
    monkeypatch.setattr(vector_search_service, "_get_vector_session_factory", lambda: store)
    with caplog.at_level(logging.INFO):
        results = await vector_search_service.search_knowledge(
            "그럼 얼마나 줘요?", asker_language=asker, species=["왕관앵무"], earlier=["해바라기씨 줘도 돼요?"])
    assert {r["content"].split("\n")[0].lstrip("# ") for r in results} == found
    # 종은 질문에만 붙인다
    talk = "Asked before: 해바라기씨 줘도 돼요?\nAsked now: 그럼 얼마나 줘요?"
    assert asked == [talk] and sorted(embedded) == sorted([talk, "Bird: 왕관앵무\n" + talk])
    assert "results=" in caplog.text
    assert not any(private in caplog.text for private in ("얼마나", "해바라기", "왕관앵무", "care/a.md"))


def test_the_answer_searches_with_the_species_and_earlier_questions(user, new_pet, fakes, monkeypatch):
    searches = []

    async def search(question, **about):
        searches.append((question, about))
        return []
    monkeypatch.setattr(vector_search_service, "search_knowledge", search)
    bird = new_pet(user, breed="왕관앵무")
    fakes.ai_reply = reply()
    first = ask(user, bird, text="해바라기씨 줘도 돼요?")
    ask(user, bird, text="그럼 얼마나 줘요?", conversation=first["conversation"]["id"])
    assert [question for question, _ in searches] == ["해바라기씨 줘도 돼요?", "그럼 얼마나 줘요?"]
    assert searches[0][1] == {"asker_language": "ko", "species": ["왕관앵무"], "earlier": []}
    assert searches[1][1]["earlier"] == ["해바라기씨 줘도 돼요?"]


def test_the_question_and_the_imagined_answer_count_the_same():
    assert vector_search_service._together([3.0, 0.0], [0.0, 0.5]) == [1.0, 1.0]
