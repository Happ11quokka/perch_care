/// 실제 라우트 트리를 가짜 데이터로 띄우는 준비. 레이아웃 검사와 큰 글씨 흐름 검사가 함께 쓴다.
// ignore_for_file: invalid_use_of_visible_for_testing_member
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_core/firebase_core.dart';
// ignore: depend_on_referenced_packages
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/repositories/health_state_repository.dart';
import 'package:perch_care/src/models/health_state.dart';
import 'package:perch_care/src/models/health_check_record.dart';
import 'package:perch_care/src/services/maps/map_links.dart';
import 'package:perch_care/src/models/account.dart';
import 'package:perch_care/src/models/app_feature.dart';
import 'package:perch_care/src/models/body_shape.dart';
import 'package:perch_care/src/models/food_label.dart';
import 'package:perch_care/src/models/friend.dart';
import 'package:perch_care/src/models/notification.dart';
import 'package:perch_care/src/models/photo_check.dart';
import 'package:perch_care/src/models/record_export.dart';
import 'package:perch_care/src/models/registered_food.dart';
import 'package:perch_care/src/models/shelter.dart';
import 'package:perch_care/src/models/shelter_reading.dart';
import 'package:perch_care/src/models/weight_record.dart';
import 'package:perch_care/src/repositories/external_app_repository.dart';
import 'package:perch_care/src/repositories/feature_switch_repository.dart';
import 'package:perch_care/src/repositories/food_label_repository.dart';
import 'package:perch_care/src/repositories/record_export_repository.dart';
import 'package:perch_care/src/repositories/registered_food_repository.dart';
import 'package:perch_care/src/repositories/shelter_repository.dart';
import 'package:perch_care/src/models/ai_quota.dart';
import 'package:perch_care/src/models/first_use.dart';
import 'package:perch_care/src/models/hospital.dart';
import 'package:perch_care/src/models/notification_settings.dart';
import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/models/visit_summary.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/providers/service_providers.dart';
import 'package:perch_care/src/repositories/ai_quota_repository.dart';
import 'package:perch_care/src/repositories/auth_repository.dart';
import 'package:perch_care/src/repositories/health_check_repository.dart';
import 'package:perch_care/src/repositories/hospital_repository.dart';
import 'package:perch_care/src/repositories/location_repository.dart';
import 'package:perch_care/src/repositories/notification_repository.dart';
import 'package:perch_care/src/repositories/notification_settings_repository.dart';
import 'package:perch_care/src/repositories/pet_repository.dart';
import 'package:perch_care/src/repositories/report_share_repository.dart';
import 'package:perch_care/src/repositories/weight_repository.dart';
import 'package:perch_care/src/screens/hospital/hospital_map_canvas.dart';
import 'package:perch_care/src/services/api/token_service.dart';
import 'package:perch_care/src/services/firebase/firebase_init.dart';
import 'package:perch_care/src/services/storage/local_image_storage_service.dart';
import 'package:perch_care/src/theme/app_theme.dart';
import 'package:perch_care/src/view_models/first_use/first_use_view_model.dart';
import 'package:perch_care/src/view_models/pet/active_pet_view_model.dart';
import 'package:perch_care/src/view_models/pet/pet_list_view_model.dart';

import '../../support/fake_consultations.dart';
import '../../support/fake_friends.dart';
import '../../support/fake_usage_stats.dart';
import '../support/fake_hospital_map.dart';
import '../support/first_use_fakes.dart';

class _ImageMock extends Mock implements LocalImageStorageService {}

class _AuthMock extends Mock implements AuthRepository {}

class _PetMock extends Mock implements PetRepository {}

/// 기기에만 저장하는 체중.
class _Weights extends Fake implements WeightRepository {
  _Weights(this.world);

  final LayoutWorld world;

  @override
  Future<List<WeightRecord>> fetchLocal({required String petId}) async =>
      [...world.weights.where((w) => w.petId == petId)];

  @override
  Future<List<WeightRecord>> fetchAll({required String petId}) =>
      fetchLocal(petId: petId);

  @override
  Future<double?> breedStartWeight(String breedId) async => 60;

