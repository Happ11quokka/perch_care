"""Lopi 쉼터: 기기 등록, 새 배정, 측정 받기. 아직 펌웨어가 없어 가상 기기로만 쓴다.

새 추정 규칙은 shelter_bird_guess, 받은 측정의 새를 정하고 바꾸는 것은 shelter_reading_service,
알림은 shelter_alert_service에 있다.

등록: 서버가 준 문제를 기기가 공장 키로 풀어야 등록된다. 기기를 손에 쥔 사람만 할 수 있고, 주인이 있는
기기는 다른 사람이 등록할 수 없다. 등록하면 기기에 토큰을 주고, 그 뒤로는 토큰으로만 측정을 받는다.
끊기: 토큰을 지우면 그 순간부터 아무것도 보낼 수 없다.
"""
import hashlib
import hmac
import secrets
import uuid
from bisect import insort
from collections.abc import Iterable
from datetime import date, datetime, time, timedelta, timezone
from uuid import UUID
from zoneinfo import ZoneInfo

from fastapi import HTTPException, status
from jose import jwt
from pydantic import ValidationError
from sqlalchemy import delete, func, select, update
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.config import get_settings
from app.models.feature_switch import FeatureTester
from app.models.pet import Pet
from app.models.shelter import Shelter, ShelterBird, ShelterReading
from app.models.weight_measurement import SHELTER, WeightMeasurement
from app.schemas.shelter import DeviceReading, DeviceReport, ShelterClaim
from app.services import weight_service
from app.services.feature_switch_service import Feature, enabled_features
from app.services.shelter_bird_guess import RECENT_DAYS, Known, guess_bird, recent_weight
from app.utils.security import decode_token

_CHALLENGE_TYPE = "shelter_claim"
_CHALLENGE_MINUTES = 5
# 헷갈리는 글자(0 O, 1 I L)를 뺐다(친구 코드와 같은 글자). 뒤 네 글자는 화면에 보인다.
_SERIAL_LETTERS = "23456789ABCDEFGHJKMNPQRSTUVWXYZ"
# 기기가 센 시간은 조금씩 어긋난다. 그보다 크게 등록 전으로 가면 잘못 센 시간이다.
_AGE_DRIFT = timedelta(days=1)

# 이만큼 연락이 없으면 끊긴 것으로 보인다. 기기가 신호를 보내는 간격이 정해지면 맞춘다.
DISCONNECTED_AFTER = timedelta(hours=24)
# 배터리가 이 아래면 충전하라고 한다. 알린 뒤 RECHARGED 위로 올라가야 충전한 것이고, 그 뒤에 다시
# 떨어지면 또 알린다. 경계에서 값이 오르내려도 한 번만 알리려고 둘을 띄웠다.
LOW_BATTERY = 20
RECHARGED = 30


# ── 등록과 끊기 ────────────────────────────────────────────────────────

def create_challenge(user_id: UUID) -> str:
    """이 사용자만 잠깐 쓸 수 있는 문제. 저장하지 않고 서명으로 확인한다."""
    settings = get_settings()
    return jwt.encode(
        {
            "sub": str(user_id),
            "type": _CHALLENGE_TYPE,
            "exp": datetime.now(timezone.utc) + timedelta(minutes=_CHALLENGE_MINUTES),
        },
        settings.jwt_secret,
        algorithm=settings.jwt_algorithm,
    )


def _proof(device_key: bytes, serial: str, challenge: str) -> str:
    message = f"perch-shelter-claim-v1:{serial}:{challenge}"
    return hmac.new(device_key, message.encode(), hashlib.sha256).hexdigest()


def _hash(token: str) -> str:
    return hashlib.sha256(token.encode()).hexdigest()


