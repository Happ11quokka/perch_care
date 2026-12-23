"""친구: 코드, 요청, 수락·거절·차단, 끊기, 함께 연속 기록, 콕 찌르기와 응원, 친구에게 보이는 것.

두 사람의 관계를 바꾸는 일은 `_lock_pair`로 한 줄로 세운다. 동시에 서로 요청해도 친구 하나가 된다.

보낸 사람은 거절당했는지 알 수 없다. 요청은 답과 관계없이 30일 동안 "보냄"이고 그 뒤에는 다시
보낼 수 있다. 거절이나 차단에 따라 응답이 달라지게 바꾸지 않는다. 함께 연속 기록의 요청도 같다(7일).
"""
import logging
import re
import secrets
import unicodedata
from datetime import date, datetime, timedelta, timezone
from uuid import UUID

from fastapi import HTTPException, status
from sqlalchemy import case, delete, exists, func, or_, select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.limiter import KeyLimit
from app.models.friend import FriendBlock, FriendCode, FriendNudge, FriendRequest, Friendship
from app.models.pet import Pet
from app.models.user import User
from app.schemas.friend import (
    BlockedUserResponse, FriendRequestResponse, FriendResponse, FriendSearchResponse, FriendSharingUpdate,
    FriendsResponse,
)
from app.services import health_state_service, notify_service, streak_service
from app.services.notify_service import NotificationKind
from app.utils.display_name import display_name

logger = logging.getLogger(__name__)

CODE_PREFIX = "PERCH-"
CODE_ALPHABET = "23456789ABCDEFGHJKMNPQRSTUVWXYZ"  # 0과 O, 1과 I와 L을 뺐다. 쉼터 일련번호와 같다
CODE_LENGTH = 4

# 코드는 92만 개뿐이라 마구 넣어 보면 남의 코드가 나온다. 찾기와 요청을 함께 센다.
_guesses_by_user = KeyLimit("friend-code-user", "10/minute;50/day")
_guesses_by_address = KeyLimit("friend-code-address", "30/minute;300/day")
_code_changes = KeyLimit("friend-code-change", "5/day")

# 같은 사람에게 다시 요청할 수 있을 때까지. 거절한 사람을 자주 귀찮게 하지 않는다.
RESEND_AFTER = timedelta(days=30)
ASK_TOGETHER_AGAIN_AFTER = timedelta(days=7)
# 목록을 볼 때마다 친구마다 연속 기록과 상태를 계산한다.
MAX_FRIENDS = 50
MAX_REQUESTS_SHOWN = 50
# 마지막 체중이 이보다 오래된 새는 지금 어떤지 말할 수 없다.
STATE_FRESH_FOR = timedelta(days=7)

REQUEST, ACCEPTED = "friend_request", "friend_accepted"
TOGETHER_REQUEST, TOGETHER_STARTED = "together_request", "together_started"
_NAME_IN_NOTIFICATION = 20


def _now() -> datetime:
    return datetime.now(timezone.utc)


def _not_found() -> HTTPException:
    return HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Not found")


# ── 코드 ─────────────────────────────────────────────────────────────

def _new_code() -> str:
    return "".join(secrets.choice(CODE_ALPHABET) for _ in range(CODE_LENGTH))


def _parse_code(text: str) -> str:
    """"perch 7k2q", "7K2Q"처럼 적어도 같은 코드로 읽는다."""
    letters = re.sub(r"[^0-9A-Z]", "", unicodedata.normalize("NFKC", text).upper())
    return letters.removeprefix("PERCH")


async def get_code(db: AsyncSession, user_id: UUID) -> str:
    """내 코드. 없으면 만든다. 동시에 불러도 코드는 하나다."""
    for _ in range(20):
        code = await db.scalar(select(FriendCode.code).where(FriendCode.user_id == user_id))
        if code:
            return CODE_PREFIX + code
        # 같은 코드가 이미 있거나 다른 요청이 먼저 만들었으면 넣지 않고 다시 본다.
        await db.execute(insert(FriendCode).values(user_id=user_id, code=_new_code()).on_conflict_do_nothing())
    raise RuntimeError("No unused friend code found")


