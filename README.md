<p align="center">
  <a href="https://perch.ai.kr/ko"><img src="assets/images/p.e.r.c.h.svg" width="280" alt="p.e.r.c.h" /></a>
</p>

<h3 align="center">
  <a href="https://perch.ai.kr/ko">perch.ai.kr →</a>
</h3>

<p align="center">
  <b>AI-powered health companion for pet birds.</b><br/>
  <sub>Record weight · food · notes every day → see how your bird is doing → ask 앵박사, an AI bird advisor, in Korean / English / 中文.</sub>
</p>

<p align="center">
  <b>우리 새의 건강을 숫자로, AI로, 매일의 기록으로.</b><br/>
  <sub>체중 · 사료 · 메모를 기록하면 우리 새의 평소와 비교해 건강 상태를 알려줍니다.</sub>
</p>

<!-- Project / Meta -->
<p align="center">
  <a href="https://perch.ai.kr/ko"><img src="https://img.shields.io/badge/Homepage-perch.ai.kr-FF9A42?style=flat-square" alt="Website" /></a>
  <a href="https://apps.apple.com/br/app/%ED%8D%BC%EC%B9%98%EC%BC%80%EC%96%B4/id6758549078"><img src="https://img.shields.io/badge/App_Store-Download-0D96F6?style=flat-square&logo=apple&logoColor=white" alt="App Store" /></a>
  <img src="https://img.shields.io/badge/Version-2.1.1-FF9A42?style=flat-square" alt="Version" />
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-Proprietary-red?style=flat-square" alt="License: Proprietary" /></a>
</p>

<!-- Client -->
<p align="center">
  <img src="https://img.shields.io/badge/Flutter-^3.8.1-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-^3.8-0175C2?style=flat-square&logo=dart&logoColor=white" alt="Dart" />
  <img src="https://img.shields.io/badge/Riverpod-2.6-0175C2?style=flat-square" alt="Riverpod" />
  <img src="https://img.shields.io/badge/Material_3-Design-757575?style=flat-square&logo=materialdesign&logoColor=white" alt="Material 3" />
</p>

<!-- Backend -->
<p align="center">
  <img src="https://img.shields.io/badge/FastAPI-009688?style=flat-square&logo=fastapi&logoColor=white" alt="FastAPI" />
  <img src="https://img.shields.io/badge/PostgreSQL-4169E1?style=flat-square&logo=postgresql&logoColor=white" alt="PostgreSQL" />
  <img src="https://img.shields.io/badge/SQLAlchemy-D71F00?style=flat-square&logo=sqlalchemy&logoColor=white" alt="SQLAlchemy" />
  <img src="https://img.shields.io/badge/JWT-000000?style=flat-square&logo=jsonwebtokens&logoColor=white" alt="JWT" />
</p>

<!-- AI & Infra -->
<p align="center">
  <img src="https://img.shields.io/badge/OpenAI-412991?style=flat-square&logo=openai&logoColor=white" alt="OpenAI" />
  <img src="https://img.shields.io/badge/LangChain-1C3C3C?style=flat-square&logo=langchain&logoColor=white" alt="LangChain" />
  <img src="https://img.shields.io/badge/pgvector-RAG-336791?style=flat-square" alt="pgvector" />
  <img src="https://img.shields.io/badge/Firebase-DD2C00?style=flat-square&logo=firebase&logoColor=white" alt="Firebase" />
  <img src="https://img.shields.io/badge/Railway-0B0D0E?style=flat-square&logo=railway&logoColor=white" alt="Railway" />
</p>

<br/>

## 📸 Screenshots

> 아래 그림은 출시된 앱(2.1.1)이다. 2026-12 개편한 화면은 아직 담지 않았다.

<table align="center">
  <tr>
    <td align="center" width="25%">
      <img src="assets/images/readme/01-hero.png" width="100%" alt="Onboarding" /><br/>
      <sub><b>Onboarding</b><br/>펫 등록 & 초기 설정</sub>
    </td>
    <td align="center" width="25%">
      <img src="assets/images/readme/02-wci.png" width="100%" alt="Bird Health Index" /><br/>
      <sub><b>Bird Health Index</b><br/>0-100 건강 점수</sub>
    </td>
    <td align="center" width="25%">
      <img src="assets/images/readme/03-chart.png" width="100%" alt="Weight Chart" /><br/>
      <sub><b>Weight Tracking</b><br/>주·월·연간 추이 차트</sub>
    </td>
    <td align="center" width="25%">
      <img src="assets/images/readme/04-chat.png" width="100%" alt="AI Chatbot" /><br/>
      <sub><b>AI Chatbot</b><br/>RAG 기반 건강 상담</sub>
    </td>
  </tr>
