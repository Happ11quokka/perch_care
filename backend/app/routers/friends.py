from typing import Literal
from uuid import UUID

from fastapi import APIRouter, Depends, Request, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.dependencies import get_current_user
from app.limiter import client_ip
from app.models.user import User
from app.schemas.friend import (
    FriendCodeRequest, FriendCodeResponse, FriendRequestSentResponse, FriendResponse, FriendSearchResponse,
    FriendSharing, FriendSharingUpdate, FriendsResponse,
)
from app.services import friend_service as service

router = APIRouter(prefix="/friends", tags=["friends"])


@router.get("/", response_model=FriendsResponse)
async def list_friends(user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)):
    """친구, 답을 기다리는 받은 요청, 내가 막은 사람."""
    return await service.overview(db, user)


@router.get("/code", response_model=FriendCodeResponse)
async def get_code(user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)):
    return {"code": await service.get_code(db, user.id)}


@router.post("/code", response_model=FriendCodeResponse)
async def replace_code(user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)):
    return {"code": await service.replace_code(db, user.id)}


@router.get("/sharing", response_model=FriendSharing)
async def get_sharing(user: User = Depends(get_current_user)):
    return user


@router.put("/sharing", response_model=FriendSharing)
async def change_sharing(
    body: FriendSharingUpdate, user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db),
):
    """친구에게 상태와 오늘 기록했는지를 보일지. 친구에게 알리지 않는다."""
    return await service.change_sharing(db, user, body)


# 코드가 접속 기록에 남지 않게 주소가 아니라 본문으로 받는다.
@router.post("/search", response_model=FriendSearchResponse)
async def search(
    request: Request, body: FriendCodeRequest,
    user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db),
):
    return await service.search(db, user, body.code, client_ip(request))


@router.post("/requests", response_model=FriendRequestSentResponse)
async def send_request(
    request: Request, body: FriendCodeRequest,
    user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db),
):
    return {"relation": await service.send_request(db, user, body.code, client_ip(request))}


@router.post("/requests/{request_id}/accept", response_model=FriendResponse)
async def accept(request_id: UUID, user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)):
    return await service.accept(db, user, request_id)


@router.post("/requests/{request_id}/decline", status_code=status.HTTP_204_NO_CONTENT)
async def decline(request_id: UUID, user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)):
    await service.decline(db, user, request_id)


@router.post("/requests/{request_id}/block", status_code=status.HTTP_204_NO_CONTENT)
async def block(request_id: UUID, user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)):
    await service.block(db, user, request_id)


@router.delete("/blocked/{user_id}", status_code=status.HTTP_204_NO_CONTENT)
async def unblock(user_id: UUID, user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)):
    await service.unblock(db, user, user_id)


# ── 친구 한 사람 ────────────────────────────────────────────────────────

@router.delete("/{friend_id}", status_code=status.HTTP_204_NO_CONTENT)
async def unfriend(friend_id: UUID, user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)):
    """친구를 끊는다. 상대에게 알리지 않는다."""
    await service.unfriend(db, user, friend_id)


@router.post("/{friend_id}/block", status_code=status.HTTP_204_NO_CONTENT)
async def block_friend(friend_id: UUID, user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)):
    """친구를 끊고 차단한다."""
    await service.block_friend(db, user, friend_id)


@router.post("/{friend_id}/together", response_model=FriendResponse)
async def start_together(friend_id: UUID, user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)):
    """함께 연속 기록을 요청한다. 친구가 먼저 요청했으면 바로 시작한다."""
    return await service.start_together(db, user, friend_id)


@router.post("/{friend_id}/together/decline", response_model=FriendResponse)
async def decline_together(friend_id: UUID, user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)):
    return await service.decline_together(db, user, friend_id)


@router.post("/{friend_id}/{kind}", response_model=FriendResponse)
async def nudge(
    friend_id: UUID, kind: Literal["poke", "cheer"],
    user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db),
):
    """콕 찌르기와 응원. 오늘 이미 보냈거나, 콕 찌를 친구가 이미 기록했거나 그것을 공유하지 않으면 409."""
    return await service.nudge(db, user, friend_id, kind)