  @override
  Future<WeightRecord> saveRecord(WeightRecord record) async {
    final saved = record.copyWith(
      id: 'weight-${world.weights.length}',
      date: DateUtils.dateOnly(record.date),
      createdAt: DateTime.now(),
    );
    world.weights.add(saved);
    return saved;
  }
}

/// 사진을 고르면 [LayoutWorld.checked]를 돌려준다.
class _PhotoChecks extends Fake implements HealthCheckRepository {
  _PhotoChecks(this.world);

  final LayoutWorld world;

  @override
  Future<Uint8List?> recoverPhoto(String petId) async => null;

  @override
  Future<Uint8List?> pickPhoto(String petId, {required bool fromCamera}) async =>
      base64Decode(_onePixel);

  @override
  Future<PhotoCheckOutcome> checkPhoto({
    required String petId,
    required Uint8List imageBytes,
    required String language,
    PhotoTarget? target,
  }) async =>
      world.photoOutcome;

  @override
  Future<List<HealthCheckRecord>> loadHistory(String petId) async =>
      [layoutPhotoCheck];
}

class _Foods extends Fake implements RegisteredFoodRepository {
  _Foods(this.foods);

  final List<RegisteredFood> foods;

  @override
  Future<List<RegisteredFood>> fetchLocal() async => foods;

  @override
  Future<List<RegisteredFood>> fetchAll() async => foods;
}

/// 성분표 사진에서 단백질과 열량만 읽힌다.
class _Labels extends Fake implements FoodLabelRepository {
  static const _usage = FoodLabelUsage(dailyLimit: 3, remaining: 2);

  @override
  Future<FoodLabelUsage> fetchUsage() async => _usage;

  @override
  Future<Uint8List?> pickPhoto({required bool fromCamera}) async =>
      base64Decode(_onePixel);

  @override
  Future<FoodLabelReading> read(Uint8List photo) async =>
      const FoodLabelRead(_usage, {
        Nutrient.protein: NutrientAmount(18, NutrientBound.min),
        Nutrient.energy: NutrientAmount(3.5),
      });
}

class _Exports extends Fake implements RecordExportRepository {
  _Exports(this.world);

  final LayoutWorld world;

  /// 해가 달라 가장 긴 기간이 나온다.
  @override
  Future<Map<ExportItem, DateTime>> firstRecordDays(String petId) async =>
      {ExportItem.weight: DateTime(DateTime.now().year - 1, 11, 10)};

  @override
  Future<int> sendUnsent(RecordExportRequest request) async => 2;

  @override
  Future<File> createFile(
    RecordExportRequest request, {
    required DateTime today,
  }) async {
    world.exported.add(request);
    return File('export.pdf');
  }

  @override
  Future<void> discardFile({required bool mayBeReading}) async {}
}

class _Notifications extends Fake implements NotificationRepository {
  _Notifications(this.world);

  final LayoutWorld world;

  @override
  final ValueListenable<String?> currentUserId = ValueNotifier('layout-user');

  @override
  final ValueListenable<Set<String>> openedFromPush = ValueNotifier(const {});

  @override
  Future<List<AppNotification>> fetch({
    int? limit,
    bool unreadOnly = false,
  }) async =>
      world.notifications;

  @override
  Future<void> markAsRead(String id) async {}

  @override
  Stream<List<AppNotification>> subscribe() => const Stream.empty();
}

class _Shelters extends Fake implements ShelterRepository {
  _Shelters(this.world);

  final LayoutWorld world;

  @override
  bool get usesWifi => true;
  @override
  Future<List<Shelter>> getMine() async => [
        Shelter(
          id: 'shelter',
          serial: 'LOPI-0001',
          petIds: const ['layout-pet'],
          lastSeenAt: DateTime(2026, 12, 9, 9),
          batteryPercent: world.shelterBattery,
          firmware: '1.0.0',
          connected: world.shelterConnected,
          lowBattery: world.shelterBattery <= 20,
          todayCount: 3,
        ),
      ];

