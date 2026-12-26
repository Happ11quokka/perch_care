"""첫 사용 흐름: 약관 → 이름 → 첫 새 → 첫 체중 → 알림 시간. 다음에 할 단계는 여기서만 정한다."""
from uuid import UUID

from sqlalchemy import exists, func, select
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

# 출시된 앱(2.1.1 이하)이 가입할 때 보여 준 글의 버전. 그 동의는 서버에 남지 않았다. 바꾸지 않는다.
_RELEASED_APP_TERMS = "2026-03-07"


async def next_step(
    db: AsyncSession, user_id: UUID, *, starting: bool = False, terms_version: str | None = None
) -> str | None:
    """다음에 할 단계. 할 것이 없으면 None.

    [terms_version]은 앱이 보여 줄 수 있는 약관의 버전이다(앱의 TermsContent.version). 그보다 앞선 글에
    동의한 사용자는 새가 있어도 한 번 더 묻는다("reagree"). 지금 버전을 서버에 따로 두지 않으므로 옛 글이
    든 앱에 새 글을 묻는 일이 없고, 버전을 보내지 않는 출시된 앱에는 묻지 않는다.
    """
    step = await _flow_step(db, user_id, starting)
    if step != "terms" and terms_version and await _agreed_before(db, user_id, terms_version):
        return "reagree"
    return step


async def _agreed_before(db: AsyncSession, user_id: UUID, version: str) -> bool:
    """약관이나 개인정보처리방침 가운데 하나라도 version보다 앞선 글에 동의했는지."""
    latest = dict((await db.execute(
        select(TermsAgreement.kind, func.max(TermsAgreement.version))
        .where(TermsAgreement.user_id == user_id, TermsAgreement.agreed)
        .group_by(TermsAgreement.kind)
    )).tuples().all())
    return any(latest.get(kind, _RELEASED_APP_TERMS) < version for kind in ("terms", "privacy"))


async def _flow_step(db: AsyncSession, user_id: UUID, starting: bool) -> str | None:
    """첫 사용 흐름의 단계. 흐름에 들어온 적이 없거나 마쳤으면 None.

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
    """첫 사용 흐름의 약관 화면의 답을 남긴다."""
    await reagree(db, user, agreements)
    await mark(db, user.id)


async def reagree(db: AsyncSession, user: User, agreements: list[Agreement]) -> None:
    """동의를 남긴다. 첫 사용 흐름은 건드리지 않는다. 소식 수신은 알림 설정이 켜고 끄면서 함께 남긴다."""
    for a in agreements:
        if a.kind == "marketing":
            await notification_settings_service.update_settings(
                db, user, NotificationSettingsUpdate(marketing=a.agreed, marketing_version=a.version)
            )
        else:
            db.add(TermsAgreement(user_id=user.id, kind=a.kind, version=a.version, agreed=a.agreed))


async def set_nickname(db: AsyncSession, user: User, nickname: str) -> None:
    user.nickname = nickname
    await mark(db, user.id, NICKNAME)
