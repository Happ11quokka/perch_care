"""AI 기능 사용량 쿼터 관리 서비스.

전체 사용자 공통으로 AI 백과사전·Vision 건강체크 월간 한도를 관리한다.
한도 값은 환경변수(FREE_ENCYCLOPEDIA_MONTHLY_LIMIT, FREE_VISION_MONTHLY_LIMIT)로 설정 가능.
별도 quota 테이블 없이 기존 로그 테이블(AiEncyclopediaLog, AiVisionLog) 집계 방식.

Quota 체크 시 pg_advisory_xact_lock으로 사용자별 직렬화하여 동시 요청에 의한
한도 초과를 방지한다. Advisory lock은 트랜잭션 종료(commit/rollback) 시 자동 해제.
"""

import logging
from datetime import datetime, timedelta, timezone
from uuid import UUID

from sqlalchemy import delete, func, select, text
from sqlalchemy.ext.asyncio import AsyncSession

from app.config import get_settings
from app.models.ai_encyclopedia_log import AiEncyclopediaLog
from app.models.ai_vision_log import AiVisionLog

logger = logging.getLogger(__name__)


def _get_encyclopedia_limit() -> int:
    return get_settings().free_encyclopedia_monthly_limit


def _get_vision_limit() -> int:
    return get_settings().free_vision_monthly_limit

# Advisory lock namespaces (pg_advisory_xact_lock 첫 번째 인자)
_LOCK_NS_ENCYCLOPEDIA = 100
_LOCK_NS_VISION = 101


def _user_lock_key(user_id: UUID) -> int:
    """UUID → 31-bit positive int (advisory lock 키용)."""
    return user_id.int & 0x7FFFFFFF


async def get_encyclopedia_usage_this_month(db: AsyncSession, user_id: UUID) -> int:
    """이번 달(UTC 기준) AI 백과사전 사용 횟수를 반환한다."""
    now = datetime.now(timezone.utc)
    month_start = now.replace(day=1, hour=0, minute=0, second=0, microsecond=0)

    result = await db.execute(
        select(func.count())
        .select_from(AiEncyclopediaLog)
        .where(
            AiEncyclopediaLog.user_id == user_id,
            AiEncyclopediaLog.created_at >= month_start,
        )
    )
    return result.scalar() or 0


async def check_encyclopedia_quota(db: AsyncSession, user_id: UUID) -> dict:
    """AI 백과사전 쿼터를 확인한다 (읽기 전용 — GET /ai/quota 등에서 사용).

    Returns:
        {
            "allowed": bool,
            "monthly_limit": int,
            "monthly_used": int,
            "remaining": int,
        }
    """
    used = await get_encyclopedia_usage_this_month(db, user_id)
    remaining = max(0, _get_encyclopedia_limit() - used)

    return {
        "allowed": used < _get_encyclopedia_limit(),
        "monthly_limit": _get_encyclopedia_limit(),
        "monthly_used": used,
        "remaining": remaining,
    }


async def check_and_reserve_encyclopedia(
    db: AsyncSession,
    user_id: UUID,
    pet_id: UUID | None,
    query_length: int,
    model: str,
) -> tuple[dict, AiEncyclopediaLog | None]:
    """쿼터 체크 + 슬롯 예약을 원자적으로 수행한다.

    pg_advisory_xact_lock으로 사용자별 직렬화하여 동시 요청에 의한 한도 초과를 방지.

    Returns:
        (quota_info, reservation_or_None)
        - allowed=True면 reservation이 반환되고, 호출자가 AI 완료 후
          response_length/response_time_ms를 업데이트.
        - AI 실패 시 트랜잭션 rollback으로 예약 자동 삭제 (Depends(get_db) 패턴).
          별도 세션에서 사용할 경우 호출자가 명시적으로 삭제해야 한다.
    """
    # 사용자별 advisory lock 획득 (트랜잭션 종료 시 자동 해제)
    await db.execute(
        text("SELECT pg_advisory_xact_lock(:ns, :key)"),
        {"ns": _LOCK_NS_ENCYCLOPEDIA, "key": _user_lock_key(user_id)},
    )

    used = await get_encyclopedia_usage_this_month(db, user_id)
    if used >= _get_encyclopedia_limit():
        return {
            "allowed": False,
            "monthly_limit": _get_encyclopedia_limit(),
            "monthly_used": used,
            "remaining": 0,
        }, None

    # 슬롯 예약 (placeholder 값으로 생성)
    reservation = AiEncyclopediaLog(
        user_id=user_id,
        pet_id=pet_id,
        query_length=query_length,
        response_length=0,
        response_time_ms=0,
        model=model,
    )
    db.add(reservation)
    await db.flush()

    return {
        "allowed": True,
        "monthly_limit": _get_encyclopedia_limit(),
        "monthly_used": used + 1,
        "remaining": max(0, _get_encyclopedia_limit() - used - 1),
    }, reservation


async def get_vision_usage_this_month(db: AsyncSession, user_id: UUID) -> int:
    """이번 달(UTC 기준) Vision 건강체크 사용 횟수를 반환한다."""
    now = datetime.now(timezone.utc)
    month_start = now.replace(day=1, hour=0, minute=0, second=0, microsecond=0)

    result = await db.execute(
        select(func.count())
        .select_from(AiVisionLog)
        .where(
            AiVisionLog.user_id == user_id,
            AiVisionLog.created_at >= month_start,
        )
    )
    return result.scalar() or 0


async def get_vision_remaining(db: AsyncSession, user_id: UUID) -> int:
    """Vision 건강체크 이번 달 남은 횟수를 반환한다."""
    used = await get_vision_usage_this_month(db, user_id)
    return max(0, _get_vision_limit() - used)


