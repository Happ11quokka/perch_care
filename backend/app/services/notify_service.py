"""알림 만들기와 푸시 보내기.

`notify`는 앱 안 알림과 보낼 푸시를 원래 동작과 같은 트랜잭션에 저장만 한다. 원래 동작이 취소되면
알림도 없고, 푸시는 저장이 끝난 뒤 `deliver_pending`이 따로 보내므로 요청을 늦추거나 실패시키지 않는다.
"""
import asyncio
import logging
from collections import defaultdict
from collections.abc import Collection, Mapping
from datetime import datetime, timedelta, timezone
from enum import Enum
from uuid import UUID, uuid4
from zoneinfo import ZoneInfo

from sqlalchemy import delete, func, insert, or_, select, update
from sqlalchemy.dialects.postgresql import insert as pg_insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import async_session_factory
from app.models.device_token import DeviceToken
from app.models.notification import Notification
from app.models.notification_settings import NotificationSettings
from app.models.push_outbox import PushOutbox
from app.models.user import User
from app.services import push_service
from app.services.notification_settings_service import DEFAULT_LANGUAGE, DEFAULTS, get_language, language_of_user

logger = logging.getLogger(__name__)

# 서버가 멈췄다 켜졌을 때 이보다 오래된 푸시는 보내지 않는다. 앱 안 알림은 남아 있다.
PUSH_EXPIRES_AFTER = timedelta(hours=1)
KEEP_SENT_FOR = timedelta(days=30)
# 받는 사람의 현지 시각으로 이 사이에는 다른 사용자가 보낸 푸시로 휴대폰을 울리지 않는다.
NIGHT_STARTS, NIGHT_ENDS = 22, 8
_BATCH = 100
_PARALLEL_SENDS = 8


class NotificationKind(str, Enum):
    """사용자가 켜고 끄는 종류. 값은 `notification_settings`의 칸 이름이다."""

    RECORD_REMINDER = "record_reminder"
    WEEKLY_SUMMARY = "weekly_summary"
    FRIEND_NEWS = "friend_news"
    TOGETHER_STREAK = "together_streak"
    ANSWER_ARRIVED = "answer_arrived"
    MARKETING = "marketing"  # 기본이 꺼짐이라 동의한 사람에게만 간다


def _now() -> datetime:
    return datetime.now(timezone.utc)


def _is_night(zone: str | None) -> bool:
    """시간대를 모르면 밤인지 알 수 없으므로 보낸다."""
    if zone is None:
        return False
    hour = _now().astimezone(ZoneInfo(zone)).hour
    return hour >= NIGHT_STARTS or hour < NIGHT_ENDS


async def notify(
    db: AsyncSession,
    user_ids: Collection[UUID],
    kind: NotificationKind | None,
    texts: Mapping[str, Mapping[str, str]],
    *,
    type: str,
    data: Mapping[str, str] | None = None,
    pet_id: UUID | None = None,
    actor_id: UUID | None = None,
    once: str | None = None,
    quiet_at_night: bool = False,
) -> set[UUID]:
    """이 종류를 켜 둔 사용자에게 알림을 저장하고, 저장된 사용자를 돌려준다. commit은 부른 쪽이 한다.

    kind:  알림 설정의 종류. None이면 알림 설정에 없는 종류라 부른 쪽이 켜고 끔을 확인한다.
    texts: {"ko": {"title", "body"}, "en": ..., "zh": ...}
    type:  앱 안 알림의 종류(30자). 푸시의 data["type"]도 따로 주지 않으면 이 값이다.
    data:  누르면 열 화면에 필요한 값. 푸시와 앱 안 알림에 똑같이 담긴다.
    actor_id: 알림을 일으킨 다른 사용자. data["actor_id"]로도 담기고, 탈퇴하면 앱 안 알림이 지워진다.
    once:  같은 사용자·종류에 같은 값이면 한 번만 저장한다(예: 날짜). 겹쳐 실행돼도 지켜진다.
    quiet_at_night: 받는 사람이 밤이면 푸시 없이 앱 안 알림만 남긴다.
    실패해도 예외를 내지 않는다. 부른 쪽의 저장은 그대로 남는다.
    """
    try:
        async with db.begin_nested():
            wanted = [] if kind is None else [
                func.coalesce(getattr(NotificationSettings, kind.value), DEFAULTS[kind.value])
            ]
            recipients = (await db.execute(
                select(User.id, language_of_user(), User.timezone)
                .outerjoin(NotificationSettings, NotificationSettings.user_id == User.id)
                .where(User.id.in_(user_ids), *wanted)
            )).all()
            if not recipients:
                return set()

            opens = {"type": type, **({"actor_id": str(actor_id)} if actor_id else {}), **(data or {})}
            push = {
                "once_key": f"{kind.value if kind else type}:{once}" if once else None,
                "texts": {language: dict(text) for language, text in texts.items()},
            }
            # 푸시를 누르면 앱이 같은 앱 안 알림을 읽음으로 바꿀 수 있게 id를 함께 보낸다.
            ids = {user_id: uuid4() for user_id, _, _ in recipients}
            saved = set((await db.scalars(
                pg_insert(PushOutbox)
                .on_conflict_do_nothing(index_elements=[PushOutbox.user_id, PushOutbox.once_key])
                .returning(PushOutbox.user_id),
                [{"user_id": user_id, **push, "data": {**opens, "notification_id": str(ids[user_id])},
                  "taken_at": _now() if quiet_at_night and _is_night(zone) else None}
                 for user_id, _, zone in recipients],
            )).all())
            inbox = [
                {"id": ids[user_id], "user_id": user_id, "pet_id": pet_id, "actor_id": actor_id,
                 "type": type, "data": opens,
                 "title": texts[language]["title"], "message": texts[language]["body"]}
                for user_id, language, _ in recipients if user_id in saved
            ]
            if inbox:
                await db.execute(insert(Notification), inbox)
            return saved
    except Exception:
        logger.exception("Failed to save %s notification", type)
        return set()


