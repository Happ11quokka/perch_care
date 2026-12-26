# Quota System — Advisory Lock + Reservation Pattern

> 전체 사용자의 AI 백과사전·Vision 월간 한도를 동시 요청 race 없이 정확히 차감하고, AI 실패 시 환원까지 보장하는 쿼터 시스템.
>
> **갱신** — 2026-12 (월 경계를 UTC에서 사용자 시간대로 변경, 앱에 남은 질문 수 표시)

## Key Contributions

**설명**
모든 사용자에게 AI 월간 사용 한도(백과사전 30회/비전 10회)를 부여해 LLM 비용을 통제하되, 동시 요청 상황에서도 한도가 정확히 지켜지고 AI 호출이 실패했을 때는 사용자가 쿼터를 손해 보지 않는 production-grade 쿼터 시스템을 설계·구현했다. 별도 quota 테이블 없이 기존 사용량 로그(`AiEncyclopediaLog` / `AiVisionLog`)를 단일 source of truth로 활용해 쿼터 차감과 분석 데이터의 일관성을 보장한다.

**사용 기술 스택**
FastAPI · PostgreSQL `pg_advisory_xact_lock` · SQLAlchemy AsyncSession · SSE · async/await

**트러블슈팅**

*문제*: 단순 COUNT 후 비교 방식은 race condition에 노출된다. 한도가 1개 남은 사용자가 동시 두 요청을 보내면 둘 다 `used < limit` 검사를 통과해 한도 초과가 발생한다. SSE 응답 중 advisory lock을 응답 종료까지 잡으면 동일 사용자의 다음 요청이 long block되고, AI가 실제로 실패한 경우 쿼터가 차감된 채로 남으면 사용자가 손해를 본다.

*해결법*: `pg_advisory_xact_lock(ns, key)`로 사용자별 호출을 직렬화하는 슬롯 예약 패턴으로 전환. 네임스페이스(encyclopedia=100 / vision=101)를 분리해 도메인 간섭을 없애고, UUID를 31-bit positive int로 매핑해 lock key로 사용했다. lock 획득 후 사용량 재조회 → 통과 시 reserved row INSERT. SSE 흐름은 advisory lock을 잡은 트랜잭션을 즉시 COMMIT해 lock만 해제하고 reserved row는 유지함으로써 응답이 길어져도 동시 요청을 차단하지 않게 했다.

*정합성 개선*: 동기 경로는 `Depends(get_db)` 트랜잭션 rollback으로 reserved row가 자동 삭제되지만, SSE 경로는 메인 세션이 중간에 닫히므로 별도 Log Session에서 `try/finally`로 명시적 DELETE를 보장한다. AI가 토큰 0개로 끝난 경우(스트림 정상 종료 + LLM 응답 실패)에도 이 경로로 환원된다. 월 경계는 사용자 시간대의 매달 1일이다(3절). (프리미엄 tier 및 `/premium/tier` 엔드포인트는 2026-07 제거 — 전원 동일 free 한도 적용.)

---

## 1. 메인 플로우 — Advisory Lock + Reservation

```mermaid
flowchart TB
    Req["AI 요청<br/>(user_id, query)"]

    Req --> Lock["pg_advisory_xact_lock(ns, key)<br/>ns: enc=100 / vis=101"]

    Lock --> Count["SELECT COUNT(*)<br/>WHERE quota_month = 이번 달"]
    Count --> Limit{"used &lt; limit ?"}
    Limit -- "no" --> Reject["429<br/>(트랜잭션 종료 시 lock 해제)"]
    Limit -- "yes" --> Reserve["INSERT reserved row<br/>(quota_month, length=0, time=0)"]

    Reserve --> Path{"경로"}
    Path -- "동기" --> Sync["AI 호출 (트랜잭션 내부)"]
    Path -- "SSE" --> SseCommit["즉시 COMMIT<br/>lock 해제 + reserved row 유지"]

    Sync --> SyncR{"성공?"}
    SyncR -- "yes" --> SyncOK["UPDATE length, time + COMMIT"]
    SyncR -- "no" --> SyncFail["rollback<br/>→ reserved row 자동 삭제"]

    SseCommit --> Stream["LLM 토큰 스트림<br/>(DB 세션 없음)"]
    Stream --> StreamR{"token &gt; 0 ?"}
    StreamR -- "yes" --> SseOK["별도 Log Session:<br/>UPDATE length, time"]
    StreamR -- "no" --> SseFail["별도 Log Session:<br/>DELETE reserved row<br/>(쿼터 환원)"]

    classDef ok fill:#E8F5E9,stroke:#2E7D32
    classDef bad fill:#FFEBEE,stroke:#C62828
    classDef lock fill:#FFF8E7,stroke:#FF9A42
    classDef refund fill:#E0F0FF,stroke:#0066CC
    class SyncOK,SseOK ok
    class Reject bad
    class Lock,Reserve lock
    class SyncFail,SseFail refund
```

## 2. 슬롯 라이프사이클

reserved row 한 건이 어떤 종착 상태로 가는지. 사용자 손해(쿼터만 차감되고 답은 못 받음) 방지의 핵심.

```mermaid
stateDiagram-v2
    direction LR
    [*] --> 한도검사
    한도검사 --> 거부 : used &gt;= limit
    한도검사 --> Reserved : INSERT
    Reserved --> Committed : AI 성공 (token &gt; 0) UPDATE
    Reserved --> Refunded : AI 실패 / token = 0 DELETE 또는 rollback
    거부 --> [*]
    Committed --> [*]
    Refunded --> [*]

    note right of Committed
      쿼터 영구 차감
      어드민 분석에도 집계
    end note
    note right of Refunded
      쿼터 환원
      사용자 손해 없음
    end note
```