  @override
  Future<List<ShelterReading>> getReadings() async => [
        ...world.shelterReadings,
        ShelterReading(
          id: 'r1',
          shelterId: 'shelter',
          date: DateTime(2026, 12, 9),
          hour: 9,
          minute: 0,
          weight: 1038.6,
          petId: 'layout-pet',
        ),
        ShelterReading(
          id: 'r2',
          shelterId: 'shelter',
          date: DateTime(2026, 12, 9),
          hour: 10,
          minute: 0,
          weight: 1038.6,
          excluded: true,
        ),
      ];

  @override
  Future<List<ShelterQuestion>> getQuestions() async => world.shelterQuestions;

  @override
  Future<bool> sawFirstWeight(String petId, DateTime day) async => false;

  @override
  Future<void> rememberFirstWeight(String petId, DateTime day) async {}
}

class _Switches extends Fake implements FeatureSwitchRepository {
  _Switches(this.on);

  final Set<AppFeature> on;

  @override
  final Listenable userChanges = ValueNotifier(0);

  @override
  Future<Set<AppFeature>> lastKnown() async => on;

  @override
  Future<Set<AppFeature>> fetch() async => on;
}

class _NotificationSettingsMock extends Mock
    implements NotificationSettingsRepository {}

class _ReportShareMock extends Mock implements ReportShareRepository {}

class _HospitalMock extends Mock implements HospitalRepository {}

class _LocationMock extends Mock implements LocationRepository {}

class _AppsMock extends Mock implements ExternalAppRepository {}

