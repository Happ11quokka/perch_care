"""기능 스위치. DB에 있어서 재배포 없이 바꾼다. 기본은 모두 꺼짐이다."""
from enum import StrEnum
from uuid import UUID

from fastapi import Depends, HTTPException, status
from sqlalchemy import delete, exists, func, select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.dependencies import get_current_user_id
from app.models.feature_switch import FeatureSwitch, FeatureTester
from app.models.user import User


class Feature(StrEnum):
    """앱의 lib/src/models/app_feature.dart와 값이 같아야 한다. 서버만 쓰는 것은 앱에 없다."""
    SHELTER = "shelter"
    JUDGMENT_CARD = "judgment_card"
    ASSERTIVE_MEDICAL_TEXT = "assertive_medical_text"
    BODY_SHAPE_NAMES = "body_shape_names"  # TODO(#47): 검토가 끝나면 이 스위치 하나로 켠다
    ANSWER_SECOND_CHECK = "answer_second_check"  # 서버만 쓴다. 켜기 전에 scripts/measure_second_check.py로 효과를 잰다


LABELS = {
    Feature.SHELTER: "Lopi 쉼터",
    Feature.JUDGMENT_CARD: "앵박사 판단 카드",
    Feature.ASSERTIVE_MEDICAL_TEXT: "단정적인 의료 문구",
    Feature.BODY_SHAPE_NAMES: "체형 단계 이름 (마름~과체중)",
    Feature.ANSWER_SECOND_CHECK: "앵박사 답의 두 번째 확인",
}


async def enabled_features(db: AsyncSession, user_id: UUID) -> set[Feature]:
    """이 사용자에게 켜진 기능."""
    is_tester = exists().where(FeatureTester.user_id == user_id)
    keys = await db.scalars(
        select(FeatureSwitch.key).where(
            (FeatureSwitch.state == "on") | ((FeatureSwitch.state == "testers") & is_tester)
        )
    )
    return set(keys) & set(Feature)


def require_feature(feature: Feature):
    """꺼진 기능의 API를 없는 주소처럼 404로 막는 의존성."""
    async def check(user_id: UUID = Depends(get_current_user_id), db: AsyncSession = Depends(get_db)) -> None:
        if feature not in await enabled_features(db, user_id):
            raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Not Found")

    return check


# ── 운영자 ───────────────────────────────────────────────────────────

async def list_switches(db: AsyncSession) -> list[dict]:
    saved = {row.key: row for row in await db.scalars(select(FeatureSwitch))}
    return [
        {
            "key": feature,
            "label": LABELS[feature],
            "state": saved[feature].state if feature in saved else "off",
            "updated_at": saved[feature].updated_at if feature in saved else None,
        }
        for feature in Feature
    ]


async def set_state(db: AsyncSession, feature: Feature, state: str) -> None:
    await db.execute(
        insert(FeatureSwitch)
        .values(key=feature.value, state=state)
        .on_conflict_do_update(index_elements=["key"], set_={"state": state, "updated_at": func.now()})
    )


async def list_testers(db: AsyncSession) -> list[dict]:
    rows = await db.execute(
        select(FeatureTester.user_id, User.email, User.nickname)
        .join(User, User.id == FeatureTester.user_id)
        .order_by(FeatureTester.created_at)
    )
    return [dict(row) for row in rows.mappings()]


async def add_tester(db: AsyncSession, email: str) -> None:
    user_id = await db.scalar(select(User.id).where(User.email == email.strip()))
    if user_id is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="이 이메일로 가입한 사용자가 없습니다")
    await db.execute(insert(FeatureTester).values(user_id=user_id).on_conflict_do_nothing())


async def remove_tester(db: AsyncSession, user_id: UUID) -> None:
    await db.execute(delete(FeatureTester).where(FeatureTester.user_id == user_id))
