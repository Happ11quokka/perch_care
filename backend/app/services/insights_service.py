"""주간 인사이트 읽기. 출시된 앱의 홈 화면이 부른다. 새로 만들지 않는다."""
from datetime import date, timedelta
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.pet_insight import PetInsight


def last_week() -> tuple[date, date]:
    """지난주 월요일과 일요일."""
    today = date.today()
    end = today - timedelta(days=today.weekday() + 1)
    return end - timedelta(days=6), end


async def get_latest_insight(
    db: AsyncSession, pet_id: UUID, insight_type: str = "weekly",
) -> PetInsight | None:
    """지난주의 인사이트. 앱이 "이번 주 인사이트"라고 보여 주므로 더 오래된 것은 돌려주지 않는다."""
    result = await db.execute(
        select(PetInsight)
        .where(
            PetInsight.pet_id == pet_id,
            PetInsight.insight_type == insight_type,
            PetInsight.period_end >= last_week()[1],
        )
        .order_by(PetInsight.period_end.desc())
        .limit(1)
    )
    return result.scalar_one_or_none()
