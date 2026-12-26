"""
Vector search service — question + HyDE, pgvector cosine similarity search.

Uses a SEPARATE vector database (vector_session_factory) from the main app DB.
Graceful degradation: returns empty list on any failure.
The AI service continues to work normally without knowledge context.
"""
import asyncio
import logging
import math
import time
from collections.abc import Sequence

from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from app.config import get_settings
from app.services.embedding_service import create_embedding, generate_hypothetical_document

logger = logging.getLogger(__name__)

# 한 나라의 법, 시세, 병원, 가게 이야기. 문서의 언어로 묻는 사람에게만 찾아 준다. (문서의 언어, source의 LIKE)
_LOCAL_DOCUMENTS = {
    "zh": ["legal/%", "market/%", "culture/%", "health/avian-hospitals.md", "nutrition/local-food-brands.md"],
    "ko": ["korea/%"],
}

settings = get_settings()

# Module-level availability state with TTL-based re-check
_vector_search_available: bool = False
_last_check_time: float = 0.0
_RECHECK_INTERVAL_SECONDS: float = 60.0  # False 상태에서 60초마다 재확인


def _get_vector_session_factory():
    """Lazy import to avoid circular dependency at module load time."""
    from app.database import vector_session_factory
    return vector_session_factory


async def check_vector_search_available(db: AsyncSession) -> bool:
    """Check if knowledge_chunks table exists and has data."""
    global _vector_search_available, _last_check_time
    try:
        result = await db.execute(text("SELECT 1 FROM knowledge_chunks LIMIT 1"))
        row = result.first()
        _vector_search_available = row is not None
        _last_check_time = time.monotonic()
        if _vector_search_available:
            logger.info("Vector search available: knowledge chunks detected")
        else:
            logger.warning("Vector search: knowledge_chunks table is empty")
    except Exception as e:
        _vector_search_available = False
        _last_check_time = time.monotonic()
        logger.warning(f"Vector search unavailable: {e}")
    return _vector_search_available


async def _ensure_available() -> bool:
    """Return cached availability, re-checking with TTL if currently False."""
    global _vector_search_available, _last_check_time

    factory = _get_vector_session_factory()
    if factory is None:
        return False

    if _vector_search_available:
        return True

    # False 상태일 때만 TTL 기반 재확인
    now = time.monotonic()
    if now - _last_check_time >= _RECHECK_INTERVAL_SECONDS:
        async with factory() as vdb:
            await check_vector_search_available(vdb)
    return _vector_search_available


async def search_knowledge(
    query: str,
    top_k: int | None = None,
    category: str | None = None,
    use_hyde: bool = True,
    timeout_seconds: float = 15.0,
    *,
    asker_language: str | None = None,
    species: Sequence[str] = (),
    earlier: Sequence[str] = (),
) -> list[dict]:
    """Search knowledge base using HyDE + pgvector cosine similarity.

    [asker_language]는 질문한 언어(ko, en, zh). 다른 나라의 법이나 병원 문서를 빼는 데 쓰고, 모르면 모두 뺀다.
    [species]는 질문한 새의 종, [earlier]는 같은 대화에서 보호자가 앞서 한 질문(오래된 순). "그럼 얼마나 줘요?"처럼
    질문만으로는 무엇을 찾을지 모를 때 쓴다.

    Uses its own vector DB session internally — no external db parameter needed.
    Returns empty list on any failure (graceful degradation).
    """
    if not await _ensure_available():
        return []

    if top_k is None:
        top_k = settings.vector_search_top_k

    started = time.monotonic()
    try:
        results = await asyncio.wait_for(
            _search_knowledge_impl(query, species, earlier, top_k, category, asker_language, use_hyde),
            timeout=timeout_seconds,
        )
        # 어떤 문서가 나왔는지는 무엇을 물었는지 드러내므로 숫자만 남긴다.
        logger.info("Knowledge search: results=%d best=%.3f ms=%d asker=%s", len(results),
                    max((r["similarity"] for r in results), default=0), (time.monotonic() - started) * 1000, asker_language)
        return results
    except asyncio.TimeoutError:
        logger.warning(f"Vector search timed out after {timeout_seconds}s (query_len={len(query)})")
        return []
    except Exception as e:
        logger.warning("Vector search failed: %s", type(e).__name__)  # 오류 글에 질문이 섞일 수 있다
        return []


