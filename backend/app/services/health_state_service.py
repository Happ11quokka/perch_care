"""새의 기록을 건강 변화 모델에 넣고 결과를 돌려준다.

저장하지 않고 읽을 때마다 계산한다.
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
    BodyShapeResponse, CareState, ChangeProbabilities, CheckWeight, EndedCare, HealthStateResponse, ImmediateAlert,
    WeightReference,
)
from app.services import bird_care_service, body_shape, health_model
from app.services.food_record_service import eaten_by_day
from app.services.growth_stage import ADULT, POST_GROWTH, RAPID_GROWTH, current_stage, may_be_growing

NO_ENERGY = "sick"  # 새 앱의 "없어요", 출시된 앱의 "아픔"
_VISITS = 5  # 시트에서 지울 수 있는 지난 진료 표시
_ENDED_DAYS = 30  # 끝난 감량 표시를 이만큼 시트에서 지울 수 있다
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

    # 체형 단계도, 크게 줄어든 뒤 아직 돌아오지 않았는지도 첫 기록부터 따라가야 안다.
    all_weights = await read(WeightRecord, None, WeightRecord.weight,
                             where=(WeightRecord.weight >= 1, WeightRecord.weight <= _MAX_GRAMS))
    food = await read(FoodRecord, params.food_recent_days + params.food_base_days, FoodRecord.count,
                      where=(FoodRecord.total_grams >= 0, FoodRecord.total_grams <= _MAX_GRAMS))
    eaten = await eaten_by_day(db, pet_id, food[0].recorded_date, latest) if food else {}
    moods = await read(DailyRecord, params.mood_days, DailyRecord.mood,
                       where=(DailyRecord.mood.in_(health_model.MOODS),))

    marks = await bird_care_service.get_all(db, pet_id)
    care = [health_model.Care(m.kind, m.start.toordinal(), m.end and m.end.toordinal(), m.weight) for m in marks]

    # 한국의 아침은 아직 UTC로 어제다. 시간대를 모를 때는 내일 날짜의 기록이나 표시가 있으면 그날을 오늘로 본다.
    today = latest if zone or until else max(
        [now.date(), *(rows[-1].recorded_date for rows in (all_weights, food, moods) if rows),
         *(d for m in marks for d in (m.start, m.end) if d and d <= latest)])
    stage = _stage(pet, care, today)
    food_input = _food_input(food, eaten, today)
    recent_moods = [r.mood for r in moods if (today - r.recorded_date).days < params.mood_days]
    mood = recent_moods[-1] if recent_moods else None

    weight_input = [(r.recorded_date.toordinal(), r.weight) for r in all_weights]

    def stage_on(day: int) -> str:
        """계산에 쓰는 그날의 단계. 단계를 모르는 새는 대부분 생일을 안 적은 성체라 성체로 계산하고, 종을
        몰라 단계를 말하지 못하는 어린 새는 느는 체중을 알리지 않게 자라는 새로 계산한다."""
        on = date.fromordinal(day)
        return _stage(pet, care, on) or (POST_GROWTH if may_be_growing(pet, on) else ADULT)

    result, limits = health_model.assess(
        weight_input,
        today.toordinal(),
        food=food_input,
        mood=mood,
        stage=stage_on,
        care=care,
        params=params,
    )
    only_trend = stage == RAPID_GROWTH or (stage is None and may_be_growing(pet, today))
    notice = result.notice
    if notice == health_model.FAST_GAIN and pet.gender != "male":
        notice = "fast_gain_maybe_egg"
    calculated = result.score is not None
    food_x = health_model.food_signal(food_input, today.toordinal(), params)
    marked = next((c for c in reversed(care) if c.end is None and c.start <= today.toordinal()), None)
    last = all_weights[-1] if all_weights else None

    return HealthStateResponse(
        as_of=today,
        status=result.status,
        message=_message(result, only_trend),
        notice=notice,
        reweigh=result.reweigh,
        big_weight_drop=result.big_drop,
        no_energy=mood == NO_ENERGY,
        records_needed=result.records_needed,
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
        last_weight=last.weight if last else None,
        last_weight_date=last.recorded_date if last else None,
        food_change=None if food_x is None else math.expm1(food_x),
        recent_mood=mood,
        immediate_alert=ImmediateAlert(
            weight=limits.weight,
            moods=[NO_ENERGY],
            recovered_weight=limits.recovered_weight,
            usual_weight=limits.usual_weight,
            low_days=limits.low_days,
            held_weight=limits.held_weight,
        ),
        eating_but_losing=result.eating_but_losing,
        change_from_usual=result.from_usual,
        change_from_months_ago=result.from_before,
        compared_months=result.months_before,
        dropped_on=result.dropped_on and date.fromordinal(result.dropped_on),
        check_weight=CheckWeight(date=date.fromordinal(result.odd[0]), weight=result.odd[1]) if result.odd else None,
        care=CareState(
            state=marked.kind,
            since=date.fromordinal(marked.start),
            ask_ended=marked.kind != health_model.PLANNED_LOSS and today.toordinal() - marked.start > params.care_days,
        ) if marked else None,
        ended_care=[EndedCare(state=m.kind, since=m.start, until=m.end) for m in reversed(marks)
                    if m.kind == health_model.PLANNED_LOSS and m.end and m.end <= today
                    and (today - m.end).days <= _ENDED_DAYS],
        vet_visits=[m.start for m in reversed(marks) if m.kind in bird_care_service.VISITS][:_VISITS],
        visit_resets_usual=result.visit_resets,
    )


def _stage(pet, care: list[health_model.Care], on: date) -> str | None:
    """그날의 성장 단계. 이유의 시작과 끝은 새마다 달라 보호자의 표시가 나이 표보다 우선한다."""
    stage = current_stage(pet, on)
    day = on.toordinal()
    weaning = [c for c in care if c.kind == health_model.WEANING and c.start <= day]
    if any(c.end is None or day < c.end for c in weaning) or (weaning and stage == RAPID_GROWTH):
        return POST_GROWTH
    return stage if stage in (RAPID_GROWTH, POST_GROWTH, ADULT) else None


def _message(result: health_model.Result, only_trend: bool) -> str:
    if result.status == "changed":
        return "reweigh" if result.reweigh else "changed"
    if result.notice == health_model.ON_PLANNED_LOSS:
        return "planned_loss"
    if only_trend:
        return "tracking"
    if result.unsure:
        return "slightly_lighter"
    return "need_records" if result.records_needed else "stable"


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
