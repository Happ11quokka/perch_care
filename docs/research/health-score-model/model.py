"""서버가 쓰는 모델을 그대로 불러온다. 기준값도 식도 그 파일 하나에만 있다."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "backend"))

from app.services.health_model import *  # noqa: E402,F403
