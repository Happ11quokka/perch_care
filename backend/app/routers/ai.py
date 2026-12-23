import base64
import json
import time
import logging
from collections.abc import AsyncIterator
from uuid import UUID

from fastapi import APIRouter, Depends, Form, HTTPException, Request, UploadFile, File, status
from fastapi.responses import StreamingResponse
from slowapi import Limiter
from sqlalchemy.ext.asyncio import AsyncSession

from app.config import get_settings
from app.database import get_db, async_session_factory
from app.dependencies import get_current_user
from app.limiter import client_ip
from app.models.user import User
from app.models.ai_encyclopedia_log import AiEncyclopediaLog
from app.schemas.ai import AiEncyclopediaRequest, AiEncyclopediaResponse
from app.services import ai_service, consultation_answer, pet_service, released_app_wording
from app.services.released_app_wording import soften_check
from app.services.quota_service import (
    check_encyclopedia_quota,
    check_vision_access,
    check_and_reserve_encyclopedia,
    check_and_reserve_vision,
    next_reset_at,
)
from sqlalchemy import delete, update
from app.utils.security import decode_token

logger = logging.getLogger(__name__)


def _get_user_rate_limit_key(request: Request) -> str:
    """JWT에서 사용자 ID 추출하여 rate limit 키로 사용. 실패 시 IP fallback."""
    auth_header = request.headers.get("Authorization", "")
    if auth_header.startswith("Bearer "):
        payload = decode_token(auth_header[7:])
        if payload and payload.get("sub"):
            return f"user:{payload['sub']}"
    return f"ip:{client_ip(request)}"


limiter = Limiter(key_func=_get_user_rate_limit_key)
router = APIRouter(prefix="/ai", tags=["ai"])


def _fixed_guidance(body: AiEncyclopediaRequest, *, only_urgent: bool = False) -> str | None:
    """증상의 낱말이 있는 질문이면 AI 없이 보낼 정해 둔 글. 저장하지도 횟수에 세지도 않는다."""
    heard = released_app_wording.hear(body.query, body.history)
    if only_urgent and not heard.urgent:
        return None
    fixed = consultation_answer.without_ai(body.query, "ko", heard)
    return fixed and fixed.content


def _vet_line_if_maybe(body: AiEncyclopediaRequest) -> str | None:
    """"혹시"인 질문의 답이 중간에 끊겼을 때 이어 보낼 한 줄."""
    return _fixed_guidance(body) if released_app_wording.hear(body.query, body.history).maybe else None


