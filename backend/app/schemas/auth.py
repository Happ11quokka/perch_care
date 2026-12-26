import re
from typing import Annotated

from pydantic import AfterValidator, BaseModel, Field, StringConstraints, field_validator

from app.schemas.first_use import Agreements, TermsVersion


def _validate_password_strength(password: str) -> str:
    if len(password) < 8:
        raise ValueError("Password must be at least 8 characters")
    if not re.search(r"[A-Za-z]", password):
        raise ValueError("Password must contain at least one letter")
    if not re.search(r"[0-9]", password):
        raise ValueError("Password must contain at least one digit")
    return password


def _lower(email: str) -> str:
    return email.lower()


# 새 가입에서 쓰는 이메일. 소문자로 맞춘다. 앱의 isValidEmail처럼 오타를 거르는 정도로만 본다.
NewEmail = Annotated[
    str,
    StringConstraints(strip_whitespace=True, max_length=255, pattern=r"^[^\s@,;<>]+@[^\s@,;<>]+\.[^\s@,;<>]+$"),
    AfterValidator(_lower),
]


class SignUpRequest(BaseModel):
    email: str
    password: str
    nickname: str | None = None

    @field_validator("password")
    @classmethod
    def check_password(cls, v: str) -> str:
        return _validate_password_strength(v)


class SignupCodeRequest(BaseModel):
    email: NewEmail
    language: str | None = None  # 메일 언어: ko, en, zh. 없으면 Accept-Language, 그것도 없으면 ko


class VerifiedSignUpRequest(SignUpRequest):
    email: NewEmail
    code: str
    # 약관 화면의 답. 보내지 않으면 가입한 뒤에 묻는다.
    agreements: Agreements | None = None


class LoginRequest(BaseModel):
    email: str
    password: str
    # 새 앱이 보여 줄 약관의 버전. 보내면 다시 동의받을 때 next_step이 reagree다.
    terms_version: TermsVersion | None = None


class TokenResponse(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"
    # 클라이언트가 로그인 직후 별도 /pets/ 호출 없이 라우팅 분기에 사용.
    # 신규 가입(signup) 시 항상 false. 로그인 시 펫 보유 여부 반영.
    has_pets: bool = False
    # 새 앱: 첫 사용 흐름에서 다음에 할 단계 (FirstUseResponse.next_step). 토큰을 갱신할 때는 늘 null이다.
    next_step: str | None = None


class EmailStatusRequest(BaseModel):
    email: str = Field(min_length=1, max_length=255)


class EmailStatusResponse(BaseModel):
    # 가입 여부만 알려 준다. 어떤 방법으로 가입했는지는 로그인 전에 알리지 않는다.
    registered: bool


class RefreshRequest(BaseModel):
    refresh_token: str


class OAuthRequest(BaseModel):
    id_token: str | None = None
    access_token: str | None = None
    authorization_code: str | None = None
    provider: str | None = None
    email: str | None = None
    user_identifier: str | None = None  # Apple userIdentifier
    full_name: str | None = None  # Apple fullName (첫 로그인 시에만 제공됨)
    # 같은 이메일의 기존 계정에 자동으로 연결할지. 이 항목을 보내지 않는 출시된 앱(2.1.1 이하)은
    # 자동 연결에 의존하므로 기본값을 바꾸지 않는다. 새 앱은 false를 보낸다.
    auto_link: bool = True
    terms_version: TermsVersion | None = None  # LoginRequest와 같다


class OAuthLoginResponse(BaseModel):
    # "authenticated", "signup_required", 또는 auto_link=false일 때만 "account_exists"
    status: str
    access_token: str | None = None
    refresh_token: str | None = None
    token_type: str | None = None
    provider: str | None = None
    provider_id: str | None = None
    provider_email: str | None = None
    has_pets: bool = False
    next_step: str | None = None  # TokenResponse와 같다
    # "account_exists"일 때 그 계정에 로그인할 수 있는 방법: email, google, apple, kakao
    # provider_email이 null이면 계정에서 지워진 소셜 로그인이다. 방법은 비어 있고, 앱은 이메일 로그인을 안내한다.
    login_methods: list[str] | None = None


class ResetPasswordRequest(BaseModel):
    email: str


class VerifyResetCodeRequest(BaseModel):
    email: str | None = None
    code: str


class UpdatePasswordRequest(BaseModel):
    email: str | None = None
    code: str
    new_password: str

    @field_validator("new_password")
    @classmethod
    def check_password(cls, v: str) -> str:
        return _validate_password_strength(v)
