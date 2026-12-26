"""지식 마크다운을 잘라 벡터 DB(pgvector)에 올린다. DB는 언제나 지금 파일과 똑같아진다.

    cd backend
    VECTOR_DATABASE_URL=postgresql://... OPENAI_API_KEY=... python -m scripts.load_knowledge --dry-run
    VECTOR_DATABASE_URL=postgresql://... OPENAI_API_KEY=... python -m scripts.load_knowledge

바뀐 조각만 새로 임베딩하고, 파일에서 사라지거나 고쳐진 옛 조각은 지운다. 임베딩을 모두 만든 뒤 한 트랜잭션으로
바꾸므로 도중에 실패하면 DB는 그대로이고, 올리는 동안에도 검색은 옛 내용으로 계속된다.

--dry-run   무엇이 바뀌는지만 보여 주고 임베딩도 저장도 하지 않는다.
--reembed   바뀌지 않은 조각도 모두 다시 임베딩한다(임베딩 모델을 바꿨을 때).
--shrink-ok 조각이 절반 넘게 사라져도 올린다. 없으면 잘못된 폴더에서 돌린 것으로 보고 멈춘다.
"""
import argparse
import asyncio
import hashlib
import logging
import sys
from collections.abc import Awaitable, Callable
from pathlib import Path
from urllib.parse import urlsplit

from sqlalchemy import text

# Add agent/ to path for chunker import
PROJECT_ROOT = Path(__file__).parent.parent.parent
sys.path.insert(0, str(PROJECT_ROOT / "agent"))

from chunker import discover_knowledge_files, parse_markdown_into_chunks  # noqa: E402

logger = logging.getLogger(__name__)

KNOWLEDGE_DIRS = {
    "en": PROJECT_ROOT / "knowledge",
    "zh": PROJECT_ROOT / "knowledge-zh",
    "ko": PROJECT_ROOT / "knowledge-ko",
}
EMBEDDING_BATCH_SIZE = 100

_UPSERT = text("""
    INSERT INTO knowledge_chunks
        (id, content, embedding, source, category, language, section_title, chunk_hash, created_at)
    VALUES
        (gen_random_uuid(), :content, CAST(:embedding AS vector), :source, :category, :language, :section_title,
         :chunk_hash, now())
    ON CONFLICT (chunk_hash) DO UPDATE SET embedding = EXCLUDED.embedding, section_title = EXCLUDED.section_title
""")

Embed = Callable[[list[str]], Awaitable[list[list[float]]]]


class WouldShrink(Exception):
    """조각이 절반 넘게 사라진다. 잘못된 폴더에서 돌렸을 수 있다."""


def read_chunks(dirs: dict[str, Path] = KNOWLEDGE_DIRS) -> dict[str, dict]:
    """해시마다 조각 하나. 폴더가 없거나 비었으면 그 언어를 통째로 지우게 되므로 멈춘다."""
    chunks = {}
    for language, folder in dirs.items():
        files = discover_knowledge_files(folder)
        if not files:
            raise FileNotFoundError(f"no knowledge files in {folder}")
        for file in files:
            for chunk in parse_markdown_into_chunks(
                    content=file["path"].read_text(encoding="utf-8"), source=file["source"], category=file["category"],
                    language=language):
                key = f"{language}:{chunk['source']}:{chunk['content']}"
                chunks[hashlib.sha256(key.encode()).hexdigest()] = chunk
    return chunks


async def sync(
    sessions, chunks: dict[str, dict], embed: Embed, *, dry_run: bool = False, reembed: bool = False, shrink_ok: bool = False,
) -> dict[str, int]:
    async with sessions() as db:
        stored = set((await db.execute(text("SELECT chunk_hash FROM knowledge_chunks"))).scalars())
    gone = stored - chunks.keys()
    new = [key for key in chunks if reembed or key not in stored]
    result = {"files": len({(c["language"], c["source"]) for c in chunks.values()}), "chunks": len(chunks),
              "before": len(stored), "embedded": len(new), "deleted": len(gone)}
    if len(chunks) * 2 < len(stored) and not shrink_ok:
        raise WouldShrink(result)
    if dry_run:
        return result

    embeddings: list[list[float]] = []
    for start in range(0, len(new), EMBEDDING_BATCH_SIZE):
        embeddings += await embed([chunks[key]["content"] for key in new[start:start + EMBEDDING_BATCH_SIZE]])
        logger.info("embedded %d/%d", len(embeddings), len(new))

    async with sessions() as db, db.begin():
        if gone:
            await db.execute(text("DELETE FROM knowledge_chunks WHERE chunk_hash = ANY(:gone)"), {"gone": list(gone)})
        if new:
            await db.execute(_UPSERT, [
                {**chunks[key], "embedding": str(embedding), "chunk_hash": key}
                for key, embedding in zip(new, embeddings, strict=True)])
    return result


async def main(args: argparse.Namespace) -> None:
    from app.config import get_settings
    from app.database import vector_session_factory
    from app.services.embedding_service import create_embeddings_batch

    if vector_session_factory is None:
        raise SystemExit("VECTOR_DATABASE_URL is not set")
    target = urlsplit(get_settings().vector_database_url)
    logger.info("target: %s:%s", target.hostname, target.port)
    result = await sync(
        vector_session_factory, read_chunks(), create_embeddings_batch,
        dry_run=args.dry_run, reembed=args.reembed, shrink_ok=args.shrink_ok)
    logger.info("%s %s", "would load" if args.dry_run else "loaded", result)


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO, format="%(levelname)s  %(message)s")
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for flag in ("--dry-run", "--reembed", "--shrink-ok"):
        parser.add_argument(flag, action="store_true")
    asyncio.run(main(parser.parse_args()))
