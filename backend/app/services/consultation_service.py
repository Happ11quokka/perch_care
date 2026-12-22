"""앵박사 대화. 새를 한두 마리 연결하고, 질문과 답을 서버가 함께 저장한다.

질문 저장과 횟수 예약(commit) → 기록 읽기 → AI → 답 저장 순서라, AI를 기다리는 동안 잠금도 DB 연결도
잡지 않는다. 앱이 기다리다 나가도 서버는 끝까지 답하고 저장한다.
질문, 답, 기록, 이름, 사용자와 새의 ID는 로그에 남기지 않는다.
"""
import asyncio
import logging
import time
from datetime import datetime, timezone
from uuid import UUID
from zoneinfo import ZoneInfo

from fastapi import HTTPException, status
from sqlalchemy import select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.config import get_settings
from app.database import async_session_factory
from app.models.ai_chat_message import AiChatMessage
from app.models.ai_chat_session import AiChatSession, AiChatSessionBird
from app.models.ai_health_check import AiHealthCheck
from app.models.pet import Pet
from app.models.user import User
from app.schemas.consultation import (
    AskResponse, AttachedPhoto, Conversation, ConversationBird, ConversationMessage, ConversationSummary, QuestionCreate,
)
from app.services import (
    chat_service, consultation_answer, judgment_signs, pet_service, photo_signs, quota_service,
)
from app.services.consultation_answer import Earlier
from app.services.consultation_records import recent_records
from app.services.feature_switch_service import Feature, enabled_features
from app.services.record_reminder_service import OLD_APP_TIMEZONE

logger = logging.getLogger(__name__)

_ANSWER_TIMEOUT_SECONDS = 50  # 앱은 60초를 기다린다
_MESSAGES = 200
_EARLIER_QUESTIONS = 6


async def ask(user_id: UUID, body: QuestionCreate, language: str) -> AskResponse:
    """질문에 답한다. 같은 id를 다시 보내면 저장된 답을 주거나, 답하지 못한 질문에 다시 답한다."""
    async with async_session_factory() as db:
        await quota_service.lock_questions(db, user_id)
        question = await db.get(AiChatMessage, body.id)
        if question is not None:
            session = await chat_service.get_session_by_id(db, question.session_id, user_id)
            answer = await db.scalar(select(AiChatMessage).where(AiChatMessage.reply_to_id == question.id))
            if question.role != "user" or question.reply_to_id is not None:
                raise HTTPException(status.HTTP_409_CONFLICT, "This id is already used")
            if answer is not None:
                return await _answered(db, session, question, answer)
        elif await db.get(AiChatSession, body.conversation_id) is not None:
            session = await chat_service.get_session_by_id(db, body.conversation_id, user_id)
        else:
            birds = [await pet_service.get_pet_by_id(db, bird_id, user_id) for bird_id in body.bird_ids]
            session = None

        if await quota_service.questions_in_progress(db, [body.id]):
            raise HTTPException(status.HTTP_409_CONFLICT, "Still answering this question")
        if session is not None:
            birds = (await _birds_of(db, [session]))[session.id]
        bird_ids = [bird.id for bird in birds if bird.id]
        if question is not None:
            photo = (await _photos(db, [question])).get(question.id)
            about_date = question.about_date
        else:
            photo = await _read_photo(db, user_id, bird_ids, body.photo_check_id, language)
            about_date = body.about_date
            if body.photo_check_id and photo is None:
                return AskResponse(outcome="photo_unavailable")
        # 한도를 보기 전에 정한다. 뒤에 정하면 그사이 달이 바뀌어 한 달 뒤를 알려 줄 수 있다.
        resets_at = await quota_service.next_reset_at(db, user_id)
        text = question.content if question is not None else body.text
        if not await quota_service.reserve_question(
                db, user_id, body.id, length=len(text), model=consultation_answer.MODEL):
            await db.commit()
            return AskResponse(outcome="limit_reached", resets_at=resets_at,
                               monthly_limit=get_settings().free_encyclopedia_monthly_limit)
        if session is None:
            session = await _start(db, user_id, body.conversation_id, birds, text)
        if question is None:
            db.add(AiChatMessage(
                id=body.id, session_id=session.id, role="user", content=text, about_date=about_date,
                photo_check_id=body.photo_check_id,
                metadata_={"photo": photo.model_dump(mode="json")} if photo else None))
            await _touch(db, session.id)
        earlier = await _earlier(db, session.id)
        judging = Feature.JUDGMENT_CARD in await enabled_features(db, user_id)
        await db.commit()

    started = time.monotonic()
    answered = False
    try:
        async with asyncio.timeout(_ANSWER_TIMEOUT_SECONDS):
            async with async_session_factory() as db:
                read = [await recent_records(db, user_id, bird_id, language, about_date) for bird_id in bird_ids]
            records = [bird for bird in read if bird is not None]
            seen = photo if photo and not photo.deleted else None
            written = await consultation_answer.write(
                text, records, earlier, language, photo=seen, ask_signs=judging)
        elapsed_ms = int((time.monotonic() - started) * 1000)
        details = {
            "answer": written.answer.model_dump(mode="json") if written.answer else None,
            "basis": written.basis.model_dump(mode="json"),
            "records": [bird.model_dump(mode="json") for bird in records],
            "suggest_photo": written.photo_would_help and photo is None and bool(records),
        }
        if judging:
            details["judgment"] = {
                "signs": written.signs + (seen.signs if seen else []), "language": written.language}
        response = await _save(user_id, session.id, body.id, written, details, elapsed_ms)
        answered = True
    except HTTPException:
        raise
    except Exception as e:
        # 오류 글에 질문이나 기록이 섞여 나올 수 있어 종류만 남긴다.
        logger.error("Consultation failed: model=%s ms=%d error=%s",
                     consultation_answer.MODEL, int((time.monotonic() - started) * 1000), type(e).__name__)
        raise HTTPException(status.HTTP_502_BAD_GATEWAY, "답을 만들지 못했어요. 잠시 후 다시 시도해 주세요.") from None
    finally:
        if not answered:
            # 서버가 멈추는 중이어도 횟수를 돌려준다.
            await asyncio.shield(_release(body.id))
    logger.info("Consultation answered: model=%s ms=%d prompt_tokens=%s completion_tokens=%s",
                consultation_answer.MODEL, elapsed_ms, written.prompt_tokens, written.completion_tokens)
    # 자리: 답이 왔을 때 앱이 화면을 보고 있지 않으면 도착 알림(#28)
    return response


