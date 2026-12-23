"""AI 기능 사용량 쿼터 관리 서비스.

전체 사용자 공통으로 AI 백과사전·Vision 건강체크 월간 한도를 관리한다.
한도 값은 환경변수(FREE_ENCYCLOPEDIA_MONTHLY_LIMIT, FREE_VISION_MONTHLY_LIMIT)로 설정 가능.
별도 quota 테이블 없이 기존 로그 테이블(AiEncyclopediaLog, AiVisionLog) 집계 방식.

한도는 사용자 시간대의 매달 1일에 다시 시작한다. 시간대를 모르는 사용자(출시된 앱)는 UTC다.
시각으로 세지 않고 쓸 때 정한 달(quota_month)로 센다. 그래서 시간대를 바꿔도 이미 쓴 것이
다른 달로 옮겨 가지 않고, 한 달치는 언제나 한 번만 받는다.

Quota 체크 시 pg_advisory_xact_lock으로 사용자별 직렬화하여 동시 요청에 의한
한도 초과를 방지한다. Advisory lock은 트랜잭션 종료(commit/rollback) 시 자동 해제.
"""

import logging
from datetime import date, datetime, timedelta, timezone
from uuid import UUID
from zoneinfo import ZoneInfo

from sqlalchemy import delete, func, select, text, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.config import get_settings
from app.models.ai_encyclopedia_log import AiEncyclopediaLog
from app.models.ai_vision_log import AiVisionLog
from app.models.user import User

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


def _now() -> datetime:
    return datetime.now(timezone.utc)


async def _timezone(db: AsyncSession, user_id: UUID) -> ZoneInfo:
    return ZoneInfo(await db.scalar(select(User.timezone).where(User.id == user_id)) or "UTC")


async def current_quota_month(db: AsyncSession, user_id: UUID) -> date:
    """지금 쓰면 어느 달의 한도에서 빠지는지. 그 달의 1일로 나타낸다.

    이미 새 달의 한도를 쓰기 시작했으면 서쪽으로 가서 달력이 지난달로 돌아가도 새 달에 머문다.
    """
    local_month = _now().astimezone(await _timezone(db, user_id)).date().replace(day=1)
    started = [
        await db.scalar(select(func.max(log.quota_month)).where(log.user_id == user_id))
        for log in (AiEncyclopediaLog, AiVisionLog)
    ]
    return max([local_month, *(month for month in started if month)])


async def next_reset_at(db: AsyncSession, user_id: UUID) -> datetime:
    """월 한도가 다시 시작되는 때: 사용자 시간대로 다음 달 1일 0시. UTC로 돌려준다."""
    month = await current_quota_month(db, user_id)
    year, following = (month.year + 1, 1) if month.month == 12 else (month.year, month.month + 1)
    return datetime(year, following, 1, tzinfo=await _timezone(db, user_id)).astimezone(timezone.utc)


async def _count(db: AsyncSession, log, user_id: UUID, month: date) -> int:
    used = select(func.count()).select_from(log).where(log.user_id == user_id, log.quota_month == month)
    # 답을 못 준 채 남은 예약은 청소하기 전에도 세지 않는다.
    used = used.where(~(_abandoned_question() if log is AiEncyclopediaLog else _abandoned_photo()))
    return await db.scalar(used) or 0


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
    used = await _count(db, AiEncyclopediaLog, user_id, await current_quota_month(db, user_id))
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
    await lock_questions(db, user_id)

    # 세는 달과 적는 달이 같아야 자정을 지나는 요청도 한도를 넘지 않는다.
    month = await current_quota_month(db, user_id)
    used = await _count(db, AiEncyclopediaLog, user_id, month)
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
        quota_month=month,
    )
    db.add(reservation)
    await db.flush()

    return {
        "allowed": True,
        "monthly_limit": _get_encyclopedia_limit(),
        "monthly_used": used + 1,
        "remaining": max(0, _get_encyclopedia_limit() - used - 1),
    }, reservation


# ── 앵박사 대화: 답한 질문만 센다 ───────────────────────────────────────
# 질문마다 자리를 하나 잡고, 답하면 세고, 답하지 못하면 돌려준다. 같은 질문을 다시 보내도 자리는 하나다.
# 출시된 앱의 질문과 같은 월 한도를 쓴다.

# 서버가 답하다 꺼지면 다른 서버가 이어서 답한다(pending_answer_service). 이어받을 서버도 없이
# 이 시간이 지난 자리는 세지 않는다.
QUESTION_ABANDONED_AFTER = timedelta(minutes=5)


def _abandoned_photo():
    log = AiVisionLog
    return (log.image_sha256.is_not(None) & log.overall_status.is_(None)
            & (log.created_at < _now() - _ABANDONED_AFTER))