## 3. 월 경계

한도는 `users.timezone`의 매달 1일 0시에 다시 시작한다. 시간대를 모르는 사용자(출시된 앱)는 UTC다.

사용량은 시각이 아니라 로그의 `quota_month`(예약할 때 정한 달의 1일)로 센다.

- **시간대를 바꿔도 한 달치는 한 번이다.** 동쪽으로 바꿔 새 달을 먼저 쓰면 그 새 달의 한도에서 빠진다. 지난 사용이 다른 달로 옮겨 가지 않는다.
- **한 번 시작한 달은 되돌아가지 않는다.** 이번 달은 "현지 달"과 "이미 쓴 가장 늦은 달" 중 늦은 쪽이다. 서쪽으로 이동해 달력이 지난달이 되어도 새 달의 남은 횟수를 쓴다.
- **자정을 지나는 요청은 시작한 달에 남는다.** 세는 달과 적는 달이 같고, 실패하면 그 줄을 지워 원래 달에 돌려준다.

`GET /ai/quota`의 `resets_at`(UTC)이 다음에 다시 시작하는 때다. 한도 숫자도 이 응답에서 읽는다.

---

## 핵심 메시지

- **race 차단** — `pg_advisory_xact_lock` 사용자별 직렬화, 네임스페이스 분리로 encyclopedia ↔ vision 간섭 없음
- **long-hold 회피** — SSE는 응답 시작 전 즉시 COMMIT으로 lock만 해제, reserved row는 유지
- **손해 방지** — 동기는 rollback, SSE는 별도 Log Session의 명시적 DELETE로 환원
- **Single source of truth** — 별도 quota 테이블 없이 사용량 로그를 카운터로 활용 → 분석 데이터와 항상 일치
- **전원 동일 한도** — 프리미엄 tier 제거(2026-07) 후 모든 사용자에게 free 한도 적용(백과사전 30/비전 10). 앱은 앵박사 첫 화면에 남은 질문 수를 보여 주고, 다 쓰면 다시 쓸 수 있는 날을 알린다. 판단은 늘 서버가 한다

## 앵박사 대화 (질문 단위)

`POST /consultations/questions`는 위와 같은 월 한도, 같은 잠금을 쓰고 질문 ID로 센다(`ai_encyclopedia_logs.question_id`).

- 예약하고 바로 COMMIT한 뒤 AI를 부른다. 답을 저장하는 트랜잭션에서 예약을 확정하고, 답하지 못하면 지운다.
- 새 두 마리를 함께 물어도 질문 한 번이다. 같은 질문 ID를 다시 보내도 한 번이다.
- 답하던 서버가 꺼지면 다른 서버가 같은 예약으로 이어서 답한다(`pending_answers`). 세 번 안에 답하지 못하면 예약을 지운다.
- 이어받을 서버도 없이 5분이 지난 예약은 세지 않는다.

## 앱에 보이는 한도

앱은 서버가 준 숫자를 알려 주기만 하고 한도를 스스로 계산하지 않는다.

| 한도 | 남은 수 | 다 썼을 때 |
|---|---|---|
| 앵박사 질문 (월) | 앵박사 첫 화면. `GET /ai/quota` | 다시 쓸 수 있는 날을 알리고 병원 찾기와 기록 보기로 잇는다 |
| 사진 확인 (월) | 보이지 않는다 | 사진을 보낸 답으로 알게 된다. 다시 쓸 수 있는 날을 알린다 |
| 성분표 읽기 (하루) | 촬영 화면. `GET /food-label-readings/` | 직접 입력으로 잇는다 |

- 남은 수를 받지 못했거나 `resets_at`이 지났으면 숫자를 보이지 않고 막지도 않는다. 보낸 요청은 서버가 판단한다.
- 결제나 업그레이드를 권하지 않는다.
- 출시된 앱(2.1.x)은 남은 수를 보이지 않고, 백과사전 429와 비전 403을 받았을 때만 알린다. 두 응답의 형태를 바꾸지 않는다.

## 성분표 읽기 (하루 한도)

사료 성분표 읽기는 사진 확인의 월 한도와 따로 `food_label_readings`로 센다.

- 사용자 시간대의 하루 3회(`FOOD_LABEL_DAILY_LIMIT`). 시간대를 모르면 UTC. 시간대를 바꿔도 하루치는 한 번이다.
- 읽기 시작하면 바로 센다(동시 요청이 한도를 넘지 못한다). 실패하거나 시간을 넘기면 돌려준다.
- 실패도 비용이 들어 하루 10번(`FOOD_LABEL_DAILY_FAILURE_LIMIT`)에서 막는다. 직접 입력은 언제나 된다.
- `GET /food-label-readings/`가 남은 횟수와 막힌 이유를 준다. 지난 날의 줄은 다음 읽기 때 지운다.

## 핵심 파일

- `backend/app/services/food_label_service.py` — 성분표 읽기와 하루 한도
- `backend/app/services/quota_service.py` — `check_and_reserve_encyclopedia()` / `check_and_reserve_vision()`
- `backend/app/services/consultation_service.py` — 앵박사 대화
- `lib/src/view_models/angbaksa/ai_quota_view_model.dart` — 앱이 남은 질문 수를 받는 곳
- `backend/app/routers/ai.py` — `/ai/encyclopedia[/stream]`, `/ai/vision/analyze`
- `backend/app/models/ai_encyclopedia_log.py`, `ai_vision_log.py` — 카운터 + 분석 source

**관련**: [hybrid-llm-pipeline.md](hybrid-llm-pipeline.md), [sequence-diagrams.md](sequence-diagrams.md) (8.1 쿼터 예약 + RAG 준비)
