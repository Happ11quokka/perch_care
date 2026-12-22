"""앵박사 대화 (새 앱). 출시된 앱은 /ai/encyclopedia와 /chat을 그대로 쓴다.

주소는 접속 기록에 남으므로 새의 ID는 주소에 넣지 않고 본문으로만 받는다.
"""
from datetime import datetime
from uuid import UUID

from fastapi import APIRouter, Depends, Header, Query
from fastapi.security import HTTPAuthorizationCredentials
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import async_session_factory, get_db
from app.dependencies import get_current_user, security
from app.limiter import KeyLimit
from app.models.user import User
from app.schemas.consultation import (
    AnswerSeen, AskResponse, Conversation, ConversationSummary, PhoneConversation, QuestionCreate,
)
from app.services import consultation_service, pending_answer_service
from app.services.visit_summary_service import language_of

router = APIRouter(prefix="/consultations", tags=["consultations"])

# 답하지 못한 질문은 월 한도를 쓰지 않지만 AI 비용은 들 수 있다.
# slowapi의 데코레이터는 막을 때 사용자 ID를 로그에 적어서 쓰지 않는다.
_question_limit = KeyLimit("consultation", "10/minute;100/day")


@router.post("/questions", response_model=AskResponse)
async def ask(
    body: QuestionCreate,
    credentials: HTTPAuthorizationCredentials = Depends(security),
    accept_language: str | None = Header(None),
):
    """질문하고 답을 기다린다. 두 마리를 물어도 질문 한 번이고, 답했을 때만 센다."""
    # Depends로 쓰면 AI를 기다리는 동안 DB 연결을 쥐고 있으므로 직접 부른다.
    async with async_session_factory() as db:
        user_id = (await get_current_user(credentials, db)).id
    _question_limit.hit(str(user_id))
    return await consultation_service.ask(user_id, body, language_of(accept_language, default="ko"))


@router.post("/seen", status_code=204)
async def seen(
    body: AnswerSeen,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """답을 화면에 띄웠을 때 앱이 부른다. 소식이 없으면 보고 있지 않은 것으로 보고 도착 알림을 보낸다."""
    await pending_answer_service.seen(db, current_user.id, body.answer_id)


@router.get("", response_model=list[ConversationSummary])
async def list_conversations(
    limit: int = Query(30, ge=1, le=200),
    before: datetime | None = None,
    before_id: UUID | None = None,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """최근 순. 다음 쪽은 마지막 대화의 last_message_at과 id를 before와 before_id에 준다."""
    after = (before, before_id) if before and before_id else None
    return await consultation_service.list_conversations(db, current_user.id, limit, after)


@router.post("/from-phone", status_code=204)
async def bring_from_phone(
    body: PhoneConversation,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """출시된 앱이 서버에 저장하지 못해 휴대폰에만 있는 대화를 저장한다. 여러 번 보내도 한 번만 저장한다."""
    await consultation_service.bring_from_phone(db, current_user.id, body)


@router.get("/{conversation_id}", response_model=Conversation)
async def get_conversation(
    conversation_id: UUID,
    limit: int = Query(40, ge=1, le=200),
    before: UUID | None = None,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """최근 질문 limit개와 그 답. 출시된 앱의 대화는 답도 하나로 센다. before는 이 메시지보다 앞의 것."""
    return await consultation_service.get_conversation(db, current_user.id, conversation_id, limit, before)