async def claim(db: AsyncSession, user_id: UUID, data: ShelterClaim) -> tuple[Shelter, str]:
    """기기를 등록하고 기기에 넘길 토큰을 돌려준다.

    주인이 다시 등록하면 토큰만 새로 준다(응답을 못 받았거나 토큰이 샜을 때). 전 토큰은 못 쓴다.
    """
    challenge = decode_token(data.challenge) or {}
    shelter = await db.scalar(select(Shelter).where(Shelter.serial == data.serial).with_for_update())
    verified = (
        challenge.get("type") == _CHALLENGE_TYPE
        and challenge.get("sub") == str(user_id)
        and shelter is not None
        and shelter.blocked_at is None
        and secrets.compare_digest(_proof(shelter.device_key, shelter.serial, data.challenge), data.proof)
    )
    if not verified:
        # 까닭을 나누어 말하지 않는다. 번호만으로 있는 기기인지 알아낼 수 없게 한다.
        raise HTTPException(status.HTTP_403_FORBIDDEN, "Could not verify the shelter")
    if shelter.owner_id not in (None, user_id):
        raise HTTPException(status.HTTP_409_CONFLICT, "Shelter is registered to another account")

    if shelter.owner_id is None:
        shelter.owner_id = user_id
        shelter.claim_id = uuid.uuid4()
        shelter.claimed_at = datetime.now(timezone.utc)
        # 이전 주인의 설정과 알린 기록은 이어받지 않는다.
        shelter.alerts_enabled = True
        shelter.low_battery_notified_at = shelter.question_notified_at = None
    token = secrets.token_urlsafe(32)
    shelter.token_hash = _hash(token)
    shelter.timezone = data.timezone
    shelter.last_seen_at = datetime.now(timezone.utc)
    await db.flush()
    return shelter, token


async def release(db: AsyncSession, shelter: Shelter) -> None:
    """연결을 끊는다. 토큰은 바로 못 쓰고 다음 주인이 등록할 수 있다. 지난 측정은 남는다."""
    shelter.owner_id = None
    shelter.claim_id = None
    shelter.claimed_at = None
    shelter.token_hash = None
    # 다음 주인에게 이전 주인 때의 배터리를 알리지 않게 한다.
    shelter.battery_percent = shelter.firmware = None
    await db.execute(delete(ShelterBird).where(ShelterBird.shelter_id == shelter.id))
    await db.flush()


async def set_blocked(db: AsyncSession, shelter: Shelter, blocked: bool) -> None:
    """운영자가 기기를 막거나 푼다. 풀어도 주인이 다시 연결해야 측정을 보낼 수 있다."""
    if blocked:
        shelter.blocked_at = shelter.blocked_at or datetime.now(timezone.utc)
        shelter.token_hash = None
    else:
        shelter.blocked_at = None
    await db.flush()


async def get_owned(db: AsyncSession, user_id: UUID, shelter_id: UUID) -> Shelter:
    return await _locked(db, Shelter.id == shelter_id, Shelter.owner_id == user_id)


async def get_by_serial(db: AsyncSession, serial: str) -> Shelter:
    return await _locked(db, Shelter.serial == serial)


async def _locked(db: AsyncSession, *where) -> Shelter:
    shelter = await db.scalar(select(Shelter).where(*where).with_for_update())
    if shelter is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Shelter not found")
    return shelter


async def create_virtual_device(db: AsyncSession, user_id: UUID) -> Shelter:
    """시험용 기기를 만든다. 스위치가 모두에게 켜져도 테스트 사용자만 만들 수 있다."""
    if await db.get(FeatureTester, user_id) is None:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Not Found")
    # 앱을 지웠다 깔아도 쓰던 가상 기기를 다시 찾는다.
    shelter = await db.scalar(
        select(Shelter).where(Shelter.owner_id == user_id, Shelter.is_virtual).order_by(Shelter.created_at).limit(1)
    )
    if shelter is None:
        serial = "LV" + "".join(secrets.choice(_SERIAL_LETTERS) for _ in range(10))
        shelter = Shelter(serial=serial, device_key=secrets.token_bytes(32), is_virtual=True)
        db.add(shelter)
        await db.flush()
    return shelter


# ── 새 배정 ───────────────────────────────────────────────────────────

async def birds_of(db: AsyncSession, shelter_ids: Iterable[UUID]) -> dict[UUID, list[UUID]]:
    """쉼터마다 쓰는 새. 등록한 순서다."""
    birds: dict[UUID, list[UUID]] = {shelter_id: [] for shelter_id in shelter_ids}
    rows = await db.execute(
        select(ShelterBird.shelter_id, ShelterBird.pet_id)
        .join(Pet, Pet.id == ShelterBird.pet_id)
        .where(ShelterBird.shelter_id.in_(birds))
        .order_by(Pet.created_at, Pet.id)
    )
    for shelter_id, pet_id in rows:
        birds[shelter_id].append(pet_id)
    return birds