async def _start(db: AsyncSession, user_id: UUID, id: UUID, birds: list[Pet], text: str) -> AiChatSession:
    now = datetime.now(timezone.utc)
    session = AiChatSession(
        id=id, user_id=user_id, title=text[:50], started_at=now, last_message_at=now, message_count=0,
        # 두 마리면 비운다. 한 마리만 넣으면 pet_id를 읽는 곳이 그 새만의 대화로 안다.
        pet_id=birds[0].id if len(birds) == 1 else None,
    )
    db.add(session)
    await db.flush()
    db.add_all(AiChatSessionBird(session_id=session.id, position=position, pet_id=bird.id, name=bird.name)
               for position, bird in enumerate(birds))
    await db.flush()
    return session


async def _touch(db: AsyncSession, session_id: UUID) -> bool:
    """메시지 하나가 늘었다. 그사이 대화를 지웠으면 False."""
    result = await db.execute(update(AiChatSession).where(AiChatSession.id == session_id).values(
        last_message_at=datetime.now(timezone.utc), message_count=AiChatSession.message_count + 1))
    return result.rowcount == 1


async def _read_photo(
    db: AsyncSession, user_id: UUID, bird_ids: list[UUID], check_id: UUID | None, language: str,
) -> AttachedPhoto | None:
    """붙인 사진 확인 결과. [bird_ids]의 결과가 아니거나, 지웠거나, 정해 둔 관찰 문장이 없으면 None."""
    if check_id is None:
        return None
    check = await db.scalar(
        select(AiHealthCheck).where(AiHealthCheck.id == check_id, AiHealthCheck.pet_id.in_(bird_ids)))
    seen = photo_signs.codes_of(check.result or {}) if check else None
    if seen is None:
        return None
    target, signs = seen
    zone = ZoneInfo(await db.scalar(select(User.timezone).where(User.id == user_id)) or OLD_APP_TIMEZONE)
    return AttachedPhoto(
        check_id=check.id, bird_id=check.pet_id, bird_name=await db.scalar(select(Pet.name).where(Pet.id == check.pet_id)),
        date=check.checked_at.astimezone(zone).date(), target=target, signs=signs,
        lines=photo_signs.observations(target, signs, language), image_url=check.image_url)


