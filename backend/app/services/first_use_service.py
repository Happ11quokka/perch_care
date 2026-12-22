"""첫 사용 흐름: 약관 → 이름 → 첫 새 → 첫 체중 → 알림 시간. 다음에 할 단계는 여기서만 정한다."""
from uuid import UUID

from sqlalchemy import exists, select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.first_use_step import FirstUseStep
from app.models.pet import Pet
from app.models.terms_agreement import TermsAgreement
from app.models.user import User
from app.models.weight_measurement import WeightMeasurement
from app.schemas.first_use import Agreement
from app.schemas.notification_settings import NotificationSettingsUpdate
from app.services import notification_settings_service

START, NICKNAME, REMINDER = "start", "nickname", "reminder"


async def next_step(db: AsyncSession, user_id: UUID, *, starting: bool = False) -> str | None:
    """다음에 할 단계. 흐름에 들어온 적이 없거나 마쳤으면 None.

    [starting]은 방금 로그인했다는 뜻이다. 새가 없으면 전에 들어온 적이 없어도 처음부터 안내한다.
    새가 있는 사용자는 등록 전 단계(약관, 이름, 새)로 돌려보내지 않는다.
    """
    done = set(await db.scalars(select(FirstUseStep.step).where(FirstUseStep.user_id == user_id)))
    if REMINDER in done or not (starting or START in done):
        return None

    has_bird, has_weight, agreed = (await db.execute(select(
        exists().where(Pet.user_id == user_id),
        exists().where(WeightMeasurement.pet_id == Pet.id, Pet.user_id == user_id),
        exists().where(TermsAgreement.user_id == user_id, TermsAgreement.kind == "terms", TermsAgreement.agreed),
    ))).one()
    if has_bird:
        if START not in done:
            return None
        return "reminder" if has_weight else "weight"
    if not agreed:
        return "terms"
    return "bird" if NICKNAME in done else "nickname"


async def mark(db: AsyncSession, user_id: UUID, *steps: str) -> None:
    """단계를 마쳤다고 남긴다. 흐름에 들어온 것도 함께 남는다. 여러 번 불러도 된다."""
    await db.execute(
        insert(FirstUseStep)
        .values([{"user_id": user_id, "step": step} for step in (START, *steps)])
        .on_conflict_do_nothing()
    )


async def agree(db: AsyncSession, user: User, agreements: list[Agreement]) -> None:
    """약관 화면의 답을 남긴다. 소식 수신은 알림 설정이 켜고 끄면서 함께 남긴다."""
    for a in agreements:
        if a.kind == "marketing":
            await notification_settings_service.update_settings(
                db, user, NotificationSettingsUpdate(marketing=a.agreed, marketing_version=a.version)
            )
        else:
            db.add(TermsAgreement(user_id=user.id, kind=a.kind, version=a.version, agreed=a.agreed))
    await mark(db, user.id)


async def set_nickname(db: AsyncSession, user: User, nickname: str) -> None:
    user.nickname = nickname
    await mark(db, user.id, NICKNAME)
