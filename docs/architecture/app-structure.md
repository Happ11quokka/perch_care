# 앱 구조

> 2026-12 개편 뒤의 Flutter 앱. 레이어 규칙을 정한 과정은 [mvvm-migration.md](mvvm-migration.md)에 있다.

## 탭과 라우터

탭은 셋이고 순서와 경로는 `lib/src/router/app_tab.dart`의 `AppTab`이 정한다.

| 탭 | 경로 | 첫 화면 |
|---|---|---|
| 앵박사 (시작 탭) | `/angbaksa` | 오늘의 말, 질문 입력, 병원·사진·지난 대화 |
| 기록 | `/records` | 오늘의 체중 → 사료 → 메모, 캘린더, 그래프 |
| 프로필 | `/profile` | 새, 친구, 쉼터, 설정 |

- 화면을 더할 때는 `lib/src/router/routes/`의 분야 파일 하나만 고친다. 새 이름과 경로도 그 파일에 둔다.
- 알림을 누르면 열 곳은 `notification_navigation.dart`의 `notificationLocation`이 `data`의 `type`으로 정한다. 출시된 서버가 이미 보낸 종류도 계속 읽는다.
- 주간 요약 알림은 기록 탭의 날짜 상세에 있는 그래프를 연다. 오늘 체중이 없으면 캘린더가 잠겨 있으므로 체중부터 재게 하고, 재면 이어서 그래프를 연다.
- 기능 스위치(`AppFeature`)가 꺼진 기능은 `feature_guard.dart`가 시작 탭으로 돌려보낸다.

## 레이어

View → ViewModel → Repository → Service·기기 저장소. ViewModel은 Repository만 부르고, Repository DI는 `lib/src/providers/repository_providers.dart`에 있다.

| 분야 | Repository | 주요 ViewModel |
|---|---|---|
| 새 | `PetRepository`, `BreedRepository` | `PetListViewModel`, `ActivePetViewModel`, `BirdRegistrationViewModel`, `BirdProfileViewModel` |
| 기록 | `WeightRepository`, `MealRepository`, `RegisteredFoodRepository`, `DailyRecordRepository`, `CalendarRepository` | `RecordsHomeViewModel`, `WeightAddViewModel`, `MealAddViewModel`, `DailyNoteViewModel`, `DayEditViewModel` |
| 건강 상태 | `HealthStateRepository` | `HealthStateViewModel` |
| 앵박사 | `ConsultationRepository`, `AiQuotaRepository` | `BirdTodayViewModel`, `ConversationViewModel`, `AiQuotaViewModel` |
| 사진 확인 | `HealthCheckRepository` | `PhotoCheckViewModel`, `BirdPhotoChecksViewModel` |
| 병원 | `HospitalRepository`, `LocationRepository` | `HospitalSearchViewModel` |
| 친구·쉼터 | `FriendRepository`, `ShelterRepository` | `FriendsViewModel`, `SheltersViewModel` |

다른 탭에 할 일을 부탁할 때는 `recordsRequestProvider`를 쓴다. 기록 탭이 그 새를 불러온 뒤 체중 시트, 다음 단계, 그래프 가운데 하나를 연다.

## 오프라인 기록

- 저장은 기기의 큐(`SyncService`)에 먼저 넣고 화면은 기다리지 않는다. Repository가 큐를 다루고 화면은 부르지 않는다.
- 큐의 항목에는 기록한 사용자가 적혀 있고, 그 사용자가 로그인했을 때만 보낸다.
- 연결 문제는 횟수를 세지 않는다. 서버가 거절한 것만 보관함(`sync_dead_letter`)으로 옮긴다.

## 출시된 앱(2.1.x)과의 호환

서버는 출시된 앱도 함께 쓴다. 앱에 화면이 없어도 다음은 지우지 않는다.

- **서버**: 음수(`water-records`), 일정(`schedules`), 하루치 사료(`food-records`), 옛 체중(`weights`), 건강 점수(`bhi`), 건강 변화 요약, 주간 인사이트, 옛 사진 분석과 대화, 건강 리포트 공유의 API와 데이터.
- **앱**: 업데이트한 휴대폰에 남아 있는 값을 읽는 코드.

| 저장소 키 | 하는 일 |
|---|---|
| `sync_queue`의 `food`, `water`, `weight` | 옛 API로 보낸다 (`FoodRecordService`, `WaterRecordService`, `WeightService.postQueuedByOldApp`) |
| `sync_dead_letter` | 출시된 앱이 스무 번 실패하고 멈춘 기록을 큐로 되돌린다 |
| `food_{새}_{날짜}`, `water_{새}_{날짜}` | 올린 적이 없으면 새마다 한 번 올린다 |
| `chat_history_{새}` | 지난 대화로 서버에 옮긴다 (`PhoneConversations`) |
| `local_weight_records`, `local_pet_profiles`, `local_active_pet_id`, `app_locale`, 토큰 | 그대로 읽는다 |

`test/services/released_app_data_test.dart`가 출시된 앱이 적은 글자 그대로에서 시작해 이것을 확인한다.
