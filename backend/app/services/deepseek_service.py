"""
DeepSeek Chinese cultural supplement service.

Provides supplementary context about Chinese pet bird culture,
products, and practices via DeepSeek API. Used as an optional
enrichment layer for premium users — failures are silently ignored.
"""
import logging

import httpx

from app.config import get_settings
from app.services.ai_trace import trace

logger = logging.getLogger(__name__)

settings = get_settings()

# 사용자의 글을 DeepSeek에 보낼지. 법률 검토가 끝날 때까지 끈다. API 키가 있어도 보내지 않는다.
SEND_TO_DEEPSEEK = False

DEEPSEEK_API_URL = "https://api.deepseek.com/v1/chat/completions"
DEEPSEEK_MODEL = "deepseek-flash"

TEXT_SUPPLEMENT_PROMPT = """你是一位熟悉中国宠物鸟饲养文化的鸟类专家。

针对以下用户问题，请提供中国特有的补充背景信息，包括但不限于：
- 中国鸟友圈的常见做法和经验
- 中国市场上可获得的相关产品（药品、饲料、器具等）
- 中医/传统方法在鸟类护理中的应用（如有）
- 中国特有的鸟类品种或饲养习惯
- 如果涉及外伤/烫伤/咬伤：中国鸟友圈常用的急救方法、可获得的急救药品（碘伏、烫伤膏、云南白药等）
- 家庭安全隐患：不粘锅(特氟龙)、热水、电线、其他宠物等中国家庭常见风险

重要：你只提供补充信息，不做最终医学诊断。最终判断将由主AI完成。
回答控制在200-400字。

用户问题：{query}"""

VISION_SUPPLEMENT_PROMPT = """你是一位熟悉中国宠物鸟饲养文化的鸟类专家。

用户上传了一张关于"{mode}"的照片。
针对这个分析类型，请补充中国特有的背景信息：

- 如果是排便(droppings)：中国鸟友判断排便健康的经验方法
- 如果是食物(food)：中国市场常见的鸟粮品牌、本地食材的安全性
- 如果是鸟的外观：中国常见品种的特征差异、本地常见疾病
- 如果是外伤/烫伤/烧伤/咬伤：中国鸟友圈的急救经验、可用的药品和处理方法
- 如果是中毒/化学品接触：中国家庭常见有毒物质（不粘锅涂层、蚊香、清洁剂等）

用户补充说明：{query}

重要：你只提供补充信息，不做最终诊断。
回答控制在150-300字。"""


async def get_chinese_supplement(
    query: str,
    mode: str = "text",
    timeout: float = 30.0,
) -> str | None:
    """Generate Chinese cultural context supplement via DeepSeek API.

    Returns None when switched off and on any failure (missing key, timeout, API error)
    so the main AI pipeline continues uninterrupted.
    """
    if not SEND_TO_DEEPSEEK or not settings.deepseek_api_key:
        return None

    if mode == "text":
        prompt = TEXT_SUPPLEMENT_PROMPT.format(query=query)
    else:
        prompt = VISION_SUPPLEMENT_PROMPT.format(mode=mode, query=query)

    try:
        with trace("deepseek_chinese_supplement", "deepseek", DEEPSEEK_MODEL) as call:
            async with httpx.AsyncClient(timeout=timeout) as client:
                response = await client.post(
                    DEEPSEEK_API_URL,
                    headers={
                        "Authorization": f"Bearer {settings.deepseek_api_key}",
                        "Content-Type": "application/json",
                    },
                    json={
                        # deepseek-chat은 2026-07-24 지원 종료 공지된 별칭 → 정식 이름 사용.
                        # deepseek-flash는 기본이 thinking 모드라 명시적으로 끈다
                        # (켜져 있으면 temperature 무시 + 추론 토큰이 max_tokens를 소모).
                        "model": DEEPSEEK_MODEL,
                        "thinking": {"type": "disabled"},
                        "messages": [{"role": "user", "content": prompt}],
                        "temperature": 0.3,
                        "max_tokens": 500,
                    },
                )
                response.raise_for_status()
                data = response.json()
                call.used(data.get("usage"))
                return data["choices"][0]["message"]["content"]
    except httpx.TimeoutException:
        logger.warning("DeepSeek API timed out after %.1fs", timeout)
        return None
    except Exception as e:
        logger.warning("DeepSeek API call failed: %s", e)
        return None