async def replace_code(db: AsyncSession, user_id: UUID) -> str:
    """새 코드로 바꾼다. 옛 코드로는 바로 찾을 수 없다. 친구와 요청은 그대로다."""
    _code_changes.hit(str(user_id))
    for _ in range(20):
        code = _new_code()
        try:
            async with db.begin_nested():
                await db.execute(
                    insert(FriendCode).values(user_id=user_id, code=code)
                    .on_conflict_do_update(index_elements=[FriendCode.user_id],
                                           set_={"code": code, "created_at": _now()})
                )
            return CODE_PREFIX + code
        except IntegrityError:
            continue  # 다른 사람이 쓰는 코드
    raise RuntimeError("No unused friend code found")


async def _find_by_code(db: AsyncSession, me: User, text: str, address: str) -> User:
    """없는 코드, 탈퇴한 사람, 나를 막은 사람, 내가 막은 사람은 모두 같은 404다."""
    _guesses_by_address.hit(address)
    _guesses_by_user.hit(str(me.id))
    found = await db.scalar(
        select(User).join(FriendCode, FriendCode.user_id == User.id).where(FriendCode.code == _parse_code(text))
    )
    if found is None or await _is_blocked(db, me.id, found.id):
        raise _not_found()
    return found


def _name_for_strangers(user: User, limit: int = 50) -> str | None:
    """출시된 앱에서 소셜로 가입하면 닉네임이 이메일 앞부분이다. 친구가 아닌 사람에게는 숨긴다."""
    local_part = user.email.split("@")[0].strip().lower()
    return None if (user.nickname or "").strip().lower() == local_part else display_name(user.nickname, limit)


async def search(db: AsyncSession, me: User, text: str, address: str) -> FriendSearchResponse:
    found = await _find_by_code(db, me, text, address)
    name = _name_for_strangers(found)
    if found.id == me.id:
        return FriendSearchResponse(name=display_name(me.nickname), relation="self")
    if await _friendship(db, me.id, found.id):
        return FriendSearchResponse(name=display_name(found.nickname), relation="friend")
    received = await _request(db, sender=found.id, receiver=me.id)
    if received and received.declined_at is None:
        return FriendSearchResponse(name=name, relation="received", request_id=received.id)
    sent = await _request(db, sender=me.id, receiver=found.id)
    return FriendSearchResponse(name=name, relation="requested" if sent and _is_recent(sent) else "none")


# ── 두 사람의 관계 ──────────────────────────────────────────────────────

async def _lock_pair(db: AsyncSession, one: UUID, other: UUID) -> None:
    pair = "friends:" + ":".join(sorted((str(one), str(other))))
    await db.execute(select(func.pg_advisory_xact_lock(func.hashtextextended(pair, 0))))


async def _is_blocked(db: AsyncSession, one: UUID, other: UUID) -> bool:
    """둘 중 누가 막았든."""
    b = FriendBlock
    return await db.scalar(select(exists().where(or_(
        (b.user_id == one) & (b.blocked_id == other),
        (b.user_id == other) & (b.blocked_id == one),
    ))))


async def _friendship(db: AsyncSession, one: UUID, other: UUID) -> Friendship | None:
    first, second = sorted((one, other))
    return await db.scalar(
        select(Friendship)
        .where(Friendship.user_a_id == first, Friendship.user_b_id == second)
        .execution_options(populate_existing=True)
    )


async def _request(db: AsyncSession, *, sender: UUID, receiver: UUID) -> FriendRequest | None:
    return await db.scalar(
        select(FriendRequest)
        .where(FriendRequest.sender_id == sender, FriendRequest.receiver_id == receiver)
        .execution_options(populate_existing=True)
    )


def _is_recent(request: FriendRequest) -> bool:
    return _now() - request.sent_at < RESEND_AFTER


async def _save(db: AsyncSession) -> None:
    try:
        await db.flush()
    except IntegrityError:
        raise _not_found()  # 그 사이에 상대가 탈퇴했다


async def send_request(db: AsyncSession, me: User, text: str, address: str) -> str:
    """요청을 보낸다. 상대가 먼저 보냈으면 바로 친구가 된다. 결과는 보낸 사람에게 보일 관계다."""
    other = await _find_by_code(db, me, text, address)
    if other.id == me.id:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="This is your own code")
    await _lock_pair(db, me.id, other.id)
    if await _is_blocked(db, me.id, other.id):
        raise _not_found()
    if await _friendship(db, me.id, other.id):
        return "friend"

    # 내가 거절했어도 상대에게는 아직 "보냄"이다. 마음을 바꿔 요청하면 서로 원한 것이다.
    received = await _request(db, sender=other.id, receiver=me.id)
    if received and (received.declined_at is None or _is_recent(received)):
        await _befriend(db, me, other)
        return "friend"

    sent = await _request(db, sender=me.id, receiver=other.id)
    if sent and _is_recent(sent):
        return "requested"
    if sent is None:
        sent = FriendRequest(sender_id=me.id, receiver_id=other.id)
        db.add(sent)
    sent.sent_at, sent.declined_at = _now(), None
    await _save(db)
    await notify_service.forget(db, other.id, REQUEST, actor_id=me.id)
    await _tell(db, me, other, NotificationKind.FRIEND_NEWS, REQUEST, _request_texts(me), request_id=str(sent.id))
    return "requested"


