from uuid import UUID

from fastapi import APIRouter, Depends, Request, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.database import get_db
from app.dependencies import get_current_user
from app.limiter import client_ip
from app.models.user import User
from app.schemas.friend import (
    FriendCodeRequest, FriendCodeResponse, FriendRequestSentResponse, FriendResponse, FriendSearchResponse,
    FriendsResponse,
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


@router.get("/{friend_id}", response_model=FriendResponse)
async def get_friend(friend_id: UUID, user: User = Depends(get_current_user), db: AsyncSession = Depends(get_db)):
    return await service.get_friend(db, user, friend_id)
