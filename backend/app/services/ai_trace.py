"""LangSmith에 남기는 AI 호출 기록: 이름, 모델, 걸린 시간, 토큰 수, 성공 여부.

질문, 답, 사진, 사용자와 새의 정보는 남기지 않는다. `@traceable`은 인자, 결과, 오류 문구를 통째로 보내고
환경 변수에 따라 가리지 않을 때도 있어서 쓰지 않는다. 여기서 만든 값만 보낸다.
"""
import logging
from datetime import datetime, timezone
from functools import lru_cache

from langsmith import Client
from langsmith.run_trees import RunTree
from langsmith.utils import tracing_is_enabled

logger = logging.getLogger(__name__)


class trace:
    """AI 호출 하나를 감싼다.

    with trace("이름", "openai", 모델) as call:
        response = await ...
        call.used(response.usage)
    """

    def __init__(self, name: str, provider: str, model: str):
        self._name = name
        self._metadata: dict = {"ls_provider": provider, "ls_model_name": model}

    def used(self, usage) -> None:
        """OpenAI의 usage 객체나 같은 이름의 dict. 없으면 토큰 수를 남기지 않는다."""
        read = usage.get if isinstance(usage, dict) else lambda key: getattr(usage, key, None)
        sent, received = read("prompt_tokens"), read("completion_tokens")
        if isinstance(sent, int) and isinstance(received, int):
            self._metadata["usage_metadata"] = {
                "input_tokens": sent, "output_tokens": received, "total_tokens": sent + received}

    def __enter__(self) -> "trace":
        self._started = datetime.now(timezone.utc)
        return self

    def __exit__(self, error_type, error, traceback) -> None:
        try:
            if not tracing_is_enabled():
                return
            RunTree(
                name=self._name, run_type="llm", inputs={}, outputs={},
                error=error_type.__name__ if error_type else None,  # 문구에는 질문이 들어 있을 수 있다
                start_time=self._started, end_time=datetime.now(timezone.utc),
                extra={"metadata": self._metadata}, client=_client(),
            ).post()
        except Exception as e:  # 기록을 못 남겨도 답은 나가야 한다
            logger.warning("AI trace not sent: %s", type(e).__name__)


@lru_cache(maxsize=1)
def _client() -> Client:
    return Client(omit_traced_runtime_info=True)