async def describe(db: AsyncSession, shelters: Iterable[Shelter]) -> list[dict]:
    """응답 모양. 토큰과 공장 키는 넣지 않는다. 주인이 있는 쉼터만 받는다."""
    shelters = list(shelters)
    birds = await birds_of(db, [s.id for s in shelters])
    now = datetime.now(timezone.utc)
    return [
        {
            "id": s.id, "serial": s.serial, "is_virtual": s.is_virtual, "pet_ids": birds[s.id],
            "last_seen_at": s.last_seen_at, "battery_percent": s.battery_percent, "firmware": s.firmware,
            "connected": s.last_seen_at is not None and now - s.last_seen_at < DISCONNECTED_AFTER,
            "low_battery": s.battery_percent is not None and s.battery_percent <= LOW_BATTERY,
            "today_count": await db.scalar(select(func.count()).where(
                ShelterReading.shelter_id == s.id, ShelterReading.user_id == s.owner_id,
                ShelterReading.recorded_date == now.astimezone(ZoneInfo(s.timezone)).date(),
            )),
            "alerts_enabled": s.alerts_enabled,
        }
        for s in shelters
    ]


async def list_owned(db: AsyncSession, user_id: UUID) -> list[dict]:
    return await describe(
        db, await db.scalars(select(Shelter).where(Shelter.owner_id == user_id).order_by(Shelter.claimed_at))
    )


async def set_birds(db: AsyncSession, user_id: UUID, shelter: Shelter, pet_ids: list[UUID]) -> None:
    """쉼터를 쓰는 새를 통째로 바꾼다. 앞으로 오는 측정에만 적용된다."""
    wanted = set(pet_ids)
    owned = set(await db.scalars(select(Pet.id).where(Pet.id.in_(wanted), Pet.user_id == user_id)))
    if owned != wanted:
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Pet not found")
    await db.execute(delete(ShelterBird).where(ShelterBird.shelter_id == shelter.id))
    db.add_all(ShelterBird(shelter_id=shelter.id, pet_id=pet_id) for pet_id in wanted)
    await db.flush()


# ── 측정 받기 ──────────────────────────────────────────────────────────

async def authenticate(db: AsyncSession, token: str) -> Shelter:
    """토큰으로 기기를 찾는다. 401은 끊긴 기기, 404는 기능이 꺼져 있어 나중에 다시 보낼 기기다."""
    # 같은 기기의 요청과 연결 끊기를 한 줄로 세운다. 끊은 뒤에는 측정이 들어오지 않는다.
    shelter = await db.scalar(select(Shelter).where(Shelter.token_hash == _hash(token)).with_for_update())
    if shelter is None or shelter.owner_id is None:
        raise HTTPException(status.HTTP_401_UNAUTHORIZED, "Unknown device")
    if Feature.SHELTER not in await enabled_features(db, shelter.owner_id):
        raise HTTPException(status.HTTP_404_NOT_FOUND, "Not Found")
    return shelter


async def receive(db: AsyncSession, shelter: Shelter, report: DeviceReport) -> list[str]:
    """기기가 보낸 측정을 저장하고 하나씩 결과를 돌려준다. 같은 묶음을 다시 보내도 된다."""
    now = datetime.now(timezone.utc)
    shelter.last_seen_at = now
    if report.battery_percent is not None:
        shelter.battery_percent = report.battery_percent
        if report.battery_percent >= RECHARGED:
            shelter.low_battery_notified_at = None
    if report.firmware is not None:
        shelter.firmware = report.firmware

    results: list[str] = []
    added: list[tuple[int, ShelterReading]] = []
    for raw in report.readings:
        reading = _to_reading(shelter, raw, now)
        if reading is None:
            results.append("ignored")
            continue
        new = await db.scalar(
            insert(ShelterReading).values(**reading).on_conflict_do_nothing(index_elements=["id"])
            .returning(ShelterReading)
        )
        if new is not None:
            added.append((len(results), new))
        # 이미 받은 것은 보호자가 빼거나 옮겼어도 그대로 둔다.
        results.append("duplicate" if new is None else "waiting")
    if not added:
        return results

    birds = sorted((await birds_of(db, [shelter.id]))[shelter.id])
    for pet_id in birds:  # 늘 같은 순서로 잠가야 동시에 온 요청끼리 서로 기다리지 않는다
        await weight_service.lock_weights(db, pet_id)
    known = await known_weights(db, birds, min(r.recorded_date for _, r in added))
    assigned: dict[UUID, list[ShelterReading]] = {}
    # 잰 순서로 정해야 앞서 정한 값이 다음 값의 최근 체중이 된다.
    for i, r in sorted(added, key=lambda item: item[1].measured_at):
        at = (r.recorded_date, r.measured_time)
        pet_id = guess_bird(r.weight, {bird: recent_weight(known[bird], *at) for bird in birds})
        if pet_id is None:
            continue
        results[i] = "saved"
        insort(known[pet_id], Known(*at, r.weight))
        assigned.setdefault(pet_id, []).append(r)
    for pet_id in sorted(assigned):
        await assign(db, pet_id, assigned[pet_id])
    return results