def _caused_by(user_id: UUID, type: str, actor_id: UUID):
    return (Notification.user_id == user_id, Notification.type == type, Notification.actor_id == actor_id)


async def forget(db: AsyncSession, user_id: UUID, type: str, *, actor_id: UUID) -> None:
    """답이 끝나 더 볼 일이 없는 알림을 [user_id]의 알림함에서 지운다. commit은 부른 쪽이 한다."""
    await db.execute(delete(Notification).where(*_caused_by(user_id, type, actor_id)))


async def forget_between(db: AsyncSession, one: UUID, other: UUID) -> None:
    """두 사람이 서로에게 일으킨 알림을 모두 지운다. commit은 부른 쪽이 한다."""
    n = Notification
    await db.execute(delete(n).where(or_(
        (n.user_id == one) & (n.actor_id == other), (n.user_id == other) & (n.actor_id == one))))


async def rewrite(
    db: AsyncSession, user_id: UUID, type: str, *, actor_id: UUID,
    new_type: str, texts: Mapping[str, Mapping[str, str]],
) -> None:
    """답한 알림을 결과로 바꾸고 읽음으로 둔다. 알림이 없으면 만들지 않는다. commit은 부른 쪽이 한다."""
    text = texts[await get_language(db, user_id)]
    await db.execute(
        update(Notification).where(*_caused_by(user_id, type, actor_id)).values(
            type=new_type, title=text["title"], message=text["body"], is_read=True,
            data={"type": new_type, "actor_id": str(actor_id)},
        )
    )


async def deliver_pending() -> None:
    """저장된 푸시를 보낸다. 여러 곳에서 동시에 돌아도 한 건은 한 번만 꺼낸다."""
    if not push_service.is_configured():
        # 꺼내면 보내지 못하고 사라진다. 보낼 수 있는 프로세스가 가져가도록 둔다.
        return
    while await _deliver_batch():
        pass


async def _deliver_batch() -> int:
    now = datetime.now(timezone.utc)
    async with async_session_factory() as db:
        batch = list((await db.scalars(
            select(PushOutbox)
            .where(PushOutbox.taken_at.is_(None))
            .order_by(PushOutbox.created_at)
            .limit(_BATCH)
            .with_for_update(skip_locked=True)
        )).all())
        for push in batch:
            push.taken_at = now
        await db.commit()

        fresh = [push for push in batch if now - push.created_at < PUSH_EXPIRES_AFTER]
        devices: dict[UUID, list[tuple[str, str]]] = defaultdict(list)
        for user_id, token, language in await db.execute(
            select(DeviceToken.user_id, DeviceToken.token, func.coalesce(User.language, DeviceToken.language))
            .join(User, User.id == DeviceToken.user_id)
            .where(DeviceToken.user_id.in_({push.user_id for push in fresh}))
        ):
            devices[user_id].append((token, language))
        await db.commit()  # 보내는 동안 DB 연결을 잡고 있지 않는다

        limit = asyncio.Semaphore(_PARALLEL_SENDS)

        async def send(push: PushOutbox, language: str, tokens: list[str]) -> list[str]:
            text = push.texts.get(language) or push.texts[DEFAULT_LANGUAGE]
            async with limit:
                try:
                    _, _, expired = await asyncio.to_thread(
                        push_service.send_push_notifications_batch,
                        tokens, text["title"], text["body"], push.data,
                    )
                    return expired
                except Exception:
                    logger.exception("Failed to send push %s", push.id)
                    return []

        sends = []
        for push in fresh:
            by_language: dict[str, list[str]] = defaultdict(list)
            for token, language in devices[push.user_id]:
                by_language[language].append(token)
            sends += [send(push, language, tokens) for language, tokens in by_language.items()]
        expired = {token for tokens in await asyncio.gather(*sends) for token in tokens}

        if expired:
            await db.execute(delete(DeviceToken).where(DeviceToken.token.in_(expired)))
            await db.commit()
        if batch:
            logger.info("Push: taken %d, sent to %d targets, removed %d expired tokens",
                        len(batch), len(sends), len(expired))
        return len(batch)


async def purge_old_pushes() -> None:
    async with async_session_factory() as db:
        await db.execute(delete(PushOutbox).where(PushOutbox.created_at < datetime.now(timezone.utc) - KEEP_SENT_FOR))
        await db.commit()
