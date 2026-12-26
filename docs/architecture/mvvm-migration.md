# MVVM 5-Layer Migration

> Riverpod 기반 "부분 MVVM"(Provider + Service 싱글턴 직접 호출 혼재)에서 표준 MVVM 5-layer 구조로의 점진 승격. 핵심 도메인(pet / home / weight / food / water) 우선 전환 완료.
>
> **갱신** — 2026-12. 2026-04~05의 전환 기록이다. 아래의 체중 상세 화면은 2026-12 개편에서 없어졌다. 지금의 화면과 도메인은 [app-structure.md](app-structure.md)를 본다.

## Key Contributions

**설명**
ViewModel ↔ Repository 계층 격리로 View가 Service 싱글턴을 직접 호출하지 않는 표준 MVVM 구조로 전환했다. 마이그레이션을 진행한 이유는 다음 다섯 가지다.

1. **테스트 용이성** — ViewModel은 Repository만 mock하면 순수 단위 테스트 가능. Service 싱글턴 mocking이 까다로웠던 이전 구조 대비 명확한 개선.
2. **레이어 격리** — ViewModel이 Repository에만 의존하므로 백엔드 API 변경이 View에 직접 전파되지 않는다.
3. **연관 데이터 자동 갱신** — 저장/삭제 성공 시 `ref.invalidate(relatedViewModelProvider)` 한 줄로 모든 watcher 동기화.
4. **오프라인 큐 통합** — Repository 내부에서 `SyncService` 자동 처리. Screen 코드에서 `SyncService.instance.enqueue()` 직접 호출 패턴 제거(Phase 3 일괄 정리).
5. **공통 비동기 처리** — `AsyncViewModel.runLoad()` 헬퍼로 로딩·에러·`AsyncValue.copyWithPrevious` 자동화.

**사용 기술 스택**
flutter_riverpod 2.6.1 (`AsyncNotifier`), Repository 추상화 + Impl, `xxxRepositoryProvider` DI, `AsyncValue.guard`, `AsyncValue.copyWithPrevious`, `SaveOutcome { online, offline }` enum.

**트러블슈팅**

*문제*: AI에게 마이그레이션을 맡기고 단위 테스트만 보고 배포한 게 화근이었다. 체중 차트 페이지(`weight_detail_screen.dart`)에서 상단 셀렉터로 다른 펫을 누르면 **선택 직후 자동으로 이전 펫으로 원복**되어, 사용자는 프로필 화면을 우회해 펫을 바꿔야 했다. 원인은 이 화면만 마이그레이션 전 패턴(`StatefulWidget + setState + activePetProvider watch` 혼용)으로 남아 있었기 때문 — `build()` 내부의 자동 동기화 블록이 race를 일으킨다.

```dart
final activePet = ref.watch(activePetProvider).valueOrNull;
if (activePet != null && activePet.id != _activePetId) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    _switchPet(activePet);  // ← provider 값으로 강제 동기화
  });
}
```

`_switchPet()`이 `_activePetId`를 새 펫으로 setState하지만, 다음 rebuild의 `ref.watch(activePetProvider)`는 여전히 이전 값을 반환(`setActivePet()` 후 invalidate 누락) → 위 블록이 `_switchPet(이전펫)`을 다시 호출해 원복.

*해결법*:
- **즉시 패치** — `_switchPet()` 끝에 `ref.invalidate(activePetProvider)` 한 줄 추가.
- **MVVM 완성 (권장)** — `_activePetId` local state 제거, `activePetViewModelProvider.notifier.setActive(petId)` 호출로 race 여지 자체 제거.

*정합성 개선*: ① 마이그레이션 화면마다 펫 전환·오프라인 저장 수동 dogfooding 체크리스트, ② `ConsumerStatefulWidget + local state + provider watch` 혼용 패턴을 코드 리뷰 차단 항목 등록, ③ 도메인별 마이그레이션 상태를 CLAUDE.md "전환 현황" 표로 영구 추적.

---

## 1. 5-Layer 구조 (After)

```mermaid
flowchart LR
    View["View<br/>ConsumerWidget"]
    VM["ViewModel<br/>AsyncNotifier&lt;T&gt;<br/>runLoad"]
    Repo["Repository<br/>abstract + Impl"]
    Svc["Service<br/>(API client)"]
    Local["LocalDataSource<br/>(prefs / SQLite)"]
    Model[("Model<br/>POJO")]

    View -- "ref.watch / ref.read.notifier" --> VM
    VM -- "ref.read(repoProvider)" --> Repo
    Repo --> Svc
    Repo --> Local
    Svc --> Model
    Local --> Model

    classDef view fill:#E0F0FF,stroke:#0066CC
    classDef vm fill:#FFE4B5,stroke:#FF9A42
    classDef repo fill:#FFF8E7,stroke:#FF9A42
    classDef svc fill:#E8F5E9,stroke:#2E7D32
    class View view
    class VM vm
    class Repo repo
    class Svc,Local svc
```

