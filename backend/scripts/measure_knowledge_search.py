"""앵박사가 질문에 맞는 지식 문서를 찾는지 채점한다. DB에 연결하지 않고 지금 파일로 잰다.

    cd backend
    OPENAI_API_KEY=... python -m scripts.measure_knowledge_search [--misses] [--cache 폴더]

scripts/knowledge_questions.json의 지어낸 질문마다 want의 문서가 위에서 5개 안에 하나라도 있으면 맞은 것이다. 검색 방법마다
  hit    맞은 비율
  first  맞는 문서가 맨 위인 비율
  avoid  avoid의 문서(다른 나라의 법 등)가 하나라도 나온 질문의 수
를 보여 준다. 임베딩과 HyDE 글은 --cache에 남겨 다시 잴 때 쓴다. 실제 사용자의 질문은 넣지 않는다.
"""
import argparse
import asyncio
import hashlib
import json
import os
import sys
import tempfile
import time
from collections import defaultdict
from fnmatch import fnmatch
from pathlib import Path

import numpy as np

# 앱을 불러오기 전에 정한다. 환경 변수가 .env보다 먼저다.
os.environ.update(
    DATABASE_URL="postgresql+asyncpg://none:none@127.0.0.1:1/none", VECTOR_DATABASE_URL="",
    LANGSMITH_TRACING="false", LANGCHAIN_TRACING_V2="false")
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from app.services import embedding_service, vector_search_service as search  # noqa: E402
from scripts.load_knowledge import read_chunks  # noqa: E402

QUESTIONS = Path(__file__).with_name("knowledge_questions.json")
TOP = 5
AT_ONCE = 24


def name(chunk: dict) -> str:
    return f"{chunk['language']}:{chunk['source']}"


def is_local(chunk: dict, asker: str) -> bool:
    """이 사람에게는 찾아 주지 않는 다른 나라의 문서."""
    return chunk["language"] != asker and any(
        fnmatch(chunk["source"], pattern.replace("%", "*")) for pattern in search._LOCAL_DOCUMENTS.get(chunk["language"], ()))


class Cache:
    def __init__(self, folder: Path):
        self.folder = folder
        self.late = 0  # 이번에 만든 HyDE 글 가운데 서버라면 버렸을 것
        folder.mkdir(parents=True, exist_ok=True)

    def path(self, kind: str, text: str) -> Path:
        return self.folder / f"{kind}-{hashlib.sha256(text.encode()).hexdigest()}"

    async def embed(self, texts: list[str]) -> dict[str, np.ndarray]:
        texts = list(dict.fromkeys(texts))
        missing = [t for t in texts if not self.path("embedding", t).exists()]
        gate = asyncio.Semaphore(AT_ONCE)

        async def one(batch):
            async with gate:
                for text, vector in zip(batch, await embedding_service.create_embeddings_batch(batch), strict=True):
                    self.path("embedding", text).write_bytes(np.array(vector, dtype=np.float32).tobytes())
        await asyncio.gather(*(one(missing[i:i + 100]) for i in range(0, len(missing), 100)))
        return {t: np.frombuffer(self.path("embedding", t).read_bytes(), dtype=np.float32) for t in texts}

    async def hyde(self, queries: list[str]) -> dict[str, str]:
        gate = asyncio.Semaphore(AT_ONCE)

        async def one(query):
            path = self.path("hyde", embedding_service.HYDE_PROMPT + query)
            if not path.exists():
                async with gate:
                    # 서버와 같은 제한 시간 안에 오지 않으면 실제로는 쓰이지 않는다. 아래에서 센다.
                    before = time.monotonic()
                    written = await embedding_service.generate_hypothetical_document(query, timeout_seconds=30)
                    self.late += time.monotonic() - before > embedding_service.settings.hyde_timeout_seconds
                if written == query:
                    raise RuntimeError("HyDE failed; the score would not mean anything")
                path.write_text(written)
            return query, path.read_text()
        return dict(await asyncio.gather(*map(one, dict.fromkeys(queries))))


async def main(args: argparse.Namespace) -> None:
    questions = json.loads(QUESTIONS.read_text())
    chunks = list(read_chunks().values())
    cache = Cache(args.cache)
    full = {q["id"]: search._with_context(q["question"], [q["species"]] if q["species"] else [], q["earlier"][-2:]) for q in questions}
    talk = {q["id"]: search._with_context(q["question"], [], q["earlier"][-2:]) for q in questions}
    alone = {q["id"]: q["question"] for q in questions}
    started = time.monotonic()
    written = await cache.hyde([*alone.values(), *talk.values()])
    print(f"HyDE: {time.monotonic() - started:.0f}s, too late for the server: {cache.late}")
    vectors = await cache.embed([c["content"] for c in chunks] + [*alone.values(), *full.values(), *written.values()])
    matrix = np.stack([vectors[c["content"]] for c in chunks])
    matrix /= np.linalg.norm(matrix, axis=1, keepdims=True)

    def unit(vector):
        return vector / np.linalg.norm(vector)

    # 이름: (질문의 벡터, 다른 나라의 문서를 빼는지). 마지막이 서버가 쓰는 방식이다(_embed_question).
    ways = {
        "HyDE only, no context": (lambda q: unit(vectors[written[alone[q]]]), False),
        "question only": (lambda q: unit(vectors[full[q]]), True),
        "server": (lambda q: unit(np.array(search._together(vectors[full[q]].tolist(), vectors[written[talk[q]]].tolist()))), True),
    }
    print(f"{len(questions)} questions, {len(chunks)} chunks")
    for way, (vector_of, local_only) in ways.items():
        hits, firsts, avoided, misses = defaultdict(list), [], 0, []
        for q in questions:
            scores = matrix @ vector_of(q["id"])
            allowed = [i for i in np.argsort(-scores) if not (local_only and is_local(chunks[i], q["language"]))][:TOP]
            found = [name(chunks[i]) for i in allowed]
            hit = bool(set(found) & set(q["want"]))
            for group in ("all", q["language"], q["kind"]):
                hits[group].append(hit)
            firsts.append(found[0] in q["want"])
            avoided += bool(set(found) & set(q.get("avoid", ())))
            if not hit:
                misses.append((q["id"], full[q["id"]], q["want"], found))
        print(f"\n{way}: hit {np.mean(hits.pop('all')):.0%}  first {np.mean(firsts):.0%}  avoid {avoided}")
        print("  " + "  ".join(f"{group} {np.mean(values):.0%}({len(values)})" for group, values in hits.items()))
        if args.misses:
            for miss in misses:
                print("   ", *miss, sep=" | ")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--misses", action="store_true", help="못 찾은 질문을 모두 보여 준다")
    parser.add_argument("--cache", type=Path, default=Path(tempfile.gettempdir()) / "perch-knowledge-search")
    asyncio.run(main(parser.parse_args()))