async def _open_request(db: AsyncSession, me: User, request_id: UUID) -> User:
    """내가 받은, 아직 답하지 않은 요청을 보낸 사람. 두 사람을 잠근 채로 돌려준다."""
    open_request = select(FriendRequest.sender_id).where(
        FriendRequest.id == request_id, FriendRequest.receiver_id == me.id, FriendRequest.declined_at.is_(None))
    sender_id = await db.scalar(open_request)
    if sender_id is None:
        raise _not_found()
    await _lock_pair(db, me.id, sender_id)
    if await db.scalar(open_request) is None:
        raise _not_found()  # 기다리는 동안 다른 화면이나 상대가 먼저 끝냈다
    sender = await db.scalar(select(User).where(User.id == sender_id))
    if sender is None:
        raise _not_found()
    return sender


async def accept(db: AsyncSession, me: User, request_id: UUID) -> FriendResponse:
    sender = await _open_request(db, me, request_id)
    return await _describe(db, me, sender, await _befriend(db, me, sender))


async def decline(db: AsyncSession, me: User, request_id: UUID) -> None:
    sender = await _open_request(db, me, request_id)
    await _close_received(db, me, sender)


async def block(db: AsyncSession, me: User, request_id: UUID) -> None:
    """거절하고, 앞으로 이 사람과 서로 찾거나 요청할 수 없게 한다."""
    sender = await _open_request(db, me, request_id)
    await _add_block(db, me, sender)
    await _close_received(db, me, sender)
    await db.execute(delete(FriendRequest).where(
        FriendRequest.sender_id == me.id, FriendRequest.receiver_id == sender.id))
    await notify_service.forget(db, sender.id, REQUEST, actor_id=me.id)


async def _add_block(db: AsyncSession, me: User, other: User) -> None:
    await db.execute(insert(FriendBlock).values(user_id=me.id, blocked_id=other.id).on_conflict_do_nothing())


async def unblock(db: AsyncSession, me: User, blocked_id: UUID) -> None:
    await db.execute(delete(FriendBlock).where(FriendBlock.user_id == me.id, FriendBlock.blocked_id == blocked_id))


async def _close_received(db: AsyncSession, me: User, sender: User) -> None:
    request = await _request(db, sender=sender.id, receiver=me.id)
    request.declined_at = _now()
    await notify_service.forget(db, me.id, REQUEST, actor_id=sender.id)


async def _befriend(db: AsyncSession, me: User, other: User) -> Friendship:
    """방금 답한 [me]와 먼저 요청한 [other]를 친구로 만든다."""
    for user in (me, other):
        if len(await _friendships(db, user.id)) >= MAX_FRIENDS:
            raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Friend limit reached")
    first, second = sorted((me.id, other.id))
    friendship = Friendship(user_a_id=first, user_b_id=second)
    db.add(friendship)
    # 탈퇴와 겹칠 때 서로 기다리지 않도록 사용자를 가리키는 줄부터 넣는다.
    await _save(db)
    for sender, receiver in ((me, other), (other, me)):
        await db.execute(delete(FriendRequest).where(
            FriendRequest.sender_id == sender.id, FriendRequest.receiver_id == receiver.id))
    await notify_service.forget(db, other.id, REQUEST, actor_id=me.id)
    await notify_service.rewrite(
        db, me.id, REQUEST, actor_id=other.id, new_type=ACCEPTED, texts=_accepted_texts(other))
    await _tell(db, me, other, NotificationKind.FRIEND_NEWS, ACCEPTED, _accepted_texts(me))
    return friendship


async def _tell(
    db: AsyncSession, me: User, other: User, kind: NotificationKind, type: str, texts: dict, **data: str,
) -> None:
    await notify_service.notify(
        db, [other.id], kind, texts, type=type, actor_id=me.id, data=data, quiet_at_night=True)


