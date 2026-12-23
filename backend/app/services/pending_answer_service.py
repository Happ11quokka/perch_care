"""답하는 중인 질문과 아직 보지 않은 답.

맡기(take) → 답 저장(answered) → 앱이 보았다고 알림(seen) 또는 도착 알림(announce_unseen).
맡은 서버가 LEASE 안에 끝내지 못하면 꺼진 것으로 보고 다른 서버가 다시 맡는다.
commit은 부른 쪽이 한다.
"""
from datetime import datetime, timedelta, timezone
from uuid import UUID

from sqlalchemy import delete, select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import async_session_factory
from app.models.ai_chat_message import AiChatMessage
from app.models.ai_chat_session import AiChatSession
from app.models.notification import Notification
from app.models.pending_answer import PendingAnswer
from app.services import quota_service
from app.services.notify_service import NotificationKind, notify

LEASE = timedelta(seconds=75)  # 답하는 제한 시간(50초)보다 길어야 한다
MAX_ATTEMPTS = 3
# 답을 띄운 앱은 바로 보았다고 알린다. 이 안에 소식이 없으면 보고 있지 않은 것으로 여긴다.
SEEN_WITHIN = timedelta(seconds=10)

NOTICE = "answer_arrived"
# 잠금 화면에 보이므로 질문, 답, 새 이름을 넣지 않는다.
_TEXTS = {
    "ko": {"title": "앵박사의 답이 도착했어요", "body": "대화를 열어 확인해 보세요."},
    "en": {"title": "Your answer is ready", "body": "Open the chat to read it."},
    "zh": {"title": "回答已送达", "body": "打开对话查看吧。"},
}


def _now() -> datetime:
    return datetime.now(timezone.utc)


async def take(db: AsyncSession, question_id: UUID, language: str) -> int | None:
    """이 질문에 답하기로 하고 순번을 받는다. 다른 서버가 답하는 중이면 None.

    `quota_service.lock_questions` 뒤에 부른다.
    """
    pending = await db.get(PendingAnswer, question_id, with_for_update=True)
    if pending is None:
        db.add(PendingAnswer(question_id=question_id, language=language, attempt=1, taken_at=_now()))
        await db.flush()
        return 1
    if not _is_lost(pending):
        return None
    pending.attempt += 1
    pending.taken_at = _now()
    await db.flush()
    return pending.attempt


async def take_over(db: AsyncSession, question_id: UUID) -> tuple[int, str] | None:
    """꺼진 서버가 답하던 질문을 이어 맡고 (순번, 언어)를 받는다. 이미 끝났으면 None."""
    pending = await db.get(PendingAnswer, question_id)
    if pending is None:
        return None
    attempt = await take(db, question_id, pending.language)
    return None if attempt is None else (attempt, pending.language)


def _is_lost(pending: PendingAnswer) -> bool:
    return pending.answered_at is None and pending.taken_at <= _now() - LEASE


async def drop(db: AsyncSession, question_id: UUID) -> None:
    await db.execute(delete(PendingAnswer).where(PendingAnswer.question_id == question_id))


async def lost(db: AsyncSession) -> list[tuple[UUID, UUID]]:
    """맡은 서버가 끝내지 못한 (사용자, 질문)."""
    rows = await db.execute(
        select(AiChatSession.user_id, PendingAnswer.question_id)
        .join(AiChatMessage, AiChatMessage.id == PendingAnswer.question_id)
        .join(AiChatSession, AiChatSession.id == AiChatMessage.session_id)
        .where(PendingAnswer.answered_at.is_(None), PendingAnswer.taken_at <= _now() - LEASE)
        .order_by(PendingAnswer.taken_at).limit(20))
    return list(rows.tuples())


async def answered(db: AsyncSession, question_id: UUID, attempt: int, at: datetime) -> bool:
    """답을 저장한다. 그사이 다른 서버가 맡았으면 False이고, 이 답은 버려야 한다."""
    result = await db.execute(update(PendingAnswer).where(
        PendingAnswer.question_id == question_id, PendingAnswer.attempt == attempt,
        PendingAnswer.answered_at.is_(None)).values(answered_at=at))
    return result.rowcount == 1