async def _photos(db: AsyncSession, messages: list[AiChatMessage]) -> dict[UUID, AttachedPhoto]:
    """질문마다 붙인 사진. 내용은 물었을 때의 것이고, 지웠는지와 사진이 남아 있는지는 지금 것이다."""
    attached = [message for message in messages if message.photo_check_id]
    if not attached:
        return {}
    images = dict((await db.execute(select(AiHealthCheck.id, AiHealthCheck.image_url).where(
        AiHealthCheck.id.in_([message.photo_check_id for message in attached])))).tuples().all())
    return {
        message.id: AttachedPhoto.model_validate(
            message.metadata_["photo"] | {"image_url": images[message.photo_check_id]})
        if message.photo_check_id in images and message.metadata_
        else AttachedPhoto(check_id=message.photo_check_id, deleted=True)
        for message in attached
    }


async def _earlier(db: AsyncSession, session_id: UUID) -> list[Earlier]:
    """여기서 답한 최근 질문과 답, 오래된 순.

    출시된 앱에서 받은 답은 넣지 않는다. 검토 전에 쓰지 않는 표현이 들어 있고, 앱이 저장한 글이라
    앵박사가 정말 한 말인지 알 수 없다.
    """
    answers = (await db.scalars(
        select(AiChatMessage).where(AiChatMessage.session_id == session_id, AiChatMessage.reply_to_id.is_not(None))
        .order_by(AiChatMessage.created_at.desc()).limit(_EARLIER_QUESTIONS)
    )).all()
    questions = {q.id: q for q in await db.scalars(
        select(AiChatMessage).where(AiChatMessage.id.in_([a.reply_to_id for a in answers])))}
    photos = {id: photo for id, photo in (await _photos(db, list(questions.values()))).items() if not photo.deleted}
    return [Earlier(questions[a.reply_to_id].content, photos.get(a.reply_to_id), a.content) for a in reversed(answers)]


async def _save(user_id, session_id, question_id, written, details, elapsed_ms) -> AskResponse:
    async with async_session_factory() as db:
        if not await _touch(db, session_id):
            raise HTTPException(status.HTTP_404_NOT_FOUND, "Chat session not found")
        answer = AiChatMessage(
            session_id=session_id, role="assistant", content=written.content, reply_to_id=question_id,
            metadata_=details)
        db.add(answer)
        tokens = [n for n in (written.prompt_tokens, written.completion_tokens) if n is not None]
        await quota_service.complete_question(
            db, question_id, response_length=len(written.content), elapsed_ms=elapsed_ms,
            tokens=sum(tokens) if tokens else None)
        await db.flush()
        response = await _answered(
            db, await chat_service.get_session_by_id(db, session_id, user_id),
            await db.get_one(AiChatMessage, question_id), answer)
        await db.commit()
        return response


async def _release(question_id: UUID) -> None:
    async with async_session_factory() as db:
        await quota_service.release_question(db, question_id)
        await db.commit()


# ── 읽기 ──────────────────────────────────────────────────────────────

async def list_conversations(db: AsyncSession, user_id: UUID, limit: int) -> list[ConversationSummary]:
    """최근 순. 출시된 앱에서 한 대화도 함께 온다."""
    sessions = list(await db.scalars(
        select(AiChatSession).where(AiChatSession.user_id == user_id)
        .order_by(AiChatSession.last_message_at.desc()).limit(limit)))
    birds = await _birds_of(db, sessions)
    return [_summary(session, birds[session.id]) for session in sessions]


async def get_conversation(db: AsyncSession, user_id: UUID, conversation_id: UUID) -> Conversation:
    session = await chat_service.get_session_by_id(db, conversation_id, user_id)
    newest = await db.scalars(
        select(AiChatMessage).where(AiChatMessage.session_id == session.id)
        .order_by(AiChatMessage.created_at.desc()).limit(_MESSAGES))
    messages = list(reversed(newest.all()))
    birds = (await _birds_of(db, [session]))[session.id]
    return Conversation(
        **_summary(session, birds).model_dump(), messages=await _shown(db, user_id, messages))