# ── 친구에게 보일 것 ───────────────────────────────────────────────────

async def change_sharing(db: AsyncSession, me: User, change: FriendSharingUpdate) -> User:
    if change.state is not None:
        me.shares_state = change.state
    if change.recorded_today is not None:
        me.shares_recorded_today = change.recorded_today
    await db.flush()
    return me


# ── 친구 한 사람 ───────────────────────────────────────────────────────

async def _lock_friend(db: AsyncSession, me: User, friend_id: UUID) -> tuple[User, Friendship]:
    """친구와 그 관계. 두 사람을 잠근 채로 돌려준다. 친구가 아니면 까닭과 관계없이 404다."""
    await _lock_pair(db, me.id, friend_id)
    friendship = await _friendship(db, me.id, friend_id)
    # 끝날 때까지 친구가 탈퇴하지 못하게 잡아 둔다.
    friend = friendship and await db.scalar(
        select(User).where(User.id == friend_id).with_for_update(read=True, key_share=True))
    if friend is None:
        raise _not_found()
    return friend, friendship


async def unfriend(db: AsyncSession, me: User, friend_id: UUID) -> User:
    """끊는다. 함께 연속 기록도 끝나고, 서로에게서 온 알림도 지운다. 상대에게는 알리지 않는다."""
    friend, friendship = await _lock_friend(db, me, friend_id)
    await db.delete(friendship)
    await notify_service.forget_between(db, me.id, friend.id)
    return friend


async def block_friend(db: AsyncSession, me: User, friend_id: UUID) -> None:
    await _add_block(db, me, await unfriend(db, me, friend_id))


def _together(friendship: Friendship, me_id: UUID) -> str:
    """[me_id]에게 보이는 함께 연속 기록. 내 요청은 거절당해도 "requested"다."""
    if friendship.together_since:
        return "on"
    if friendship.together_asked_by is None:
        return "none"
    if friendship.together_asked_by == me_id:
        return "requested" if _now() - friendship.together_asked_at < ASK_TOGETHER_AGAIN_AFTER else "none"
    return "none" if friendship.together_declined else "received"


async def start_together(db: AsyncSession, me: User, friend_id: UUID) -> FriendResponse:
    friend, friendship = await _lock_friend(db, me, friend_id)
    relation = _together(friendship, me.id)
    if relation == "received" or (relation == "none" and _together(friendship, friend.id) == "requested"):
        # 친구에게는 아직 "요청 보냄"이므로, 전에 거절했어도 이제 서로 원한 것이다.
        # 두 사람에게 모두 온 날부터 센다. 그 전에 함께 기록한 날은 넣지 않는다.
        friendship.together_since = max([(await streak_service.for_friend(db, user)).today for user in (me, friend)])
        friendship.together_asked_by = friendship.together_asked_at = None
        await notify_service.forget(db, friend.id, TOGETHER_REQUEST, actor_id=me.id)
        await notify_service.rewrite(db, me.id, TOGETHER_REQUEST, actor_id=friend.id,
                                     new_type=TOGETHER_STARTED, texts=_together_started_texts(friend))
        await _tell(db, me, friend, NotificationKind.TOGETHER_STREAK, TOGETHER_STARTED, _together_started_texts(me))
    elif relation == "none":
        friendship.together_asked_by, friendship.together_asked_at = me.id, _now()
        friendship.together_declined = False
        await notify_service.forget(db, friend.id, TOGETHER_REQUEST, actor_id=me.id)
        await _tell(db, me, friend, NotificationKind.TOGETHER_STREAK, TOGETHER_REQUEST, _together_request_texts(me))
    await db.flush()
    return await _describe(db, me, friend, friendship)


async def decline_together(db: AsyncSession, me: User, friend_id: UUID) -> FriendResponse:
    """거절한다. 답할 요청이 없으면 지금 상태만 돌려준다."""
    friend, friendship = await _lock_friend(db, me, friend_id)
    if _together(friendship, me.id) == "received":
        friendship.together_declined = True
        await notify_service.forget(db, me.id, TOGETHER_REQUEST, actor_id=friend.id)
        await db.flush()
    return await _describe(db, me, friend, friendship)