## 2. 펫 전환 버그 — 현재 흐름(잘못된 동작)

```mermaid
sequenceDiagram
    autonumber
    actor U as 사용자
    participant V as weight_detail_screen<br/>(StatefulWidget)
    participant SW as _switchPet()
    participant State as setState<br/>(_activePetId)
    participant P as activePetProvider
    participant API as PetService

    U->>V: 펫 셀렉터 → 다른 펫 탭
    V->>SW: _switchPet(newPet)
    SW->>State: _activePetId = newPet.id
    SW->>API: setActivePet(newPet.id) (fire-and-forget)

    Note over V: rebuild

    V->>P: ref.watch(activePetProvider)
    P-->>V: 이전 펫 (invalidate 누락)
    Note over V: activePet.id != _activePetId<br/>→ if 블록 true

    V->>SW: PostFrameCallback에서<br/>_switchPet(이전 펫) 재호출
    SW->>State: _activePetId = 이전 펫.id
    V-->>U: UI가 이전 펫으로 원복
```

## 3. 해결 후 흐름 (MVVM 완성)

```mermaid
sequenceDiagram
    autonumber
    actor U as 사용자
    participant V as weight_detail_screen<br/>(ConsumerWidget)
    participant VM as activePetViewModel
    participant Repo as PetRepository
    participant API as PetService

    U->>V: 펫 셀렉터 → 다른 펫 탭
    V->>VM: ref.read(...notifier).setActive(petId)
    VM->>Repo: setActivePet(petId)
    Repo->>API: PUT /pets/{id}/activate
    API-->>Repo: PetResponse
    Repo-->>VM: success
    VM->>VM: state = AsyncValue.data(newPet)
    Note over VM: 모든 watcher 자동 갱신
    V-->>U: 차트가 새 펫 데이터로 즉시 변경
```

---

## 도메인 전환 현황

2026-05에는 pet, home, weight, food, water를 옮겼고 체중 상세 화면이 남아 있었다. 2026-12 개편으로 남은 화면을 모두 새 구조로 만들면서 전환이 끝났다. 분야별 Repository와 ViewModel은 [app-structure.md](app-structure.md)에 있다.

## 레이어 계약의 세부 규칙과 예외

- 서버의 상태 코드와 연결 오류는 Repository가 도메인 예외로 바꾼다(`WrongCode`, `PhotoRefused`, `ReportLimitReached`). 화면과 ViewModel은 문구를 고르는 `ErrorHandler`에 넘길 때 말고는 `ApiException`을 보지 않는다.
- 모델은 `lib/src/models/`에 두고 서비스를 import하지 않는다.

서비스나 플러그인을 바로 불러도 되는 것:

| 무엇 | 어디서 | 까닭 |
|---|---|---|
| `AnalyticsService` | ViewModel, 화면 | 결과를 기다리지 않고 화면의 상태도 바꾸지 않는다 |
| 공유 시트, 링크 열기, 사진 고르기 | 화면 | 시스템 창을 띄우는 일이라 화면의 일이다 |
| 휴대폰에 둔 사진(`LocalImageStorageService`) | ViewModel | `localImageStorageServiceProvider`로 바꿔 끼울 수 있다 |
| 서버에 올린 사진(`ServerPhoto`) | 화면 | `NetworkImage`처럼 `Image`에 넘기는 `ImageProvider`이고, 화면이 그릴 때 받는다 |
| 시작 절차 | `splash_screen.dart`, `onboarding_screen.dart` | 서비스 자체를 준비한다 |
| 가상 쉼터(`VirtualShelter`) | `shelter_device_screen.dart`, `virtual_shelter_panel.dart` | 시험용 기기를 손으로 움직이는 칸이다 |
| 상태가 없는 한 번의 요청 | 화면 → Repository (`hospital_actions.dart`, `angbaksa_home_screen.dart`) | 화면에 남길 상태가 없다 |

## 핵심 파일

- `lib/src/view_models/base/async_view_model.dart` — `runLoad` 헬퍼
- `lib/src/repositories/` — 도메인별 Repository 추상 + Impl
- `lib/src/providers/repository_providers.dart` — DI
- `lib/src/view_models/` — 도메인별 ViewModel (pet/, records/, angbaksa/ 등)
- `test/view_models/pet/pet_list_view_model_test.dart` — Repository mock 단위 테스트 예시

**관련**: [use-case-diagrams.md](use-case-diagrams.md), [sequence-diagrams.md](sequence-diagrams.md)
