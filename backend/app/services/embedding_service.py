"""
Embedding service — OpenAI text-embedding-3-large + HyDE hypothetical document generation.

Reuses proven HyDE prompt from agent/vector_store.py.
"""
import asyncio
import logging

from openai import AsyncOpenAI

from app.config import get_settings

logger = logging.getLogger(__name__)

settings = get_settings()

_openai_client = AsyncOpenAI(api_key=settings.openai_api_key)
# 단건 호출용 fail-fast 클라이언트 — 배치 임베딩(load_knowledge)은 기본 클라이언트 유지
_fast_openai_client = _openai_client.with_options(
    timeout=settings.openai_timeout_seconds, max_retries=1
)

# 길게 쓰게 하면 hyde_timeout_seconds를 자주 넘겨 버려진다. 150-300단어는 넷 중 셋이 5초를 넘었고, 60-100단어는
# 2.5초쯤 걸리고 맞는 문서도 덜 찾지 않았다(2026-12-26).
HYDE_PROMPT = (
    "You are an expert avian veterinarian. "
    "Given the following question about parrots or companion birds, "
    "write a detailed, factual answer as if it were an excerpt from a veterinary reference document. "
    "Include specific medical terms, species names, symptoms, treatments, nutritional facts, or injury/trauma management details as relevant. "
    "IMPORTANT: Always write your answer in English, regardless of the question's language. "
    "Write 60-100 words.\n\n"
    "Question: {query}\n\n"
    "Detailed reference answer:"
)


async def create_embedding(text: str) -> list[float]:
    """Create a single embedding vector using text-embedding-3-large."""
    response = await _fast_openai_client.embeddings.create(
        model=settings.embedding_model,
        input=text,
    )
    return response.data[0].embedding


async def create_embeddings_batch(texts: list[str]) -> list[list[float]]:
    """Create embeddings for a batch of texts (max 2048 per call)."""
    response = await _openai_client.embeddings.create(
        model=settings.embedding_model,
        input=texts,
    )
    sorted_data = sorted(response.data, key=lambda x: x.index)
    return [d.embedding for d in sorted_data]


async def generate_hypothetical_document(
    query: str, timeout_seconds: float | None = None
) -> str:
    """HyDE: Generate a hypothetical English reference document for the query.

    Used to improve cross-lingual vector search accuracy.
    Falls back to original query on failure or timeout.
    """
    if timeout_seconds is None:
        timeout_seconds = settings.hyde_timeout_seconds
    try:
        response = await asyncio.wait_for(
            _openai_client.chat.completions.create(
                model=settings.hyde_model,
                messages=[
                    {"role": "user", "content": HYDE_PROMPT.format(query=query)},
                ],
                temperature=0.0,
                max_tokens=200,
                store=False,  # 보호자의 질문을 OpenAI의 대화 기록에 남기지 않는다
            ),
            timeout=timeout_seconds,
        )
        result = response.choices[0].message.content
        return result if result else query
    except asyncio.TimeoutError:
        logger.warning(
            f"HyDE generation timed out after {timeout_seconds}s — falling back to original query"
        )
        return query
    except Exception as e:
        # 오류 글에 질문이 섞일 수 있어 종류만 남긴다.
        logger.warning("HyDE generation failed, falling back to original query: %s", type(e).__name__)
        return query