async def nudge(db: AsyncSession, me: User, friend_id: UUID, kind: str) -> FriendResponse:
    """콕 찌르기(poke)나 응원(cheer). 각각 받는 사람의 하루에 한 번이다."""
    friend, friendship = await _lock_friend(db, me, friend_id)
    now = await streak_service.for_friend(db, friend)
    if kind == "poke" and now.recorded_today is None:
        # 이미 기록한 친구만 거절하면 눌러 보고 알 수 있으므로 언제나 거절한다.
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Not shared")
    if kind == "poke" and now.recorded_today:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Already recorded today")
    n = FriendNudge
    sent = await db.scalar(
        insert(n).values(sender_id=me.id, receiver_id=friend.id, kind=kind, day=now.today)
        # 서쪽으로 옮겨 가 날짜가 되돌아가도 다시 보내지 못한다.
        .on_conflict_do_update(index_elements=[n.sender_id, n.receiver_id, n.kind],
                               set_={"day": now.today}, where=n.day < now.today)
        .returning(n.day)
    )
    if sent is None:
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="Already sent today")
    await _tell(db, me, friend, NotificationKind.FRIEND_NEWS, f"friend_{kind}", _nudge_texts(kind, me))
    return await _describe(db, me, friend, friendship)


# ── 보여 주기 ─────────────────────────────────────────────────────────

async def _friendships(db: AsyncSession, user_id: UUID) -> list[tuple[User, Friendship]]:
    f = Friendship
    friend_id = case((f.user_a_id == user_id, f.user_b_id), else_=f.user_a_id)
    rows = await db.execute(
        select(User, f).join(User, User.id == friend_id)
        .where(or_(f.user_a_id == user_id, f.user_b_id == user_id))
        .order_by(f.created_at)
    )
    return [(friend, friendship) for friend, friendship in rows]


async def overview(db: AsyncSession, me: User) -> FriendsResponse:
    requests = await db.execute(
        select(FriendRequest.id, User)
        .join(User, User.id == FriendRequest.sender_id)
        .where(FriendRequest.receiver_id == me.id, FriendRequest.declined_at.is_(None))
        .order_by(FriendRequest.sent_at.desc())
        .limit(MAX_REQUESTS_SHOWN)
    )
    blocked = await db.execute(
        select(User.id, User.nickname)
        .join(FriendBlock, FriendBlock.blocked_id == User.id)
        .where(FriendBlock.user_id == me.id)
        .order_by(FriendBlock.created_at.desc())
    )
    return FriendsResponse(
        requests=[FriendRequestResponse(id=id, name=_name_for_strangers(sender)) for id, sender in requests],
        blocked=[BlockedUserResponse(id=id, name=display_name(name)) for id, name in blocked],
        friends=[await _describe(db, me, *friend) for friend in await _friendships(db, me.id)],
    )


async def _describe(db: AsyncSession, me: User, friend: User, friendship: Friendship) -> FriendResponse:
    """친구에게 보이는 전부. 연속 기록과 상태의 "오늘"은 그 친구의 시간대다."""
    now = await streak_service.for_friend(db, friend)
    since = friendship.together_since
    nudged = dict((await db.execute(
        select(FriendNudge.kind, FriendNudge.day)
        .where(FriendNudge.sender_id == me.id, FriendNudge.receiver_id == friend.id))).tuples().all())
    return FriendResponse(
        id=friend.id,
        name=display_name(friend.nickname),
        streak=now.current,
        state=await _state(db, friend, now) if friend.shares_state else None,
        recorded_today=now.recorded_today,
        together=_together(friendship, me.id),
        together_days=since and streak_service.count_together(
            await streak_service.get_days(db, me), await streak_service.get_days(db, friend), since) or 0,
        **{name: kind in nudged and nudged[kind] >= now.today for name, kind in (("poked", "poke"), ("cheered", "cheer"))},
    )


async def _state(db: AsyncSession, friend: User, now: streak_service.ForFriend) -> str | None:
    """상태를 계산하지 못한 친구가 있어도 목록은 보인다."""
    # 오늘 기록하면 상태가 바뀔 수 있다. 그것을 공유하지 않는 친구는 어제까지의 상태를 보인다.
    until = now.today - timedelta(days=1) if now.recorded_today is None else None
    try:
        async with db.begin_nested():
            return await _state_of_birds(db, friend.id, until)
    except Exception:
        logger.exception("Could not read the state of a friend's birds")
        return None