async def check_vision_access(db: AsyncSession, user_id: UUID) -> dict:
    """Vision 건강체크 접근 권한을 확인한다 (읽기 전용).

    Returns:
        {
            "allowed": bool,
            "monthly_limit": int,
            "monthly_used": int,
            "remaining": int,
        }
    """
    used = await get_vision_usage_this_month(db, user_id)
    remaining = max(0, _get_vision_limit() - used)

    return {
        "allowed": remaining > 0,
        "monthly_limit": _get_vision_limit(),
        "monthly_used": used,
        "remaining": remaining,
    }


async def check_and_reserve_vision(
    db: AsyncSession,
    user_id: UUID,
    pet_id: UUID | None,
    mode: str,
    part: str | None,
    image_size_bytes: int,
) -> tuple[dict, AiVisionLog | None]:
    """Vision 접근 권한 체크 + 슬롯 예약을 원자적으로 수행한다.

    Returns:
        (access_info, reservation_or_None)
        - allowed=True면 reservation이 반환되고, 호출자가 AI 완료 후 response_time_ms 등을 업데이트.
    """
    await db.execute(
        text("SELECT pg_advisory_xact_lock(:ns, :key)"),
        {"ns": _LOCK_NS_VISION, "key": _user_lock_key(user_id)},
    )

    remaining = await get_vision_remaining(db, user_id)
    if remaining <= 0:
        return {
            "allowed": False,
            "monthly_limit": _get_vision_limit(),
            "monthly_used": _get_vision_limit(),
            "remaining": 0,
        }, None

    # 슬롯 예약
    reservation = AiVisionLog(
        user_id=user_id,
        pet_id=pet_id,
        mode=mode,
        part=part,
        image_size_bytes=image_size_bytes,
        response_time_ms=0,
        model="gpt-4o",
        tier="free",  # 레거시 컬럼 — DB 스키마 보존을 위해 고정값 기록
    )
    db.add(reservation)
    await db.flush()

    used = await get_vision_usage_this_month(db, user_id)
    return {
        "allowed": True,
        "monthly_limit": _get_vision_limit(),
        "monthly_used": used + 1,
        "remaining": remaining - 1,
    }, reservation


# ── 사진 확인: 같은 사진은 한 번만 센다 ─────────────────────────────────
# 같은 사진인지는 서버가 받은 파일의 해시로 정한다. 앱이 "같은 사진"이라고 주장할 방법이 없다.
# AI를 기다리는 동안 트랜잭션을 잡지 않으므로, 아래 함수는 각각 부른 쪽이 바로 commit한다.

# 서버가 분석 중에 꺼지면 예약만 남는다. 이 시간이 지난 예약은 다음 요청이 지운다.
_ABANDONED_AFTER = timedelta(minutes=10)


def next_reset_at() -> datetime:
    """월 한도가 다시 시작되는 때(UTC 기준 다음 달 1일)."""
    now = datetime.now(timezone.utc)
    year, month = (now.year + 1, 1) if now.month == 12 else (now.year, now.month + 1)
    return datetime(year, month, 1, tzinfo=timezone.utc)


async def _lock_vision(db: AsyncSession, user_id: UUID) -> None:
    await db.execute(
        text("SELECT pg_advisory_xact_lock(:ns, :key)"),
        {"ns": _LOCK_NS_VISION, "key": _user_lock_key(user_id)},
    )


async def reserve_photo(
    db: AsyncSession, user_id: UUID, pet_id: UUID, image_sha256: str, image_size_bytes: int,
) -> AiVisionLog | None:
    """이 사진의 자리를 잡는다. 이미 센 사진이면 그 줄을 다시 쓴다. 한도를 다 썼으면 None."""
    await _lock_vision(db, user_id)
    now = datetime.now(timezone.utc)
    await db.execute(
        delete(AiVisionLog).where(
            AiVisionLog.user_id == user_id,
            AiVisionLog.image_sha256.is_not(None),
            AiVisionLog.overall_status.is_(None),
            AiVisionLog.created_at < now - _ABANDONED_AFTER,
        )
    )
    log = await db.scalar(
        select(AiVisionLog).where(AiVisionLog.user_id == user_id, AiVisionLog.image_sha256 == image_sha256)
    )
    if log is None:
        if await get_vision_remaining(db, user_id) <= 0:
            return None
        log = AiVisionLog(
            user_id=user_id, pet_id=pet_id, mode="photo", image_size_bytes=image_size_bytes,
            response_time_ms=0, model="gpt-4o", tier="free", image_sha256=image_sha256, in_flight=0,
        )
        db.add(log)
    elif log.overall_status is None:
        log.created_at = now
    log.in_flight += 1
    await db.flush()
    return log


async def release_photo(db: AsyncSession, user_id: UUID, log_id: UUID) -> None:
    """결과를 내지 못한 요청이 끝났다. 이 사진으로 낸 결과도, 진행 중인 요청도 없으면 횟수를 돌려준다."""
    await _lock_vision(db, user_id)
    log = await db.get(AiVisionLog, log_id)
    if log is None:
        return
    log.in_flight = max(0, log.in_flight - 1)
    if log.in_flight == 0 and log.overall_status is None:
        await db.delete(log)


async def complete_photo(
    db: AsyncSession, user_id: UUID, log_id: UUID, *,
    mode: str, part: str | None, status: str, confidence: float | None, elapsed_ms: int,
) -> None:
    """결과를 냈다. 이때부터 이 사진은 센 사진이다. 결과 저장과 같은 트랜잭션에서 부른다."""
    await _lock_vision(db, user_id)
    log = await db.get_one(AiVisionLog, log_id)
    log.in_flight = max(0, log.in_flight - 1)
    log.mode, log.part = mode, part
    log.overall_status, log.confidence_score, log.response_time_ms = status, confidence, elapsed_ms
