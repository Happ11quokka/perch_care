"""알림으로 깨우지 않는 밤. 받는 사람의 현지 시각으로 22시부터 8시 전까지다.

밤에 생긴 알림을 어떻게 할지는 알림마다 다르다.
- 친구 소식과 답 도착(notify_service): 푸시만 보내지 않는다. 앱 안의 알림함에 남아 있고, 아침에
  울리면 이미 지난 소식이다.
- 쉼터(shelter_alert_service): 아침으로 미룬다. 배터리를 충전하거나 어느 새인지 답해야 끝나는 일이라
  아침에도 아직 유효하다. 그사이 끝났으면 보내지 않는다.
"""
from datetime import datetime
from zoneinfo import ZoneInfo

STARTS, ENDS = 22, 8


def is_night(now: datetime, zone: str) -> bool:
    hour = now.astimezone(ZoneInfo(zone)).hour
    return hour >= STARTS or hour < ENDS
