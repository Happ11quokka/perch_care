"""이용 통계(앱의 Google Analytics)를 모아도 되는지. 규칙은 여기서만 정하고 앱은 답을 따른다."""
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.terms_agreement import TermsAgreement
from app.models.user import User
from app.schemas.usage_stats import UsageStatsResponse

# 이 약관에 모두 동의했으면 모은다. 따로 묻기로 하면 그 동의의 종류로 바꾼다.
# 출시된 앱은 동의를 서버에 남기지 않으므로 그 앱만 쓴 사용자는 새 앱에서 동의할 때까지 모으지 않는다.
CONSENT = {"terms", "privacy"}


async def get(db: AsyncSession, user: User) -> UsageStatsResponse:
    agreed = await db.scalar(
        select(func.count(TermsAgreement.kind.distinct()))
        .where(TermsAgreement.user_id == user.id, TermsAgreement.kind.in_(CONSENT), TermsAgreement.agreed)
    )
    return UsageStatsResponse(consented=agreed == len(CONSENT), enabled=user.usage_stats_enabled)