async def give_up(question_id: UUID, attempt: int) -> None:
    """답하지 못했다. 횟수를 돌려준다. 다른 서버가 맡았거나 답했으면 그대로 둔다."""
    async with async_session_factory() as db:
        pending = await db.get(PendingAnswer, question_id, with_for_update=True)
        if pending is not None:
            if pending.attempt != attempt or pending.answered_at is not None:
                return
            await db.delete(pending)
        await quota_service.release_question(db, question_id)
        await db.commit()


async def hand_over(question_id: UUID, attempt: int) -> None:
    """서버가 꺼지는 중이다. 기다리지 않고 다른 서버가 바로 맡게 한다."""
    async with async_session_factory() as db:
        await db.execute(update(PendingAnswer).where(
            PendingAnswer.question_id == question_id, PendingAnswer.attempt == attempt,
            PendingAnswer.answered_at.is_(None)).values(taken_at=_now() - LEASE))
        await db.commit()


async def answering(db: AsyncSession, question_ids: list[UUID]) -> set[UUID]:
    """아직 답이 올 질문. 이어서 맡을 서버가 오래 없으면 답하지 못한 것으로 본다."""
    return set(await db.scalars(select(PendingAnswer.question_id).where(
        PendingAnswer.question_id.in_(question_ids), PendingAnswer.answered_at.is_(None),
        PendingAnswer.taken_at > _now() - quota_service.QUESTION_ABANDONED_AFTER)))


# ── 도착 알림 ─────────────────────────────────────────────────────────

async def seen(db: AsyncSession, user_id: UUID, answer_id: UUID) -> None:
    """앱이 이 답을 화면에 띄웠다. 대화의 그 앞 답도 본 것이다. 이미 간 알림은 읽음으로 바꾼다."""
    answer = await db.scalar(
        select(AiChatMessage).join(AiChatSession, AiChatSession.id == AiChatMessage.session_id)
        .where(AiChatMessage.id == answer_id, AiChatSession.user_id == user_id,
               AiChatMessage.reply_to_id.is_not(None)))
    if answer is None:
        return
    await db.execute(delete(PendingAnswer).where(
        PendingAnswer.answered_at <= answer.created_at,
        PendingAnswer.question_id.in_(
            select(AiChatMessage.id).where(AiChatMessage.session_id == answer.session_id))))
    await db.execute(update(Notification).where(
        *_notices(user_id, answer.session_id), Notification.is_read.is_(False)).values(is_read=True))


async def forget_conversation(db: AsyncSession, user_id: UUID, conversation_id: UUID) -> None:
    """지운 대화의 도착 알림을 알림함에서 뺀다. 답하는 중이던 질문은 대화와 함께 지워진다.

    대화를 지운 뒤에 부른다. 먼저 부르면 그사이 저장된 알림이 남는다.
    """
    await db.execute(delete(Notification).where(*_notices(user_id, conversation_id)))


def _notices(user_id: UUID, conversation_id: UUID):
    return (Notification.user_id == user_id, Notification.type == NOTICE,
            Notification.data["conversation_id"].astext == str(conversation_id))


async def announce_unseen(db: AsyncSession) -> None:
    """본 화면이 없는 답을 알린다. 서버 여러 대가 함께 돌아도 한 번이다. 직접 물어본 답이라 밤에도 푸시를 보낸다."""
    unseen = (await db.execute(
        select(PendingAnswer, AiChatSession.id, AiChatSession.user_id)
        .join(AiChatMessage, AiChatMessage.id == PendingAnswer.question_id)
        .join(AiChatSession, AiChatSession.id == AiChatMessage.session_id)
        .where(PendingAnswer.answered_at <= _now() - SEEN_WITHIN)
        .limit(100).with_for_update(of=PendingAnswer, skip_locked=True))).all()
    for pending, conversation_id, user_id in unseen:
        await notify(db, [user_id], NotificationKind.ANSWER_ARRIVED, _TEXTS, type=NOTICE,
                     data={"conversation_id": str(conversation_id)})
        await db.delete(pending)
