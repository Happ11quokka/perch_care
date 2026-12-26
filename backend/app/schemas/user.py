from pydantic import BaseModel, StringConstraints
from datetime import datetime
from typing import Annotated
from uuid import UUID


class SocialAccountResponse(BaseModel):
    id: UUID
    provider: str
    provider_id: str
    provider_email: str | None = None
    created_at: datetime

    model_config = {"from_attributes": True}


class SocialAccountLinkRequest(BaseModel):
    provider: str
    id_token: str | None = None
    access_token: str | None = None
    provider_id: str | None = None
    provider_email: str | None = None


class ProfileResponse(BaseModel):
    id: UUID
    email: str
    nickname: str | None = None
    avatar_url: str | None = None
    created_at: datetime
    updated_at: datetime
    social_accounts: list[SocialAccountResponse] = []
    # 이메일과 비밀번호로 로그인할 수 있는지.
    has_password: bool

    model_config = {"from_attributes": True}


class ProfileUpdateRequest(BaseModel):
    nickname: Annotated[str, StringConstraints(max_length=100)] | None = None  # DB 칸의 크기. 앱은 50자까지 쓴다
    avatar_url: str | None = None