</table>

<p align="center">
  <img src="assets/images/readme/05-vision.png" width="320" alt="AI Health Check" /><br/>
  <sub><b>AI Health Check</b> — 사진 한 장으로 전신·부위·배설물·먹이 안전성 4가지를 분석</sub>
</p>

<br/>

## 📋 Table of Contents

- [Features](#-features)
- [Architecture](#-architecture)
- [MVVM Architecture](#-mvvm-architecture)
- [Network & Communication Pipeline](#-network--communication-pipeline)
- [AI / RAG Engine](#-ai--rag-engine)
- [AI Usage Limits](#-ai-usage-limits)
- [Tech Stack](#-tech-stack)
- [Project Structure](#-project-structure)
- [Getting Started](#-getting-started)
- [Development](#-development)
- [Documentation](#-documentation)
- [Download](#-download)
- [License](#-license)

<br/>

## ✨ Features

### 🏥 Health Tracking
- **매일 기록** — 체중 → 사료 → 메모를 한 단계씩. 하루에 여러 번 잰 체중과 끼니를 모두 남긴다
- **건강 상태** — 그 새의 평소와 비교해 살펴볼 것을 알린다. 체형 다섯 단계와 연속 기록일도 보여 준다
- **캘린더 & 그래프** — 지난 날의 기록을 보고 고친다. 체중 그래프는 앱이 직접 그린다
- **병원 방문 요약** — 최근 30일 기록을 7일 동안 열리는 링크로 공유한다

### 🤖 AI-Powered
- **앵박사** — 새 한두 마리의 기록을 바탕으로 답하는 상담. 급한 신호면 병원 찾기로 잇는다. 한국어 · English · 中文 지원
- **사진 확인** — 부위나 배변 사진을 살펴보고 결과를 새 프로필에 모은다
- **성분표 읽기** — 사료 성분표 사진에서 성분을 읽어 등록한다

### 🔔 Engagement
- **FCM 푸시** — 사용자의 시간대와 고른 시각에 맞춘 기록 알림, 주간 요약, 친구 소식, 늦게 온 답
- **친구** — 콕 찌르기와 응원, 함께 이어 가는 연속 기록
- **다국어** — `flutter_localizations`로 ko / en / zh

### 📱 Offline-First
- **Sync Queue** — 서버 전송 실패 시 로컬 큐에 저장, 연결되면 자동 재전송
- **4-tier Cache** — 메모리(5분 TTL) → SharedPreferences → SQLite → Remote API fallback

<br/>

## 🏗 Architecture

```
Flutter App — MVVM 5-layer + Riverpod DI
  ├── View       (Screens, ConsumerWidget)         ← Presentation
  ├── ViewModel  (AsyncNotifier<T>, state + action) ← State owner
  ├── Repository (abstract + impl)                 ← Data source 추상화
  ├── Services                                     ← API 호출 · 비즈니스 로직
  └── ApiClient                                    ← Network (4-tier cache-first)
         │ HTTPS + JWT
         ▼
FastAPI Backend (Railway)
  ├── Routers                ← HTTP endpoints
  ├── Services               ← Business logic
  ├── SQLAlchemy / Alembic   ← ORM + migrations
  ├── RAG pipeline           ← OpenAI embedding + pgvector retrieval
  └── Scheduler              ← 기록 알림 · 주간 요약 · 늦은 답 이어받기
         │
         ▼
   PostgreSQL + pgvector
```

**Design principles**: MVVM layered architecture · Repository pattern · Cache-first 네트워크 · Offline-first 쓰기 (큐 보장) · 한도는 서버가 판단.

<br/>

## 🧱 MVVM Architecture

모든 화면이 표준 **MVVM 5-layer** 구조를 따른다. 탭, 라우터, 분야별 Repository와 ViewModel은 [`app-structure.md`](docs/architecture/app-structure.md), 처음 도입한 기록은 [`2026-04-18-mvvm-architecture-adoption.md`](docs/development-logs/2026-04-18-mvvm-architecture-adoption.md) 참조.

<p align="center">
  <img src="assets/images/readme/mvvm-architecture.svg" width="100%" alt="perch_care MVVM 5-Layer Architecture" />
</p>

### 레이어 계약

```
View (Screen: ConsumerWidget)
  ↓ ref.watch(xxxViewModelProvider)     — state 구독
  ↓ ref.read(xxx.notifier).action()     — 사용자 액션
ViewModel (AsyncNotifier<T>)
  ↓ ref.read(xxxRepositoryProvider)     — 데이터 의존
Repository (abstract + impl)
  ├── Service (REST API)
  └── LocalDataSource (SharedPreferences / SQLite)
        ↓
     Model (POJO)
```

- **View**: UI만. `setState` 금지, ViewModel state를 `ref.watch`로 구독.
- **ViewModel**: 상태 소유 + 액션 노출. **Repository 인터페이스만 의존** (Service 직접 호출 금지).
- **Repository**: 데이터 소스 추상화. SyncService enqueue · 4-tier 캐시 폴백 등 데이터 정책 캡슐화.
- **Service / LocalDataSource**: 원본 API · 영속화. Repository 안에서만 호출.

### 핵심 패턴

- **`AsyncViewModel<T>` base** ([lib/src/view_models/base/async_view_model.dart](lib/src/view_models/base/async_view_model.dart)) — `runLoad(loader)` 헬퍼로 `AsyncLoading.copyWithPrevious + AsyncValue.guard` 보일러플레이트 제거.
- **오프라인 큐는 Repository 안에서** — 저장은 `SyncService` 큐에 먼저 넣고 화면은 기다리지 않는다.
- **탭 사이의 부탁** — 다른 탭이 체중 시트나 그래프를 열게 할 때 `recordsRequestProvider`에 적고 탭을 옮긴다.

### 테스트 전략

```dart
// Repository만 mock하면 순수 Dart 단위 테스트 가능
final container = ProviderContainer(overrides: [
  petRepositoryProvider.overrideWithValue(MockPetRepository()),
]);
final pets = await container.read(petListViewModelProvider.future);
```

<br/>

## 🔗 Network & Communication Pipeline

클라이언트-서버 간 5가지 핵심 통신 흐름.

### 7.1 Authentication (JWT + OAuth + Deep Link)

```
Client                  Backend                 OAuth Provider
  │  POST /auth/login                                  │
  ├─────────────────────▶                              │
  │                      │  (OAuth only)               │
  │                      ├────────────────────────────▶│
  │                      │◀─── authorization code ─────┤
  │◀── access + refresh token ──┤                      │
  │   flutter_secure_storage    │                      │
  │                             │                      │
  │  (이후 요청) Authorization: Bearer <jwt>            │
  │  ◀─── 401 감지 → refresh 자동 갱신 → 재시도 ────────│
```

- **Storage**: `flutter_secure_storage` (iOS Keychain / Android Keystore)
- **OAuth providers**: Google · Apple · Kakao
- **Deep link**: `perchcare://auth-callback` (iOS `Info.plist`, Android `AndroidManifest.xml`)
- **Token refresh**: `ApiClient` 인터셉터에서 401 감지 → refresh token 재발급 → 원 요청 재시도

### 7.2 API Communication (4-tier cache-first fallback)

```
UI request
  ├─▶ [1] Memory cache (5min TTL)     HIT → return
  ├─▶ [2] SharedPreferences           HIT → return + warm memory
  ├─▶ [3] SQLite (sqflite)            HIT → return + warm upper layers
  └─▶ [4] Remote API (FastAPI)        HIT → persist all 3 layers, return
                                      FAIL (write op) → SyncService.enqueue()
```

네트워크 실패 시 쓰기 요청은 자동으로 오프라인 큐에 적재 (§7.5 참조).

### 7.3 앵박사 상담

```
질문
  └─▶ POST /consultations/questions   (질문 ID는 앱이 정한다. 다시 보내도 한 번이다)
       ├─ 월 한도 예약 → 바로 commit
       ├─ 그 새의 최근 기록 + 지식 검색 (pgvector)
       ├─ AI 답 → 질문과 함께 저장
       └─ 급한 신호면 병원 찾기로 잇는 카드
  ◀── 답. 앱이 화면을 떠났으면 서버가 끝까지 답하고 알림을 보낸다
```

출시된 앱(2.1.x)은 SSE로 답을 흘려 받는 `/ai/encyclopedia/stream`을 쓴다. 이 API도 그대로 있다.

### 7.4 Push Notification

```
App start
  └─▶ firebase_messaging.getToken()
       └─▶ POST /users/me/device-token

Backend scheduler
  ├─ 기록 알림 — 사용자의 시간대에서 고른 시각에, 그날 기록이 없을 때
  ├─ 주간 요약 · 친구 소식 · 늦게 온 답 · 쉼터
  └─ user taps notification
       └─▶ data.type → 그 기록, 친구, 대화 화면
```

### 7.5 Offline Sync Queue

```
기록 저장
  ├─ SyncService.enqueue(SyncItem)   ← SharedPreferences 'sync_queue'
  ├─ 기기 저장소에 반영 → 화면은 바로 바뀐다
  └─ processQueue()
       ├─ 서버가 받음     → 큐에서 삭제
       ├─ 연결 문제       → 횟수를 세지 않고 기다렸다가 다시
       └─ 서버가 거절     → 'sync_dead_letter' 보관함
```

- **보내는 때**: 앱 시작, 로그인, 앱으로 돌아올 때, 새 기록이 들어올 때, 실패 뒤 잠시 후
- **한 번만 저장**: 기록의 ID를 앱이 정하므로 응답을 못 받아 다시 보내도 겹치지 않는다
- **출시된 앱이 남긴 기록**: 음수처럼 화면이 없어진 것도 업데이트한 뒤 보낸다

<br/>

## 🧠 AI / RAG Engine

| 구성요소 | 기술 |
|---|---|
| **Embedding** | `text-embedding-3-large` (OpenAI) |
| **Vector store** | PostgreSQL + pgvector 익스텐션 |
| **Knowledge base** | `knowledge/` (영) + `knowledge-ko/` (한) + `knowledge-zh/` (中) — 30+ 종 · 50+ 질병 |
| **Breed standard** | 품종별 건강 기준 (무게 · 수명 · 질병 취약성) |
| **Model routing** | OpenAI primary → DeepSeek fallback |
| **Streaming** | SSE 토큰 단위 전송 |
| **Vision** | GPT-4V — 전신 · 부위 · 배설물 · 먹이 안전성 4개 분석 |

Bird Health Index 수식과 임계값은 [`docs/BHI.md`](docs/BHI.md) 참조. RAG/Hybrid LLM/Vision AI/인프라를 3축으로 정리한 심화 기술 문서는 [`docs/AI_ARCHITECTURE.md`](docs/AI_ARCHITECTURE.md) 참조.

<br/>

## 💎 AI Usage Limits

모든 사용자의 한도가 같고 결제는 없다. 한도는 서버만 지키고, 앱은 서버가 준 숫자를 알려 주기만 한다.

| 한도 | 기본값 | 앱에 보이는 것 |
|---|---|---|
| 앵박사 질문 | 월 30회 | 첫 화면에 남은 질문 수, 다 쓰면 다시 쓸 수 있는 날 |
| 사진 확인 | 월 10회 | 다 쓰면 다시 쓸 수 있는 날 |
| 성분표 읽기 | 하루 3회 | 촬영 화면에 남은 횟수, 다 쓰면 직접 입력 |

월과 하루의 경계는 사용자의 시간대를 따른다. 동시 요청과 실패한 답을 다루는 법은 [`quota-system.md`](docs/architecture/quota-system.md) 참조.

<br/>

## 🛠 Tech Stack

| Layer | Technology |
|---|---|
| **Frontend** | Flutter `^3.8.1` · Dart · Material 3 · Riverpod 2.6 · go_router 14.6 · sqflite |
| **Backend** | FastAPI · SQLAlchemy · Alembic · PostgreSQL + pgvector |
| **AI** | OpenAI (GPT + embeddings + Vision) · DeepSeek (fallback) · LangChain · pgvector RAG |
| **Auth** | JWT (access + refresh) · Google / Apple / Kakao OAuth · `flutter_secure_storage` |
| **Storage** | `flutter_secure_storage` (tokens) · `shared_preferences` (sync queue, cache) · `sqflite` (local DB) |
| **Infra** | Docker · Railway · Firebase (FCM + Analytics) |

<br/>

## 📂 Project Structure

```
perch_care/
├── lib/src/
│   ├── config/         환경 변수 (.env) + 앱 설정
│   ├── models/         데이터 모델 (Pet · WeightRecord · DailyRecord …)
│   ├── router/         go_router. 화면은 routes/의 분야 파일에 더한다
│   ├── screens/        앵박사 · 기록 · 프로필 탭과 그 안의 화면
│   ├── view_models/    화면별 ViewModel
│   ├── repositories/   Repository 추상화 + 구현
│   ├── services/       API · 동기화 · 기기 저장소
│   ├── providers/      Riverpod DI (repository · service · today · locale)
│   ├── theme/          색 · 글자 · 간격 토큰
│   └── widgets/        공용 부품 (perch/는 디자인 시스템)
│
├── test/
│   ├── view_models/    ViewModel 단위 테스트 (Mock Repository)
│   ├── services/       Service 단위 테스트 (sync · weight)
│   ├── screens/        화면 테스트
│   └── models/         모델 직렬화 테스트
│
├── backend/app/
│   ├── routers/        HTTP 엔드포인트
│   ├── services/       비즈니스 로직 + RAG 파이프라인
│   ├── models/         SQLAlchemy 모델
│   ├── jobs/           FCM 크론 (daily reminder)
│   └── alembic/        DB 마이그레이션
│
├── knowledge/          RAG 지식베이스 (영)
├── knowledge-ko/       RAG 지식베이스 (한)
├── knowledge-zh/       RAG 지식베이스 (中)
├── docs/               BHI · 분석 리포트 · 개발 로그 · 기획 문서
└── assets/             이미지 · 로고 · 온보딩 벡터
```

<br/>

## 🚀 Getting Started

### 지원 플랫폼

| 플랫폼 | 상태 | 비고 |
|---|---|---|
| iOS | ✅ 공식 지원 | App Store 배포 대상 |
| Android | ✅ 공식 지원 | |
| macOS · Web · Windows · Linux | ⚠️ 비공식 | `DefaultFirebaseOptions`에 설정이 없어 Firebase 초기화가 실패한다. 앱은 계속 실행되지만 **분석·푸시 알림이 비활성화**된다 |

Firebase 초기화 실패는 치명적 오류로 다루지 않는다 (`FirebaseInit.ensureInitialized()`).
기록·AI·인증 등 본 기능은 Firebase 없이도 동작한다.

### Frontend (Flutter)

```bash
flutter pub get
cp .env.example .env        # API_BASE_URL 설정
flutter run
```

필수 환경변수: `API_BASE_URL` (예: `https://perchcare-production.up.railway.app/api/v1`)

### Backend (FastAPI)

```bash
cd backend
cp .env.example .env
docker compose up -d
```

필수 환경변수: `DATABASE_URL` · `JWT_SECRET` · `OPENAI_API_KEY` · `GOOGLE_CLIENT_ID` · `APPLE_CLIENT_ID` · `KAKAO_CLIENT_ID` / `KAKAO_CLIENT_SECRET` · SMTP · Apple IAP · Google IAP

### OAuth 설정

| Provider | Setup |
|---|---|
| Google | [Google Cloud Console](https://console.cloud.google.com) — OAuth 동의 화면 + 클라이언트 ID |
| Apple | [Apple Developer](https://developer.apple.com) — Sign in with Apple capability |
| Kakao | [Kakao Developers](https://developers.kakao.com) — 네이티브 앱 키 |

### Deep Link 설정

- **iOS**: `ios/Runner/Info.plist` — URL scheme `perchcare`
- **macOS**: `macos/Runner/Info.plist` — URL scheme `perchcare`
- **Android**: `android/app/src/main/AndroidManifest.xml` — intent filter `perchcare://auth-callback`

<br/>

## 🧪 Development

```bash
flutter analyze            # 정적 분석
flutter test               # 테스트
flutter build apk          # Android 빌드
flutter build ios          # iOS 빌드 (macOS 필요)
flutter build macos        # macOS 빌드
flutter clean              # 캐시 초기화
```

<br/>

## 📚 Documentation

| 문서 | 내용 |
|---|---|
| [`docs/AI_ARCHITECTURE.md`](docs/AI_ARCHITECTURE.md) | **AI 아키텍처 3축 정리** — ① 지식DB·RAG(HyDE+pgvector) ② Hybrid LLM 라우팅·Vision AI ③ BHI·배포 인프라. draw.io 다이어그램 3개 + 로컬 검증 결과(pytest 64/64, 실측/코드검증 구분) 포함 |
| [`docs/architecture/app-structure.md`](docs/architecture/app-structure.md) | 탭 · 라우터 · 레이어 · 오프라인 기록 · 출시된 앱과의 호환 |
| [`docs/BHI.md`](docs/BHI.md) | Bird Health Index 수식 (체중·식사·음수 가중치, 성장 단계별 수식, 5-tier 레벨) |
| [`docs/project-analysis-report.md`](docs/project-analysis-report.md) | 전체 프로젝트 분석 리포트 (모델·서비스·라우터·화면·데이터 스키마) |
| [`docs/development-logs/2026-04-18-mvvm-architecture-adoption.md`](docs/development-logs/2026-04-18-mvvm-architecture-adoption.md) | **MVVM 5-layer 도입** — 설계 결정, 레이어 계약, 리팩터링 패턴, 테스트 전략 |
| [`docs/development-logs/`](docs/development-logs/) | 60+ 개발 로그 (성능 최적화, RAG 업그레이드, App Store 3.1.1 대응, MVVM 전환 등) |
| [`docs/plans/`](docs/plans/) | 기획 문서 (AI 업그레이드 최종 설계, Monetization PRD, GraphRAG 평가) |
| [`CLAUDE.md`](CLAUDE.md) | Claude Code 작업 가이드 (아키텍처·컨벤션·커맨드) |
| [`LICENSE`](LICENSE) | Proprietary 라이선스 (Perch 독점 소유, 소스 열람만 허용) |

<br/>

## 📱 Download

<p align="center">
  <a href="https://apps.apple.com/br/app/%ED%8D%BC%EC%B9%98%EC%BC%80%EC%96%B4/id6758549078">
    <img src="https://developer.apple.com/assets/elements/badges/download-on-the-app-store.svg" width="180" alt="Download on the App Store" />
  </a>
</p>

<p align="center">
  <sub>Google Play: 출시 준비 중</sub>
</p>

<br/>

## 📜 License

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-Proprietary-red?style=flat-square" alt="License: Proprietary" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/Source-View_Only-lightgrey?style=flat-square" alt="Source-Available: View Only" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/Commercial_Use-Forbidden-critical?style=flat-square" alt="Commercial Use Forbidden" /></a>
</p>

이 프로젝트는 **Perch의 독점 소유 소프트웨어(Proprietary Software)** 입니다.

| 허용 | 금지 |
|---|---|
| ✅ 소스 코드 열람 | ❌ 상업적 사용 |
| ✅ 개인 학습 목적 fork | ❌ 복제·수정·재배포 |
| ✅ 참고·평가용 검토 | ❌ 서비스 호스팅·운영 |
|  | ❌ Perch 상표·로고 사용 |

전체 조항은 [`LICENSE`](LICENSE) 파일을 참조하세요. 라이선스 문의: [perch.ai.kr](https://perch.ai.kr)

### 서드파티 자산

| 자산 | 라이선스 |
|---|---|
| [Pretendard](https://github.com/orioncactus/pretendard) v1.3.9 (Regular·Medium·SemiBold·Bold) | SIL Open Font License 1.1 — [`assets/fonts/LICENSE-Pretendard.txt`](assets/fonts/LICENSE-Pretendard.txt) |

---

<p align="center">
  <sub>© 2025-2026 Perch. All rights reserved. · Made with 💛 for companion birds.</sub>
</p>