async def _state_of_birds(db: AsyncSession, user_id: UUID, until: date | None) -> str | None:
    """한 마리라도 달라졌으면 changed. 어느 새인지, 왜인지는 알려 주지 않는다.

    주인에게 "한 번 더 재볼까요?"라고 묻는 중이면 아직 정해지지 않았으므로 말하지 않는다.
    """
    messages = set()
    for pet_id in await db.scalars(select(Pet.id).where(Pet.user_id == user_id)):
        health = await health_state_service.get_health_state(db, pet_id, until)
        weighed = health.last_weight_date
        if health.no_energy or (weighed and health.as_of - weighed <= STATE_FRESH_FOR):
            messages.add(health.message)
    if "changed" in messages:
        return "changed"
    return "stable" if "stable" in messages and "reweigh" not in messages else None


# ── 알림 문구 ─────────────────────────────────────────────────────────

def _request_texts(sender: User) -> dict[str, dict[str, str]]:
    name = _name_for_strangers(sender, _NAME_IN_NOTIFICATION)
    return {
        "ko": {"title": f"{name}님이 친구 요청을 보냈어요" if name else "친구 요청이 왔어요",
               "body": "수락하면 서로의 연속 기록, 오늘 기록했는지, 대략적인 상태가 보여요"},
        "en": {"title": f"{name} sent you a friend request" if name else "You have a friend request",
               "body": "If you accept, you will see each other's streak, whether you recorded today and general status"},
        "zh": {"title": f"{name} 想加您为好友" if name else "您收到了好友申请",
               "body": "接受后，双方可以看到彼此的连续记录、今天是否已记录和大致状态"},
    }


def _accepted_texts(friend: User) -> dict[str, dict[str, str]]:
    name = display_name(friend.nickname, _NAME_IN_NOTIFICATION)
    return {
        "ko": {"title": f"{name}님과 친구가 됐어요" if name else "새 친구가 생겼어요",
               "body": "이제 서로의 연속 기록이 보여요"},
        "en": {"title": f"You and {name} are now friends" if name else "You have a new friend",
               "body": "You can now see each other's streak"},
        "zh": {"title": f"您和 {name} 成为好友了" if name else "您有了新好友",
               "body": "现在可以看到彼此的连续记录了"},
    }


def _together_request_texts(friend: User) -> dict[str, dict[str, str]]:
    name = display_name(friend.nickname, _NAME_IN_NOTIFICATION)
    return {
        "ko": {"title": f"{name}님이 함께 연속 기록을 하자고 해요" if name else "친구가 함께 연속 기록을 하자고 해요",
               "body": "둘 다 기록한 날만 함께 쌓여요"},
        "en": {"title": f"{name} wants to keep a streak together" if name else "A friend wants to keep a streak together",
               "body": "It grows on days you both record"},
        "zh": {"title": f"{name} 想和您一起连续记录" if name else "好友想和您一起连续记录",
               "body": "两人都记录的日子才会累计"},
    }


def _together_started_texts(friend: User) -> dict[str, dict[str, str]]:
    name = display_name(friend.nickname, _NAME_IN_NOTIFICATION)
    return {
        "ko": {"title": f"{name}님과 함께 연속 기록을 시작했어요" if name else "친구와 함께 연속 기록을 시작했어요",
               "body": "둘 다 기록한 날만 함께 쌓여요"},
        "en": {"title": f"You and {name} started a streak together" if name else "You and a friend started a streak together",
               "body": "It grows on days you both record"},
        "zh": {"title": f"您和 {name} 开始一起连续记录了" if name else "您和好友开始一起连续记录了",
               "body": "两人都记录的日子才会累计"},
    }


def _nudge_texts(kind: str, friend: User) -> dict[str, dict[str, str]]:
    name = display_name(friend.nickname, _NAME_IN_NOTIFICATION)
    if kind == "poke":
        return {
            "ko": {"title": f"{name}님이 콕! 찔렀어요" if name else "친구가 콕! 찔렀어요",
                   "body": "오늘 기록을 잊지 않았나요?"},
            "en": {"title": f"{name} poked you" if name else "A friend poked you",
                   "body": "Did you remember to record today?"},
            "zh": {"title": f"{name} 戳了您一下" if name else "好友戳了您一下", "body": "今天的记录别忘了哦"},
        }
    return {
        "ko": {"title": f"{name}님이 응원을 보냈어요" if name else "친구가 응원을 보냈어요",
               "body": "꾸준히 기록하는 모습을 응원해요"},
        "en": {"title": f"{name} is cheering you on" if name else "A friend is cheering you on",
               "body": "Keep up your records"},
        "zh": {"title": f"{name} 为您加油" if name else "好友为您加油", "body": "继续坚持记录吧"},
    }