final layoutPet = Pet(
  id: 'layout-pet',
  userId: 'layout-user',
  name: 'Bird layout-pet',
  species: 'bird',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

final layoutPhotoCheck = HealthCheckRecord(
  id: 'check-1',
  petId: 'layout-pet',
  mode: 'droppings',
  status: 'caution',
  checkedAt: DateTime(2026, 12, 9),
  result: const {
    'wording': 'observed',
    'target': 'droppings',
    'findings': [
      {'code': 'feces_yellow', 'observation': 'The droppings look yellow'},
    ],
  },
);

const _onePixel =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

/// 이 파일의 가짜 데이터에서 사용자가 쓴 글.
bool isLayoutUserText(String text) =>
    text.contains('www') || text.contains('Bird layout-pet');

/// 화면이 쓰는 가짜 서버와 휴대폰. 흐름을 따라가면 여기 쌓인다.
class LayoutWorld {
  LayoutWorld({
    this.firstUseStep,
    this.firstUse,
    this.questionsLeft = 27,
    this.features = const {AppFeature.shelter},
    this.health,
    this.foods,
  });

  /// 처음 쓰는 흐름의 이 단계에 멈춰 있다.
  final FirstUseStep? firstUseStep;

  /// 처음 쓰는 흐름을 실제로 나아간다. 아직 새가 없다.
  final FakeFirstUseRepository? firstUse;
  late final pets = [if (firstUse == null) layoutPet];
  final int questionsLeft;
  final Set<AppFeature> features;

  /// 건강 상태. null이면 연결이 없는 것과 같다.
  final LayoutHealth? health;

  /// 등록해 둔 사료. null이면 이 휴대폰에 등록한 것만 있다.
  final List<RegisteredFood>? foods;
  final weights = <WeightRecord>[];

  bool shelterConnected = false;
  int shelterBattery = 12;
  List<ShelterReading> shelterReadings = const [];
  List<ShelterQuestion> shelterQuestions = const [];
  final exported = <RecordExportRequest>[];
  final consultations = _consultations();

  /// 처음 쓰는 흐름에서는 권한을 아직 묻지 않았다.
  late final notificationSettings =
      firstUse == null ? null : FakeNotificationSettingsRepository();
  PhotoCheckOutcome photoOutcome = PhotoChecked(layoutPhotoCheck);
  final apps = _AppsMock();
  final friends = FakeFriends()
    ..codes['7K3M'] =
        const FoundPerson(name: 'Juno', relation: FriendRelation.none)
    ..now = const Friends(
      friends: [
        Friend(id: 'mina', name: 'Mina', streak: 128, recordedToday: null),
        Friend(
          id: 'juno',
          name: 'Juno',
          streak: 3,
          state: FriendState.changed,
        ),
      ],
      requests: [PersonName(id: 'r1', name: 'Mina')],
    );
  final notifications = [
    AppNotification(
      id: 'n1',
      userId: 'layout-user',
      title: _longLine,
      message: _longLine,
      timestamp: DateTime(2026, 12, 9),
      data: const {'type': 'reminder'},
    ),
  ];
}

/// 알림 하나를 정해 보여 주고, 표시하면 그 상태가 되는 건강 상태.
class LayoutHealth extends Fake implements HealthStateRepository {
  LayoutHealth(this.world);

  final List<WeightRecord> Function() world;
  HealthNotice? notice;
  BirdCare? care;
  List<DateTime> visits = [];
  bool ended = false;
  BodyShape bodyShape = const BodyShape();

  @override
  final Listenable recordsArrived = ValueNotifier(0);

  @override
  Future<AlertLimits?> alertLimits(String petId) async => null;

  @override
  Future<HealthState?> fetch(String petId) async => HealthState(
        petId: petId,
        message:
            notice == null ? HealthMessage.stable : HealthMessage.changed,
        notice: notice,
        eatingButLosing: notice == HealthNotice.bigDrop,
        // 서버처럼 몇 달 전과 견준 알림에는 평소와의 차이가 없다.
        changeFromUsual: notice == HealthNotice.lighterThanBefore ||
                notice == HealthNotice.slowlyLosing
            ? null
            : -0.12,
        changeFromMonthsAgo: -0.12,
        comparedMonths: 12,
        droppedOn: DateTime(2026, 9, 1),
        checkWeight: (date: DateTime(2026, 12, 9), weight: 1040.4),
        asksIfCareEnded: care != null,
        endedCare: [
          if (ended)
            (
              state: CareState.plannedLoss,
              since: DateTime(2026, 11, 20),
              until: DateTime(2026, 12, 1),
            ),
        ],
        vetVisits: visits,
        visitResetsUsual: true,
        growthStage: 'post_growth',
        care: care,
        bodyShape: bodyShape,
        lastWeight: world().lastOrNull?.weight,
        lastWeightDate: world().lastOrNull?.date,
        limits: AlertLimits(asOf: DateTime.now()),
      );

  @override
  Future<void> setCare(String petId, CareState? state, DateTime since) async {
    care = state == null ? null : (state: state, since: since);
  }

  @override
  Future<void> markVetVisit(String petId, DateTime day) async => visits = [day];

  @override
  Future<void> forgetVetVisit(String petId, DateTime day) async => visits = [];

  @override
  Future<void> forgetCare(String petId, {DateTime? since}) async =>
      since == null ? care = null : ended = false;
}

const _longLine = 'Weigh at the same time every morning before the first meal';

FakeConsultations _consultations() => FakeConsultations()
  ..messagePage = 4
  ..stored.add(
    conversationJson(
      'layout-old',
      {'layout-pet': 'Bird layout-pet', null: 'Deleted bird'},
      title: 'w' * 50,
      messages: [
        for (var i = 0; i < 6; i++) questionJson('old$i', _longLine),
      ],
      at: '2025-12-09T01:00:00Z',
      canContinue: false,
    ),
  )
  ..stored.add(
    conversationJson(
      'layout-chat',
      {'layout-pet': 'Bird layout-pet'},
      messages: [
        questionJson('q1', 'Why did the weight change over the last few days?'),
        answerJson(
          'a1',
          answer: {
            'headline': 'The last weights are lower than the ones before',
            'from_records': [
              {
                'bird_id': 'layout-pet',
                'name': 'Bird layout-pet',
                'lines': [_longLine],
              },
            ],
            'care': [_longLine],
            'see_vet': [_longLine],
          },
          records: [
            recordsJson(
              'layout-pet',
              'Bird layout-pet',
              weights: [1040.4, 1039.2, 1038.6],
              mealDays: 5,
              memo: 'memo',
              compared: 'changed',
            ),
          ],
        ),
        questionJson('q2', 'w' * 60, state: 'unanswered'),
      ],
    ),
  );

final _visitSummary = VisitSummary(
  birdName: 'Bird layout-pet',
  birdFacts: const ['Green-cheeked Conure', 'Born 2024-10-18 (2 years old)', 'Male'],
  start: DateTime(2026, 11, 10),
  end: DateTime(2026, 12, 9),
  weights: [
    for (final (day, weight, count) in const [
      (0, 1040.4, 1),
      (12, 1040.1, 1),
      (29, 1038.6, 3),
    ])
      VisitWeightDay(
        date: DateTime(2026, 11, 10 + day),
        weight: weight,
        measurementCount: count,
      ),
  ],
  photoChecks: [
    VisitPhotoCheck(
      date: DateTime(2026, 12, 9),
      target: 'Droppings',
      lines: const ['There are bits that look like food in the droppings'],
    ),
  ],
  memos: [
    VisitMemo(date: DateTime(2026, 12, 8), mood: 'Lively', memo: 'w' * 60),
  ],
);

final _hospitals = HospitalDirectory(
  receivedAt: DateTime(2026, 12, 9, 9, 41),
  hospitals: [
    Hospital(
      id: 'h1',
      name: '24시 서울종합동물의료센터 영등포타임스퀘어점',
      region: HospitalRegion.seoul,
      address: '서울특별시 영등포구 영등포동4가 442 타임스퀘어 B1F B104호',
      addressComplete: true,
      location: const GeoPoint(37.517, 126.903),
      phone: '02-0000-0000',
      open24h: true,
      hoursText: '월~금 09:00-19:00 / 토·일·공휴일 09:00-18:00 / 명절 휴무',
      status: HospitalStatus(
        state: HospitalOpenState.closed,
        today: const HospitalDayHours(
          open: '18:00',
          close: '02:00',
          breaks: [(start: '20:00', end: '21:00')],
        ),
        isHoliday: true,
        nextOpenAt: DateTime.utc(2027, 1, 11),
      ),
    ),
    const Hospital(id: 'h2', name: '이름만 아는 동물병원'),
    Hospital(
      id: 'h3',
      name: '전화로 확인한 조류특수동물의료센터 해운대센텀점',
      region: HospitalRegion.busan,
      phone: '051-0000-0000',
      confirmed: true,
      verifiedUntil: DateTime(2100),
      visitPolicy: HospitalVisitPolicy.sameDayCall,
      phoneConsult: true,
    ),
    for (final city in HospitalRegion.values)
      if (city.area == HospitalArea.chinese)
        Hospital(
          id: city.name,
          name: '${city.localName}珍禽異獸及寵物動物醫院',
          region: city,
          address: '香港 荃灣沙咀道186號維多利亞中心1樓102號舖',
          addressComplete: true,
          phone: '+86-18500000000',
          confirmed: true,
          verifiedUntil: DateTime(2100),
        ),
  ],
  attributions: const [
    HospitalAttribution(
      name: '전국동물등록대행기관표준데이터',
      url: 'https://example.com',
      license: '공공데이터포털 이용정책',
      licenseUrl: 'https://example.com/license',
      modified: true,
      usedFor: ['list', 'coordinates', 'phone'],
    ),
  ],
);

class _ActiveFixture extends ActivePetViewModel {
  _ActiveFixture(this.world);

  final LayoutWorld world;

  @override
  Future<Pet?> build() => SynchronousFuture(world.pets.firstOrNull);
}

class _ListFixture extends PetListViewModel {
  _ListFixture(this.world);

  final LayoutWorld world;

  @override
  Future<List<Pet>> build() => SynchronousFuture([...world.pets]);
}

class _FirstUseFixture extends FirstUseViewModel {
  _FirstUseFixture(this.step);

  final FirstUseStep? step;

  @override
  FirstUseStep? build() => step;

  @override
  Future<String?> suggestedNickname() async => 'Layout user';
}

class _QuotaFixture implements AiQuotaRepository {
  _QuotaFixture(this.remaining);

  final int remaining;

  @override
  Future<AiQuota> fetch() async => AiQuota(
        questions: MonthlyLimit(limit: 30, remaining: remaining),
        photos: const MonthlyLimit(limit: 10, remaining: 10),
        resetsAt: DateTime(2100),
      );
}

List<Override> _overrides(LayoutWorld world) {
  final images = _ImageMock();
  final auth = _AuthMock();
  final pets = _PetMock();
  final reports = _ReportShareMock();
  when(() => reports.fetchVetSummary(
        petId: any(named: 'petId'),
        until: any(named: 'until'),
      )).thenAnswer((_) async => _visitSummary);
  when(() => reports.shareVetSummary(
        petId: any(named: 'petId'),
        until: any(named: 'until'),
      )).thenAnswer((_) async => 'https://example.com');
  when(() => reports.unsentCount(any())).thenReturn(2);
  final hospitals = _HospitalMock();
  when(() => hospitals.fetchAll()).thenAnswer((_) async => _hospitals);
  when(() => hospitals.lastKnown()).thenAnswer((_) async => null);
  when(() => hospitals.prepareForOffline()).thenAnswer((_) async {});
  final location = _LocationMock();
  when(() => location.isAllowed()).thenAnswer((_) async => true);
  when(() => location.current())
      .thenThrow(const LocationException(LocationProblem.blocked));
  final notificationSettings = _NotificationSettingsMock();
  when(() => notificationSettings.fetch()).thenAnswer(
    (_) async => NotificationSettings(
      enabled: NotificationToggle.values.toSet(),
      reminderTime: const TimeOfDay(hour: 20, minute: 0),
    ),
  );
  when(() => notificationSettings.permission())
      .thenAnswer((_) async => PushPermission.denied);
  when(() => images.getImage(
        ownerType: any(named: 'ownerType'),
        ownerId: any(named: 'ownerId'),
      )).thenAnswer((_) async => null);
  const account = Account(
    id: 'layout-user',
    nickname: 'Layout user',
    email: 'layout-user@example.com',
    hasPassword: true,
    linked: [
      LinkedAccount(
        id: 'layout-google',
        provider: SocialProvider.google,
        email: 'layout-user@example.com',
      ),
    ],
  );
  when(() => auth.sendUnsentRecords()).thenAnswer((_) async => 2);
  when(() => auth.fetchAccount()).thenAnswer((_) async => account);
  when(() => auth.localAccount()).thenAnswer((_) async => account);
  when(() => pets.createPet(
        id: any(named: 'id'),
        name: any(named: 'name'),
        species: any(named: 'species'),
        breed: any(named: 'breed'),
        breedId: any(named: 'breedId'),
        birth: any(named: 'birth'),
        gender: any(named: 'gender'),
        adoptionDate: any(named: 'adoptionDate'),
      )).thenAnswer((_) async {
    world.pets.add(layoutPet);
    return layoutPet;
  });
  when(() => pets.upsertLocalCache(any())).thenAnswer((_) async {});
  when(() => pets.getLocalPets()).thenAnswer((_) async => []);
  when(() => world.apps.installedMapApps())
      .thenAnswer((_) async => {MapApp.kakao});
  when(() => world.apps.dial(any())).thenAnswer((_) async => true);
  return [
    localImageStorageServiceProvider.overrideWithValue(images),
    authRepositoryProvider.overrideWithValue(auth),
    petRepositoryProvider.overrideWithValue(pets),
    weightRepositoryProvider.overrideWithValue(_Weights(world)),
    consultationRepositoryProvider.overrideWithValue(world.consultations),
    aiQuotaRepositoryProvider.overrideWithValue(_QuotaFixture(world.questionsLeft)),
    healthCheckRepositoryProvider.overrideWithValue(_PhotoChecks(world)),
    foodLabelRepositoryProvider.overrideWithValue(_Labels()),
    recordExportRepositoryProvider.overrideWithValue(_Exports(world)),
    friendRepositoryProvider.overrideWithValue(world.friends),
    shelterRepositoryProvider.overrideWithValue(_Shelters(world)),
    featureSwitchRepositoryProvider
        .overrideWithValue(_Switches(world.features)),
    externalAppRepositoryProvider.overrideWithValue(world.apps),
    reportShareRepositoryProvider.overrideWithValue(reports),
    hospitalRepositoryProvider.overrideWithValue(hospitals),
    locationRepositoryProvider.overrideWithValue(location),
    mapRepositoryProvider.overrideWithValue(FakeMaps()),
    hospitalMapCanvasProvider.overrideWithValue(FakeHospitalMap.new),
    notificationRepositoryProvider.overrideWithValue(_Notifications(world)),
    usageStatsRepositoryProvider.overrideWithValue(FakeUsageStats()),
    notificationSettingsRepositoryProvider
        .overrideWithValue(world.notificationSettings ?? notificationSettings),
    if (world.foods case final foods?)
      registeredFoodRepositoryProvider.overrideWithValue(_Foods(foods)),
    if (world.health case final health?)
      healthStateRepositoryProvider.overrideWithValue(health),
    activePetViewModelProvider.overrideWith(() => _ActiveFixture(world)),
    petListViewModelProvider.overrideWith(() => _ListFixture(world)),
    if (world.firstUse case final firstUse?)
      firstUseRepositoryProvider.overrideWithValue(firstUse)
    else
      firstUseViewModelProvider
          .overrideWith(() => _FirstUseFixture(world.firstUseStep)),
  ];
}

ProviderContainer layoutContainer(
  LayoutWorld world, [
  List<Override> extra = const [],
]) {
  final container =
      ProviderContainer(overrides: [..._overrides(world), ...extra]);
  addTearDown(container.dispose);
  return container;
}

Widget layoutApp(
  GoRouter router, {
  required String language,
  required double scale,
  required ProviderContainer container,
}) {
  return UncontrolledProviderScope(
    container: container,
    child: MaterialApp.router(
      routerConfig: router,
      theme: AppTheme.light,
      locale: Locale(language),
      supportedLocales: const [Locale('ko'), Locale('en'), Locale('zh')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
          disableAnimations: true,
        ),
        child: child!,
      ),
    ),
  );
}

