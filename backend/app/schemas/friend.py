from typing import Annotated, Literal
from uuid import UUID

from pydantic import BaseModel, StringConstraints

# 친구에게 보이는 값은 여기 있는 것이 전부다. 체중, 사진, 메모, 대화, 새의 이름은 넣지 않는다.


class FriendCodeResponse(BaseModel):
    code: str  # "PERCH-7K2Q"


class FriendCodeRequest(BaseModel):
    code: Annotated[str, StringConstraints(max_length=40)]


class FriendResponse(BaseModel):
    id: UUID  # 친구의 사용자 id. 알림의 actor_id와 같다
    name: str | None  # 이름을 정하지 않았으면 null
    streak: int  # 지금 이어지는 일수
    # 안정, 변화 있음. 기록이 모자라거나 오래돼 말할 수 없으면 null
    state: Literal["stable", "changed"] | None
    recorded_today: bool  # 친구의 오늘에 체중을 기록했는지. 기록한 친구는 콕 찌르지 않는다
    # 함께 연속 기록. none: 시작할 수 있음, requested: 내가 요청함, received: 친구가 요청함, on: 함께하는 중
    together: Literal["none", "requested", "received", "on"]
    together_days: int  # on일 때 함께 이어 온 일수
    poked: bool  # 내가 오늘 콕 찔렀는지
    cheered: bool  # 내가 오늘 응원했는지


class FriendRequestResponse(BaseModel):
    """받은 요청. 수락하기 전에는 이름만 보인다."""
    id: UUID
    name: str | None


class BlockedUserResponse(BaseModel):
    id: UUID
    name: str | None


class FriendsResponse(BaseModel):
    friends: list[FriendResponse]
    requests: list[FriendRequestResponse]
    blocked: list[BlockedUserResponse]


class FriendSearchResponse(BaseModel):
    name: str | None
    # self: 내 코드, none: 요청할 수 있음, requested: 내가 보냄, received: 상대가 보냄, friend: 이미 친구
    relation: Literal["self", "none", "requested", "received", "friend"]
    request_id: UUID | None = None  # received일 때 답할 요청


class FriendRequestSentResponse(BaseModel):
    # 상대가 먼저 요청했으면 바로 친구가 된다. 거절당했는지는 알 수 없다
    relation: Literal["requested", "friend"]