def _abandoned_question():
    log = AiEncyclopediaLog
    return (log.question_id.is_not(None) & (log.response_length == 0)
            & (log.created_at < _now() - QUESTION_ABANDONED_AFTER))


async def lock_questions(db: AsyncSession, user_id: UUID) -> None:
    """이 사용자의 질문을 한 줄로 세운다. 트랜잭션이 끝나면 풀린다."""
    await db.execute(
        text("SELECT pg_advisory_xact_lock(:ns, :key)"),
        {"ns": _LOCK_NS_ENCYCLOPEDIA, "key": _user_lock_key(user_id)},
    )


async def reserve_question(
    db: AsyncSession, user_id: UUID, question_id: UUID, *, length: int, model: str,
) -> bool:
    """이 질문의 자리를 잡는다. 한도를 다 썼으면 False. [lock_questions] 뒤에 부르고 바로 commit한다."""
    await db.execute(delete(AiEncyclopediaLog).where(
        AiEncyclopediaLog.user_id == user_id, _abandoned_question()))
    quota, log = await check_and_reserve_encyclopedia(db, user_id, None, length, model)
    if log is not None:
        log.question_id = question_id
        log.created_at = _now()
        await db.flush()
    return quota["allowed"]


async def renew_question(db: AsyncSession, user_id: UUID, question_id: UUID, *, length: int, model: str) -> bool:
    """꺼진 서버가 잡아 둔 자리를 이어 쓴다. 그사이 지워졌으면 새로 잡는다. 한도를 다 썼으면 False."""
    kept = await db.execute(update(AiEncyclopediaLog).where(
        AiEncyclopediaLog.question_id == question_id, AiEncyclopediaLog.response_length == 0,
    ).values(created_at=_now()))
    return kept.rowcount == 1 or await reserve_question(db, user_id, question_id, length=length, model=model)


async def release_question(db: AsyncSession, question_id: UUID) -> None:
    """답하지 못했다. 이미 답한 질문의 횟수는 돌려주지 않는다."""
    await db.execute(delete(AiEncyclopediaLog).where(
        AiEncyclopediaLog.question_id == question_id, AiEncyclopediaLog.response_length == 0))


async def complete_question(
    db: AsyncSession, question_id: UUID, *, response_length: int, elapsed_ms: int, tokens: int | None,
) -> None:
    """답했다. 답을 저장하는 트랜잭션에서 부른다."""
    await db.execute(update(AiEncyclopediaLog).where(AiEncyclopediaLog.question_id == question_id).values(
        response_length=response_length, response_time_ms=elapsed_ms, tokens_used=tokens))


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
    used = await _count(db, AiVisionLog, user_id, await current_quota_month(db, user_id))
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
    await _lock_vision(db, user_id)

    month = await current_quota_month(db, user_id)
    used = await _count(db, AiVisionLog, user_id, month)
    if used >= _get_vision_limit():
        return {
            "allowed": False,
            "monthly_limit": _get_vision_limit(),
            "monthly_used": used,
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
        quota_month=month,
    )
    db.add(reservation)
    await db.flush()

    return {
        "allowed": True,
        "monthly_limit": _get_vision_limit(),
        "monthly_used": used + 1,
        "remaining": _get_vision_limit() - used - 1,
    }, reservation


# ── 사진 확인: 같은 사진은 한 번만 센다 ─────────────────────────────────
# 같은 사진인지는 서버가 받은 파일의 해시로 정한다. 앱이 "같은 사진"이라고 주장할 방법이 없다.
# AI를 기다리는 동안 트랜잭션을 잡지 않으므로, 아래 함수는 각각 부른 쪽이 바로 commit한다.

# 서버가 분석 중에 꺼지면 예약만 남는다. 이 시간이 지난 예약은 다음 요청이 지운다.
_ABANDONED_AFTER = timedelta(minutes=10)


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
    now = _now()
    await db.execute(
        delete(AiVisionLog).where(AiVisionLog.user_id == user_id, _abandoned_photo())
    )
    log = await db.scalar(
        select(AiVisionLog).where(AiVisionLog.user_id == user_id, AiVisionLog.image_sha256 == image_sha256)
    )
    if log is None:
        month = await current_quota_month(db, user_id)
        if await _count(db, AiVisionLog, user_id, month) >= _get_vision_limit():
            return None
        log = AiVisionLog(
            user_id=user_id, pet_id=pet_id, mode="photo", image_size_bytes=image_size_bytes,
            response_time_ms=0, model="gpt-4o", tier="free", image_sha256=image_sha256, in_flight=0,
            created_at=now, quota_month=month,
        )
        db.add(log)
    elif log.overall_status is None:
        log.created_at = now  # 버려진 예약으로 보지 않게 한다. 어느 달에서 빠지는지는 바꾸지 않는다.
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