Future<void> layoutFrames(WidgetTester tester, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// flutter_test 기본 Ahem 폰트는 모든 글리프가 1em 정사각형이라 실제보다 훨씬
/// 넓게 측정된다. 앱이 번들하는 Pretendard(assets/fonts)를 그대로 등록해 실기기와
/// 같은 글자 폭으로 레이아웃을 잰다. 번들 자산을 읽지 못하면 macOS 시스템 폰트로
/// 폴백한다.
const _bundledFonts = [
  'assets/fonts/Pretendard-Regular.otf',
  'assets/fonts/Pretendard-Medium.otf',
  'assets/fonts/Pretendard-SemiBold.otf',
  'assets/fonts/Pretendard-Bold.otf',
];

const _systemFontCandidates = [
  '/System/Library/Fonts/AppleSDGothicNeo.ttc',
  '/System/Library/Fonts/Supplemental/AppleGothic.ttf',
];

bool realFontLoaded = false;

Future<void> _loadRealFont() async {
  try {
    final loader = FontLoader('Pretendard');
    for (final asset in _bundledFonts) {
      loader.addFont(rootBundle.load(asset));
    }
    await loader.load();
    realFontLoaded = true;
    return;
  } catch (_) {
    // 번들 자산을 읽을 수 없는 환경 → 시스템 폰트 폴백
  }
  for (final path in _systemFontCandidates) {
    final file = File(path);
    if (!file.existsSync()) continue;
    final bytes = await file.readAsBytes();
    final loader = FontLoader('Pretendard')
      ..addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
    realFontLoaded = true;
    return;
  }
}

Future<void> setUpLayoutTests() async {
  registerFallbackValue(DateTime(2026));
  registerFallbackValue(layoutPet);
  registerFallbackValue(_hospitals.hospitals.first);
  registerFallbackValue(MapApp.kakao);
  await _loadRealFont();
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
  // AppRouter는 Firebase를 쓸 수 있을 때만 FirebaseAnalyticsObserver를 등록한다.
  // 실제 앱과 같은 구성(관찰자 포함)으로 검사하기 위해 core mock을 초기화한다.
  setupFirebaseCoreMocks();
  await Firebase.initializeApp();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/firebase_analytics'),
    (_) async => null,
  );
  FirebaseInit.setAvailableForTest(value: true);
  FlutterSecureStorage.setMockInitialValues({});
  await TokenService.instance.init();
  dotenv.testLoad(fileInput: 'API_BASE_URL=https://layout.invalid/api/v1');
}
