from pydantic import BaseModel


class UsageStatsResponse(BaseModel):
    consented: bool  # 새 앱에서 동의했는지. 아니면 앱은 이용 통계를 모으지 않는다
    enabled: bool  # 설정에서 끄지 않았는지. 둘 다 true일 때만 모은다


class UsageStatsUpdate(BaseModel):
    enabled: bool