async def known_weights(db: AsyncSession, pet_ids: Iterable[UUID], first_day: date) -> dict[UUID, list[Known]]:
    """`first_day`부터의 측정을 추정하는 데 쓸 체중. 직접 잰 값과 쉼터 값을 모두 보고, 뺀 값은 보지 않는다."""
    known: dict[UUID, list[Known]] = {pet_id: [] for pet_id in pet_ids}
    rows = await db.execute(
        select(WeightMeasurement.pet_id, WeightMeasurement.recorded_date, WeightMeasurement.measured_time,
               WeightMeasurement.weight)
        .where(WeightMeasurement.pet_id.in_(known), WeightMeasurement.excluded_at.is_(None),
               WeightMeasurement.weight > 0,
               WeightMeasurement.recorded_date >= first_day - timedelta(days=RECENT_DAYS))
    )
    for pet_id, day, at, weight in rows:
        known[pet_id].append(Known(day, at or time.min, weight))
    for weights in known.values():
        weights.sort()
    return known


def _to_reading(shelter: Shelter, raw: object, now: datetime) -> dict | None:
    """저장할 수 있는 측정이면 칸의 값을, 아니면 None을 돌려준다."""
    try:
        data = DeviceReading.model_validate(raw)
    except ValidationError:
        return None
    # 이전 주인일 때 잰 값은 지금 주인에게 넣지 않는다. 기기가 늦게 보내도 시각에 기대지 않고 가려낸다.
    if not data.stable or data.claim_id != shelter.claim_id:
        return None
    measured_at = now - timedelta(seconds=data.age_seconds)
    if measured_at < shelter.claimed_at - _AGE_DRIFT:
        return None
    local = measured_at.astimezone(ZoneInfo(shelter.timezone))
    return {
        # 기기가 정한 ID를 그대로 쓰지 않는다. 다른 기기의 ID나 앱이 만든 측정 ID와 겹칠 수 없다.
        "id": uuid.uuid5(shelter.id, f"{data.claim_id}:{data.id}"),
        "shelter_id": shelter.id,
        "user_id": shelter.owner_id,
        "weight": data.weight_g,
        "measured_at": measured_at,
        "recorded_date": local.date(),
        "measured_time": local.time().replace(microsecond=0),
        "utc_offset_minutes": int(local.utcoffset().total_seconds() // 60),
    }


async def assign(db: AsyncSession, pet_id: UUID, readings: list[ShelterReading]) -> None:
    """측정의 새를 정해 체중 기록에 넣는다. 아직 새가 없는 측정에만 쓴다."""
    await weight_service.lock_weights(db, pet_id)
    await db.execute(insert(WeightMeasurement).values([
        {
            "id": r.id, "pet_id": pet_id, "source": SHELTER, "weight": r.weight,
            "recorded_date": r.recorded_date, "measured_time": r.measured_time,
            "entered_at": r.measured_at, "utc_offset_minutes": r.utc_offset_minutes,
        }
        for r in readings
    ]))
    await db.execute(
        update(ShelterReading).where(ShelterReading.id.in_([r.id for r in readings])).values(pet_id=pet_id)
    )
    for day in {r.recorded_date for r in readings}:
        await weight_service.refresh_daily(db, pet_id, day)
