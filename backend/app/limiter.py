import ipaddress

from fastapi import HTTPException, Request, status
from limits import parse_many
from slowapi import Limiter
from slowapi.util import get_remote_address

from app.config import get_settings


def client_ip(request: Request) -> str:
    """호출 제한에 쓰는 사용자 주소. 라우터는 get_remote_address 대신 이것을 쓴다.

    Railway에서는 연결 상대가 늘 Railway 프록시이고, 실제 주소는 X-Real-IP에 온다. 프록시가 요청마다
    이 헤더를 새로 쓰므로 Railway에서만 읽는다. X-Forwarded-For는 공식 문서에 없어 쓰지 않는다.
    https://docs.railway.com/networking/public-networking/specs-and-limits
    """
    if get_settings().railway_environment_name:
        values = request.headers.getlist("X-Real-IP")
        if len(values) == 1:
            try:
                address = ipaddress.ip_address(values[0].strip())
            except ValueError:
                return get_remote_address(request)
            if address.version == 6:
                if address.ipv4_mapped:
                    return str(address.ipv4_mapped)
                # IPv6는 가입자 한 명이 /64 전체를 쓴다.
                return str(ipaddress.ip_network((address, 64), strict=False))
            return str(address)
    return get_remote_address(request)


limiter = Limiter(key_func=client_ip)


class KeyLimit:
    """이메일이나 사용자처럼 IP가 아닌 것마다 세는 호출 제한."""

    def __init__(self, action: str, limits: str):
        self._action = action
        self._limits = parse_many(limits)

    def _key(self, key: str) -> tuple[str, str]:
        return self._action, key

    def hit(self, key: str) -> None:
        """한 번 센다. 한도를 넘었으면 429."""
        parts = self._key(key)
        # 막힌 요청은 세지 않는다. 한 시간 한도에 걸린 동안 다시 눌러도 하루 한도가 줄지 않는다.
        if not all(limiter.limiter.test(limit, *parts) for limit in self._limits):
            raise HTTPException(
                status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                detail="Too many requests. Please try again later.",
            )
        for limit in self._limits:
            limiter.limiter.hit(limit, *parts)

    def clear(self, key: str) -> None:
        for limit in self._limits:
            limiter.limiter.clear(limit, *self._key(key))


class EmailLimit(KeyLimit):
    """이메일 주소별 호출 제한. 어느 IP에서 보내든 함께 센다. 가입하지 않은 주소도 똑같이 센다."""

    def _key(self, email: str) -> tuple[str, str]:
        return super()._key(email.strip().lower()[:255])
