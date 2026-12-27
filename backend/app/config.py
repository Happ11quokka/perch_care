from pydantic_settings import BaseSettings
from functools import lru_cache


class Settings(BaseSettings):
    # Database
    database_url: str = "postgresql+asyncpg://perchcare:perchcare@localhost:5432/perchcare"

    # JWT
    jwt_secret: str = "change-this-secret-in-production"
    jwt_algorithm: str = "HS256"
    access_token_expire_minutes: int = 15
    refresh_token_expire_days: int = 7

    # OAuth
    google_client_id: str = ""  # iOS 앱이 받는 토큰의 받는 곳
    # 안드로이드 앱이 받는 토큰의 받는 곳. 공개되는 값이고 앱의 GoogleClientIds.server와 같아야 한다.
    google_android_audience: str = "351000470573-gn7n7jmqnaqvfvvqqtb0arj4h5n5r9bp.apps.googleusercontent.com"
    apple_client_id: str = ""
    kakao_client_id: str = ""
    kakao_client_secret: str = ""

    # SMTP
    smtp_host: str = "smtp.gmail.com"
    smtp_port: int = 587
    smtp_user: str = ""
    smtp_password: str = ""

    # File upload
    upload_dir: str = "uploads"
    max_upload_size: int = 10 * 1024 * 1024  # 10MB. 앱의 maxPhotoBytes와 같다

    # OpenAI
    openai_api_key: str = ""

    # DeepSeek
    deepseek_api_key: str = ""

    # Vector Database (separate pgvector instance)
    vector_database_url: str = ""  # pgvector DB URL, empty = vector search disabled

    # Embedding / Vector Search
    embedding_model: str = "text-embedding-3-large"
    hyde_model: str = "gpt-4o-mini"
    hyde_timeout_seconds: float = 5.0
    openai_timeout_seconds: float = 10.0
    vector_search_top_k: int = 5
    vector_search_min_similarity: float = 0.3

    # LangSmith
    langsmith_api_key: str = ""
    langsmith_project: str = "perch-care"

    # Firebase (FCM push notifications)
    firebase_credentials_json: str = ""

    # Apple IAP (App Store Server API v2)
    apple_key_id: str = ""
    apple_issuer_id: str = ""
    apple_private_key: str = ""  # Base64-encoded .p8 key
    apple_bundle_id: str = "com.perch.perchCare2"

    # Google IAP
    google_package_name: str = "com.perchcare.app"
    google_service_account_json: str = ""  # Base64-encoded service account JSON

    # AI Quota (환경변수로 재배포 없이 조정 가능)
    free_encyclopedia_monthly_limit: int = 30  # 월간 한도 (2026-04-25: 50 → 30 축소, 챗봇 공통)
    free_vision_monthly_limit: int = 10        # 월간 한도 (2026-04-25: 30 → 10 축소)
    food_label_daily_limit: int = 3            # 성분표 읽기 (사진 확인의 월 한도와 따로 센다)
    food_label_daily_failure_limit: int = 10   # 실패는 위 횟수에서 빼지만 비용은 들어 따로 막는다

    # Admin
    admin_api_key: str = ""  # 관리자 API 키 (코드 생성 등)

    # Web Demo (perch.ai.kr 라이브 데모 — 미설정 시 데모 라우터 503)
    demo_api_key: str = ""
    demo_ip_hash_salt: str = ""  # IP 해시 전용 솔트 (미설정 시 demo_api_key fallback)
    demo_chat_daily_limit: int = 5
    demo_vision_daily_limit: int = 3
    demo_bhi_daily_limit: int = 60
    demo_chat_global_daily_limit: int = 500
    demo_vision_global_daily_limit: int = 200

    # Server
    api_v1_prefix: str = "/api/v1"
    railway_environment_name: str = ""  # Railway가 자동으로 넣는다. 비어 있으면 Railway가 아니다
    cors_origins: list[str] = []

    model_config = {"env_file": ".env", "extra": "ignore"}


@lru_cache
def get_settings() -> Settings:
    return Settings()