async def _shown(db: AsyncSession, user_id: UUID, messages: list[AiChatMessage]) -> list[ConversationMessage]:
    """답을 그 질문 바로 뒤에 둔다. 다시 물어 늦게 온 답은 저장된 순서가 다를 수 있다."""
    replies = {m.reply_to_id: m for m in messages if m.reply_to_id}
    questions = {m.id for m in messages if m.role == "user"}
    waiting = await quota_service.questions_in_progress(db, [id for id in questions if id not in replies])
    photos = await _photos(db, messages)
    judging = Feature.JUDGMENT_CARD in await enabled_features(db, user_id)
    shown = []
    for i, message in enumerate(messages):
        if message.reply_to_id in questions:
            continue
        if message.role != "user":
            shown.append(_message(message))
            continue
        reply = replies.get(message.id)
        # 출시된 앱에서 한 대화는 바로 뒤에 저장된 답으로 안다.
        followed = i + 1 < len(messages) and messages[i + 1].role == "assistant" and not messages[i + 1].reply_to_id
        state = "answered" if reply or followed else "answering" if message.id in waiting else "unanswered"
        shown.append(_message(message, state, photo=photos.get(message.id)))
        if reply:
            shown.append(_message(reply, judging=judging))
    return shown


async def _birds_of(db: AsyncSession, sessions: list[AiChatSession]) -> dict[UUID, list[ConversationBird]]:
    """대화마다 연결한 새. 이름은 지금 이름이고, 지운 새는 대화할 때의 이름이다."""
    birds: dict[UUID, list[ConversationBird]] = {session.id: [] for session in sessions}
    linked = await db.execute(
        select(AiChatSessionBird, Pet.name).outerjoin(Pet, Pet.id == AiChatSessionBird.pet_id)
        .where(AiChatSessionBird.session_id.in_(birds)).order_by(AiChatSessionBird.position))
    for bird, name in linked:
        birds[bird.session_id].append(ConversationBird(id=bird.pet_id, name=name or bird.name))
    # 출시된 앱에서 한 대화.
    names = dict((await db.execute(
        select(Pet.id, Pet.name).where(Pet.id.in_([s.pet_id for s in sessions if s.pet_id])))).tuples().all())
    for session in sessions:
        if not birds[session.id] and session.pet_id in names:
            birds[session.id] = [ConversationBird(id=session.pet_id, name=names[session.pet_id])]
    return birds


async def _answered(
    db: AsyncSession, session: AiChatSession, question: AiChatMessage, answer: AiChatMessage,
) -> AskResponse:
    return AskResponse(
        outcome="answered",
        conversation=_summary(session, (await _birds_of(db, [session]))[session.id]),
        question=_message(question, "answered", photo=(await _photos(db, [question])).get(question.id)),
        answer=_message(answer, judging=Feature.JUDGMENT_CARD in await enabled_features(db, session.user_id)),
    )


def _summary(session: AiChatSession, birds: list[ConversationBird]) -> ConversationSummary:
    return ConversationSummary(
        id=session.id, title=session.title, birds=birds, started_at=session.started_at,
        last_message_at=session.last_message_at, message_count=session.message_count)


def _message(
    message: AiChatMessage, state: str | None = None, *, photo: AttachedPhoto | None = None, judging: bool = False,
) -> ConversationMessage:
    """[judging]은 판단 카드가 지금 켜져 있는지. 꺼져 있으면 켜져 있을 때 저장한 것도 보내지 않는다."""
    # metadata는 출시된 앱도 보낼 수 있다. 서버가 쓴 답의 것만 믿는다.
    details = (message.metadata_ or {}) if message.reply_to_id else {}
    return ConversationMessage(
        id=message.id, role=message.role, content=message.content, created_at=message.created_at, state=state,
        photo=photo, about_date=message.about_date,
        answer=details.get("answer"), records=details.get("records"), basis=details.get("basis"),
        suggest_photo=details.get("suggest_photo", False),
        judgment=judgment_signs.card(**details["judgment"]) if judging and details.get("judgment") else None)