@router.post("/encyclopedia", response_model=AiEncyclopediaResponse)
async def encyclopedia(
    body: AiEncyclopediaRequest,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    model, _ = ai_service._select_model("free")
    try:
        pet_uuid = UUID(body.pet_id) if body.pet_id else None
    except (ValueError, AttributeError):
        pet_uuid = None
    if pet_uuid:
        await pet_service.get_pet_by_id(db, pet_uuid, current_user.id)  # 소유권 확인

    # Phase 2: 쿼터 체크 + 슬롯 예약 (advisory lock으로 동시 요청 방지)
    quota, reservation = await check_and_reserve_encyclopedia(
        db, current_user.id, pet_uuid, len(body.query), model,
    )
    if not quota["allowed"]:
        if fixed := _fixed_guidance(body):
            return AiEncyclopediaResponse(answer=fixed, vet_recommended=True)
        raise HTTPException(
            status_code=status.HTTP_429_TOO_MANY_REQUESTS,
            detail="이번 달 사용 한도에 도달했어요. 다음 달에 다시 이용할 수 있어요.",
        )

    start = time.monotonic()
    # AI 실패 시 트랜잭션 rollback → 예약 자동 삭제 (get_db 패턴)
    try:
        raw_answer = await ai_service.ask(
            db=db,
            query=body.query,
            history=body.history,
            pet_id=body.pet_id,
            pet_profile_context=body.pet_profile_context,
            temperature=body.temperature,
            max_tokens=body.max_tokens,
            user_id=current_user.id,
        )
    except Exception as e:
        if not (fixed := _fixed_guidance(body)):
            raise
        logger.error("AI answer failed: %s", type(e).__name__)
        await db.rollback()
        return AiEncyclopediaResponse(answer=fixed, vet_recommended=True)

    parsed = ai_service.parse_response_metadata(raw_answer)
    elapsed_ms = int((time.monotonic() - start) * 1000)

    if reservation:
        # 예약 로그 업데이트 (allowed=True면 항상 존재)
        reservation.response_length = len(parsed["answer"])
        reservation.response_time_ms = elapsed_ms

    return AiEncyclopediaResponse(
        answer=parsed["answer"],
        category=parsed["category"],
        severity=parsed["severity"],
        vet_recommended=parsed["vet_recommended"],
    )


@router.post("/encyclopedia/stream")
@limiter.limit("20/minute")
async def encyclopedia_stream(
    body: AiEncyclopediaRequest,
    request: Request,
    current_user: User = Depends(get_current_user),
):
    """SSE 스트리밍으로 AI 백과사전 응답을 실시간 전송한다."""
    model, tier_max_tokens = ai_service._select_model("free")
    effective_max_tokens = min(body.max_tokens, tier_max_tokens)

    pet_uuid = None
    if body.pet_id:
        try:
            pet_uuid = UUID(body.pet_id)
        except (ValueError, AttributeError):
            pass

    # Phase 2: 쿼터 체크 + 슬롯 예약 (별도 세션 — commit하여 동시 요청에 노출)
    reservation_id = None
    async with async_session_factory() as quota_db:
        if pet_uuid:
            await pet_service.get_pet_by_id(quota_db, pet_uuid, current_user.id)  # 소유권 확인
        quota, reservation = await check_and_reserve_encyclopedia(
            quota_db, current_user.id, pet_uuid, len(body.query), model,
        )
        if not quota["allowed"]:
            if fixed := _fixed_guidance(body):
                return _event_stream(_fixed_events(fixed))
            raise HTTPException(
                status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                detail="이번 달 사용 한도에 도달했어요. 다음 달에 다시 이용할 수 있어요.",
            )
        if reservation:
            await quota_db.commit()  # 예약 커밋 + advisory lock 해제
            reservation_id = reservation.id

    start_time = time.monotonic()

    # 짧은 세션으로 사전 조회 후 즉시 반환 (스트리밍 중 커넥션 점유 방지)
    async with async_session_factory() as prefetch_db:
        system_message = await ai_service.prepare_system_message(
            db=prefetch_db,
            query=body.query,
            pet_id=body.pet_id,
            pet_profile_context=body.pet_profile_context,
            user_id=current_user.id,
        )

    # 캡처한 값들 — 제너레이터 내부에서 DB 불필요
    query_text = body.query
    history = body.history
    temperature = body.temperature

    async def event_generator():
        accumulated = []
        meta_stripped = False
        meta_buffer = ""
        empty = []
        shown = False  # 앱에 글이 나갔는가
        try:
            async for token in ai_service.ask_stream_with_message(
                system_message=system_message,
                query=query_text,
                history=history,
                model=model,
                temperature=temperature,
                effective_max_tokens=effective_max_tokens,
                on_empty=lambda: empty.append(True),
            ):
                accumulated.append(token)
                # 메타데이터 태그가 응답 첫 부분에 포함 — 클라이언트에 보내지 않음
                if not meta_stripped:
                    meta_buffer += token
                    if "-->" in meta_buffer:
                        # 메타 태그 종료: 태그 이후 텍스트만 전송
                        meta_stripped = True
                        remainder = meta_buffer.split("-->", 1)[1].lstrip("\n")
                        if remainder:
                            shown = True
                            yield f"data: {json.dumps({'token': remainder}, ensure_ascii=False)}\n\n"
                        continue
                    # 안전장치: 200자 초과 시 메타태그 없는 것으로 판단하고 버퍼 플러시
                    if len(meta_buffer) > 200:
                        meta_stripped = shown = True
                        yield f"data: {json.dumps({'token': meta_buffer}, ensure_ascii=False)}\n\n"
                        continue
                    continue
                shown = True
                yield f"data: {json.dumps({'token': token}, ensure_ascii=False)}\n\n"

            # 메타 태그 없이 짧게 끝난 답도 보낸다
            if not meta_stripped and (text := ai_service.parse_response_metadata(meta_buffer)["answer"]):
                shown = True
                yield f"data: {json.dumps({'token': text}, ensure_ascii=False)}\n\n"

            # 전체 응답에서 메타데이터 파싱
            full_raw = "".join(accumulated)
            parsed = ai_service.parse_response_metadata(full_raw)

            # P2: done 이벤트에 메타데이터 포함
            done_payload = {"done": True}
            if parsed["category"]:
                done_payload["category"] = parsed["category"]
            if parsed["severity"]:
                done_payload["severity"] = parsed["severity"]
            if parsed["vet_recommended"] is not None:
                done_payload["vet_recommended"] = parsed["vet_recommended"]
            yield f"data: {json.dumps(done_payload, ensure_ascii=False)}\n\n"

        except Exception as e:
            logger.error(f"AI stream error: {e}", exc_info=True)
            # 앱은 받은 글이 하나도 없을 때만 /encyclopedia로 다시 묻고, 있으면 그 글을 답으로 남긴다. 그래서 글이 나가기
            # 전이면 급할 때만 정해 둔 글로 끝내고("혹시"는 다시 물은 답이나 그 오류에 한 줄이 붙는다), 나간 뒤면 "혹시"
            # 한 줄을 이어 보낸 다음 오류를 알린다(급한 답은 이미 병원부터 말했다).
            fixed = None
            if not shown:
                empty.append(True)
                fixed = _fixed_guidance(body, only_urgent=True)
            elif line := _vet_line_if_maybe(body):
                yield f"data: {json.dumps({'token': f'{chr(10) * 2}{line}'}, ensure_ascii=False)}\n\n"
            if fixed:
                async for event in _fixed_events(fixed):
                    yield event
            else:
                yield f"data: {json.dumps({'error': '답변 생성 중 오류가 발생했습니다.'}, ensure_ascii=False)}\n\n"
        finally:
            # P1: 로그 기록은 별도 세션에서 수행 (스트리밍 세션과 분리)
            elapsed_ms = int((time.monotonic() - start_time) * 1000)
            full_response = "".join(accumulated)
            try:
                async with async_session_factory() as log_session:
                    if reservation_id:
                        if empty or not full_response:
                            # AI 실패(토큰 0개, 정해 둔 말만 나갔다): 예약 삭제 → 쿼터 슬롯 반환
                            await log_session.execute(
                                delete(AiEncyclopediaLog)
                                .where(AiEncyclopediaLog.id == reservation_id)
                            )
                        else:
                            # Free 사용자: 예약 로그 업데이트
                            await log_session.execute(
                                update(AiEncyclopediaLog)
                                .where(AiEncyclopediaLog.id == reservation_id)
                                .values(
                                    response_length=len(full_response),
                                    response_time_ms=elapsed_ms,
                                )
                            )
                    await log_session.commit()
            except Exception as log_err:
                logger.error(f"AI stream log save failed: {log_err}", exc_info=True)

    return _event_stream(event_generator())


def _event_stream(events: AsyncIterator[str]) -> StreamingResponse:
    return StreamingResponse(
        events,
        media_type="text/event-stream",
        headers={"Cache-Control": "no-cache", "X-Accel-Buffering": "no"},
    )


async def _fixed_events(text: str) -> AsyncIterator[str]:
    yield f"data: {json.dumps({'token': text}, ensure_ascii=False)}\n\n"
    yield f"data: {json.dumps({'done': True, 'vet_recommended': True}, ensure_ascii=False)}\n\n"


_ALLOWED_MIME_TYPES = {"image/jpeg", "image/png", "image/webp"}


@router.post("/vision/analyze")
@limiter.limit("10/minute")
async def analyze_vision_no_pet(
    request: Request,
    mode: str = Form(...),
    part: str | None = Form(None),
    notes: str | None = Form(None),
    language: str | None = Form(None),
    image: UploadFile = File(...),
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """펫 없이 Vision 분석 (food 모드 전용). DB 저장 없이 결과만 반환."""
    settings = get_settings()

    # 입력 검증을 쿼터 체크 전에 수행 (불필요한 잠금 방지)
    if mode != "food":
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="펫 없이는 food 모드만 사용할 수 있습니다",
        )

    content_type = image.content_type or ""
    if content_type not in _ALLOWED_MIME_TYPES:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"지원하지 않는 이미지 형식입니다. {', '.join(_ALLOWED_MIME_TYPES)}만 허용됩니다",
        )

    image_bytes = await image.read()
    if len(image_bytes) > settings.max_upload_size:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"이미지 크기가 {settings.max_upload_size // (1024 * 1024)}MB를 초과합니다",
        )
    if len(image_bytes) == 0:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="빈 이미지 파일입니다",
        )

    # Phase 2: Vision 쿼터 체크 + 슬롯 예약 (advisory lock으로 동시 요청 방지)
    vis, reservation = await check_and_reserve_vision(
        db, current_user.id, None, mode, part, len(image_bytes),
    )
    if not vis["allowed"]:
        raise HTTPException(status_code=403, detail="이번 달 사용 한도에 도달했어요. 다음 달에 다시 이용할 수 있어요.")

    image_base64 = base64.b64encode(image_bytes).decode("utf-8")

    start_time = time.monotonic()
    # AI 실패 시 HTTPException → get_db rollback → 예약 자동 삭제
    try:
        result = soften_check(mode, await ai_service.analyze_vision_health_check(
            db=db,
            pet_id=None,
            user_id=current_user.id,
            image_base64=image_base64,
            mime_type=content_type,
            mode=mode,
            part=part,
            notes=notes,
            language=language,
        ))
    except Exception as e:
        logger.error("Vision analysis (no pet) failed: %s", e, exc_info=True)
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="이미지 분석 중 오류가 발생했습니다. 잠시 후 다시 시도해주세요.",
        )

    # Vision 사용 로그 업데이트/생성
    elapsed_ms = int((time.monotonic() - start_time) * 1000)
    confidence = None
    overall_status = None
    if isinstance(result, dict):
        cs = result.get("confidence_score")
        confidence = float(cs) if isinstance(cs, (int, float)) else None
        overall_status = result.get("overall_status")

    if reservation:
        # 예약 로그 업데이트 (allowed=True면 항상 존재)
        reservation.response_time_ms = elapsed_ms
        reservation.confidence_score = confidence
        reservation.overall_status = overall_status

    return {"result": result}


@router.get("/quota")
async def get_ai_quota(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """현재 사용자의 AI 기능 쿼터를 조회한다."""
    # 남은 횟수보다 먼저 정한다. 그사이 달이 바뀌어도 "다 썼고 한 달 뒤에 시작"이 되지 않는다.
    resets_at = await next_reset_at(db, current_user.id)
    enc = await check_encyclopedia_quota(db, current_user.id)
    vis = await check_vision_access(db, current_user.id)
    return {
        "ai_encyclopedia": {
            "monthly_limit": enc["monthly_limit"],
            "monthly_used": enc["monthly_used"],
            "remaining": enc["remaining"],
        },
        "vision": {
            "monthly_limit": vis["monthly_limit"],
            "monthly_used": vis["monthly_used"],
            "remaining": vis["remaining"],
        },
        # 두 한도가 함께 다시 시작되는 때 (사용자 시간대의 다음 달 1일 0시).
        "resets_at": resets_at,
    }
