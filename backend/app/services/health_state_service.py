"""새의 기록을 건강 변화 모델에 넣고 결과를 돌려준다.

저장하지 않고 읽을 때마다 계산한다. 90일을 매일 잰 새도 0.02초가 안 걸린다.
식과 기준값은 health_model.py에 있다.
"""
import math
from datetime import date, datetime, timedelta, timezone
from statistics import median
from uuid import UUID
from zoneinfo import ZoneInfo

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import joinedload

from app.models.daily_record import DailyRecord
from app.models.food_record import FoodRecord
from app.models.pet import Pet
from app.models.user import User
from app.models.weight_record import WeightRecord
from app.schemas.health_state import (
    BodyShapeResponse, ChangeProbabilities, HealthStateResponse, ImmediateAlert, WeightReference,
)
from app.services import body_shape, health_model
from app.services.food_record_service import eaten_by_day
from app.services.growth_stage import ADULT, POST_GROWTH, RAPID_GROWTH, current_stage

NO_ENERGY = "sick"  # 새 앱의 "없어요", 출시된 앱의 "아픔"
_MAX_GRAMS = 100_000  # 출시된 앱의 체중·먹이는 값 검사 없이 저장되어 말이 안 되는 값은 여기서 뺀다


async def get_health_state(db: AsyncSession, pet_id: UUID, until: date | None = None) -> HealthStateResponse:
    """권한은 부르는 쪽이 확인한다. 날짜는 새 주인의 시간대로 정한다. [until]을 주면 그날의 기록까지만 본다."""
    params = health_model.Params()
    pet = (await db.execute(
        select(Pet).options(joinedload(Pet.breed_standard)).where(Pet.id == pet_id)
    )).unique().scalar_one()
    zone = await db.scalar(select(User.timezone).where(User.id == pet.user_id))

    now = _now()
    # 시간대를 모르면 지금 지구에서 가장 앞선 날짜까지 읽고, 기록을 보고 오늘을 정한다.
    latest = until or (now.astimezone(ZoneInfo(zone)) if zone else now + timedelta(hours=14)).date()

    async def read(model, days: int | None, *columns, where=()):
        """최근 days일. None이면 처음부터."""
        if days is not None:
            where = (*where, model.recorded_date >= latest - timedelta(days=days + 1))
        rows = await db.execute(
            select(model.recorded_date, *columns)
            .where(model.pet_id == pet_id, model.recorded_date <= latest, *where)
            .order_by(model.recorded_date)
        )
        return rows.all()

    # 체형 단계는 첫 기록부터 따라온다. 변화 모델에는 아래에서 최근 것만 준다.
    all_weights = await read(WeightRecord, None, WeightRecord.weight,
                             where=(WeightRecord.weight >= 1, WeightRecord.weight <= _MAX_GRAMS))
    food = await read(FoodRecord, params.food_recent_days + params.food_base_days, FoodRecord.count,
                      where=(FoodRecord.total_grams >= 0, FoodRecord.total_grams <= _MAX_GRAMS))
    eaten = await eaten_by_day(db, pet_id, food[0].recorded_date, latest) if food else {}
    moods = await read(DailyRecord, params.mood_days, DailyRecord.mood,
                       where=(DailyRecord.mood.in_(health_model.MOODS),))

    # 한국의 아침은 아직 UTC로 어제다. 시간대를 모를 때는 내일 날짜의 기록이 있으면 그날을 오늘로 본다.
    today = latest if zone or until else max(
        [now.date(), *(rows[-1].recorded_date for rows in (all_weights, food, moods) if rows)])

    stage = current_stage(pet, on=today)
    if stage not in (RAPID_GROWTH, POST_GROWTH, ADULT):
        stage = None
    weights = [r for r in all_weights if (today - r.recorded_date).days <= params.history_days]
    food_input = _food_input(food, eaten, today)
    recent_moods = [r.mood for r in moods if (today - r.recorded_date).days < params.mood_days]
    mood = recent_moods[-1] if recent_moods else None

    weight_input = [(r.recorded_date.toordinal(), r.weight) for r in weights]
    result = health_model.evaluate(
        weight_input,
        today.toordinal(),
        food=food_input,
        mood=mood,
        # 단계를 모르는 새는 대부분 생일을 안 적은 성체라 성체로 계산한다. 단, 성체인지
        # 확인된 것은 아니므로 체형은 판단하지 않는다(_body_shape).
        stage=stage or ADULT,
        params=params,
    )

    # 모델은 체중이 없거나 급성장기면 기운을 보지 않는다. "없어요"는 언제나 알려야 해서 여기서 지킨다.
    no_energy = mood == NO_ENERGY
    status = "changed" if no_energy else result.status
    reweigh = result.reweigh and not no_energy
    records_needed = max(params.records_wanted - len(weights), 0)
    calculated = result.score is not None
    food_x = health_model.food_signal(food_input, today.toordinal(), params)

    return HealthStateResponse(
        as_of=today,
        status=status,
        message=_message(status, reweigh, records_needed, stage),
        reweigh=reweigh,
        big_weight_drop=result.big_drop,
        no_energy=no_energy,
        records_needed=records_needed,
        change_7d=result.change_7d,
        change_7d_error=result.change_7d_sd,
        accuracy=result.accuracy if calculated else None,
        probabilities=ChangeProbabilities(
            stable=1 - result.p_loss - result.p_gain - result.p_behavior,
            weight_loss=result.p_loss,
            weight_gain=result.p_gain,
            food_or_mood=result.p_behavior,
        ) if calculated else None,
        body_shape=_body_shape(pet.breed_standard, stage, all_weights, today),
        growth_stage=stage,
        last_weight=weights[-1].weight if weights else None,
        last_weight_date=weights[-1].recorded_date if weights else None,
        food_change=None if food_x is None else math.expm1(food_x),
        recent_mood=mood,
        immediate_alert=ImmediateAlert(
            weight=health_model.alert_weight(
                weight_input, today.toordinal(), stage=stage or ADULT, params=params),
            moods=[NO_ENERGY],
        ),
    )