def _with_context(question: str, species: Sequence[str], earlier: Sequence[str]) -> str:
    lines = [f"Bird: {', '.join(species)}"] if species else []
    lines += [f"Asked before: {before}" for before in earlier]
    return "\n".join([*lines, f"Asked now: {question}"]) if lines else question


def _together(*embeddings: list[float]) -> list[float]:
    """길이를 1로 맞춰 더한 것. 어느 쪽과도 가까운 문서를 찾는다."""
    return [sum(values) for values in zip(*([x / (math.hypot(*e) or 1) for x in e] for e in embeddings), strict=True)]


async def _embed_question(question: str, species: Sequence[str], earlier: Sequence[str], use_hyde: bool) -> list[float]:
    """질문과, 질문에 답하는 영어 가상 문서(HyDE)를 함께 쓴다. 한쪽만 쓸 때보다 맞는 문서를 더 찾는다
    (scripts/measure_knowledge_search.py). 종은 가상 문서에 넣지 않는다. 넣으면 증상 대신 그 종의 소개를 찾는다.
    """
    asked = create_embedding(_with_context(question, species, earlier))
    if not use_hyde:
        return await asked

    async def imagined() -> list[float]:
        return await create_embedding(await generate_hypothetical_document(_with_context(question, (), earlier)))
    return _together(*await asyncio.gather(asked, imagined()))


async def _search_knowledge_impl(
    query: str,
    species: Sequence[str],
    earlier: Sequence[str],
    top_k: int,
    category: str | None,
    asker_language: str | None,
    use_hyde: bool,
) -> list[dict]:
    query_embedding = await _embed_question(query, species, earlier, use_hyde)

    # Step 2: pgvector cosine distance search
    max_distance = 1.0 - settings.vector_search_min_similarity

    where_clauses = []
    params: dict = {
        "embedding": str(query_embedding),
        "top_k": top_k,
        "max_distance": max_distance,
    }

    if category:
        where_clauses.append("category = :category")
        params["category"] = category
    for language, sources in _LOCAL_DOCUMENTS.items():
        if language != asker_language:
            where_clauses.append(f"NOT (language = '{language}' AND source LIKE ANY(:local_{language}))")
            params[f"local_{language}"] = sources

    where_sql = ""
    if where_clauses:
        where_sql = "AND " + " AND ".join(where_clauses)

    sql = text(f"""
        SELECT content, source, category, language, section_title,
               1 - (embedding <=> CAST(:embedding AS vector)) AS similarity
        FROM knowledge_chunks
        WHERE (embedding <=> CAST(:embedding AS vector)) < :max_distance
        {where_sql}
        ORDER BY embedding <=> CAST(:embedding AS vector)
        LIMIT :top_k
    """)

    factory = _get_vector_session_factory()
    async with factory() as vdb:
        result = await vdb.execute(sql, params)
        rows = result.all()

    results = [
        {
            "content": row.content,
            "source": row.source,
            "category": row.category,
            "language": row.language,
            "section_title": row.section_title,
            "similarity": round(float(row.similarity), 4),
        }
        for row in rows
    ]

    # CB-9: Lightweight re-ranking — boost results with query keyword overlap
    return _rerank_results(query, results)


def _rerank_results(query: str, results: list[dict]) -> list[dict]:
    """CB-9: Re-rank vector search results by combining embedding similarity with keyword overlap.

    Adds a keyword overlap bonus to the similarity score to surface results that
    contain exact query terms. No external dependencies required.
    """
    if not results:
        return results

    query_terms = set(query.lower().split())
    for r in results:
        content_lower = r["content"].lower()
        overlap = sum(1 for term in query_terms if term in content_lower)
        overlap_ratio = overlap / max(len(query_terms), 1)
        # Blend: 80% embedding similarity + 20% keyword overlap
        r["_combined_score"] = r["similarity"] * 0.8 + overlap_ratio * 0.2

    results.sort(key=lambda x: x["_combined_score"], reverse=True)

    # Clean up internal scoring field
    for r in results:
        r.pop("_combined_score", None)

    return results


def format_knowledge_context(results: list[dict]) -> str | None:
    """Format search results into a knowledge context string for the system prompt.

    Returns None if no results.
    """
    if not results:
        return None

    parts = ["[Avian Care Knowledge Base]"]
    for r in results:
        source_label = r["source"].replace("/", " > ").replace("-", " ").replace(".md", "")
        title = r["section_title"] or "General"
        parts.append(
            f"\n--- {source_label} ({title}) [relevance: {r['similarity']:.2f}] ---"
        )
        parts.append(r["content"])

    return "\n".join(parts)