def _message(status: str, reweigh: bool, records_needed: int, stage: str | None) -> str:
    if status == "changed":
        return "reweigh" if reweigh else "changed"
    if stage == RAPID_GROWTH:
        return "tracking"
    return "need_records" if records_needed else "stable"


def _body_shape(breed, stage: str | None, weights, today: date) -> BodyShapeResponse:
    """성체로 확인되고 믿을 만한 품종 체중이 있을 때만 단계를 준다."""
    reference = body_shape.reference_of(breed)
    shape = None
    if stage in (RAPID_GROWTH, POST_GROWTH):
        unavailable = "growing"
    elif reference is None:
        unavailable = "no_reference"
    elif body_shape.is_under_review(breed):
        unavailable = "reference_under_review"
    elif stage is None:
        unavailable = "age_unknown"
    else:
        shape = body_shape.evaluate([(r.recorded_date, r.weight) for r in weights], today, reference)
        unavailable = None if shape else "no_recent_weight"
    return BodyShapeResponse(
        step=shape.step if shape else None,
        unavailable=unavailable,
        weight=shape.weight if shape else None,
        weights_used=shape.weights_used if shape else 0,
        reference=WeightReference(**reference._asdict()) if unavailable in (None, "no_recent_weight") else None,
    )


def _food_input(rows, eaten: dict[date, float], today: date) -> list[tuple[int, float]]:
    """하루 먹은 양. 먹은 양을 모르는 날(eaten에 없는 날)은 0g이 아니라 기록 없음이다.

    하루에 여러 번 나눠 적는 사람의 오늘은 아직 다 적지 않은 날이다. 적은 횟수가 평소보다
    적으면 오늘은 뺀다. 넣으면 아침마다 먹이가 줄어든 것으로 보인다.
    """
    known = [r for r in rows if r.recorded_date in eaten]
    before = [r.count for r in known if r.recorded_date < today]
    return [
        (r.recorded_date.toordinal(), eaten[r.recorded_date])
        for r in known
        if r.recorded_date < today or not before or r.count >= median(before)
    ]


def _now() -> datetime:
    return datetime.now(timezone.utc)
