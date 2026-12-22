// F09 회귀 가드: 작은 화면(en 320×568, 1.0x)과 접근성 큰 글자(ko 390×844, 2.0x)에서
// 주요 화면이 RenderFlex overflow 없이 레이아웃되는지 확인한다.
//
// 2026-09-09 감사에서 실제로 overflow가 재현된 7개 라우트를 실제 AppRouter 라우트 트리
// (쉘 포함)로 띄운다. 외부 데이터/네이티브 서비스만 mock으로 대체한다.
// ignore_for_file: invalid_use_of_visible_for_testing_member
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
import 'package:firebase_core_platform_interface/test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/models/account.dart';
import 'package:perch_care/src/models/ai_health_check.dart';
import 'package:perch_care/src/models/ai_quota.dart';
import 'package:perch_care/src/models/bhi_result.dart';
import 'package:perch_care/src/models/first_use.dart';
import 'package:perch_care/src/models/hospital.dart';
import 'package:perch_care/src/models/notification_settings.dart';
import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/models/visit_summary.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/providers/service_providers.dart';
import 'package:perch_care/src/repositories/ai_quota_repository.dart';
import 'package:perch_care/src/repositories/auth_repository.dart';
import 'package:perch_care/src/repositories/food_repository.dart';
import 'package:perch_care/src/repositories/health_check_repository.dart';
import 'package:perch_care/src/repositories/hospital_repository.dart';
import 'package:perch_care/src/repositories/location_repository.dart';
import 'package:perch_care/src/repositories/notification_repository.dart';
import 'package:perch_care/src/repositories/notification_settings_repository.dart';
import 'package:perch_care/src/repositories/pet_repository.dart';
import 'package:perch_care/src/repositories/report_share_repository.dart';
import 'package:perch_care/src/repositories/water_repository.dart';
import 'package:perch_care/src/repositories/weight_repository.dart';
import 'package:perch_care/src/router/app_router.dart';
import 'package:perch_care/src/router/route_helpers.dart';
import 'package:perch_care/src/router/route_paths.dart';
import 'package:perch_care/src/router/routes/auth_routes.dart';
import 'package:perch_care/src/router/routes/first_use_routes.dart';
import 'package:perch_care/src/router/routes/health_routes.dart';
import 'package:perch_care/src/screens/signup/signup_code_screen.dart';
import 'package:perch_care/src/services/api/token_service.dart';
import 'package:perch_care/src/services/firebase/firebase_init.dart';
import 'package:perch_care/src/services/storage/local_image_storage_service.dart';
import 'package:perch_care/src/theme/app_theme.dart';
import 'package:perch_care/src/view_models/first_use/first_use_view_model.dart';
import 'package:perch_care/src/view_models/home/home_state.dart';
import 'package:perch_care/src/view_models/home/home_view_model.dart';
import 'package:perch_care/src/view_models/pet/active_pet_view_model.dart';
import 'package:perch_care/src/view_models/pet/pet_list_view_model.dart';

import '../../support/fake_consultations.dart';

class _ImageMock extends Mock implements LocalImageStorageService {}

class _AuthMock extends Mock implements AuthRepository {}

class _PetMock extends Mock implements PetRepository {}

class _FoodMock extends Mock implements FoodRepository {}

class _WaterMock extends Mock implements WaterRepository {}

class _WeightMock extends Mock implements WeightRepository {}

class _HealthMock extends Mock implements HealthCheckRepository {}

class _NotificationSettingsMock extends Mock
    implements NotificationSettingsRepository {}

class _ReportShareMock extends Mock implements ReportShareRepository {}

class _HospitalMock extends Mock implements HospitalRepository {}

class _LocationMock extends Mock implements LocationRepository {}

class _NotificationMock extends Mock implements NotificationRepository {}

final _pet = Pet(
  id: 'layout-pet',
  userId: 'layout-user',
  name: 'Bird layout-pet',
  species: 'bird',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

const _longLine = 'Weigh at the same time every morning before the first meal';

final _consultations = FakeConsultations()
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

final _bhi = BhiResult(
  bhiScore: 72,
  weightScore: 45,
  foodScore: 17,
  waterScore: 10,
  wciLevel: 3,
  targetDate: DateTime(2026),
  hasWeightData: true,
  hasFoodData: true,
  hasWaterData: true,
);

class _ActiveFixture extends ActivePetViewModel {
  @override
  Future<Pet?> build() => SynchronousFuture(_pet);
}

class _ListFixture extends PetListViewModel {
  @override
  Future<List<Pet>> build() => SynchronousFuture([_pet]);
}

class _HomeFixture extends HomeViewModel {
  @override
  Future<HomeState> build() =>
      SynchronousFuture(HomeState(activePet: _pet, bhi: _bhi, wciLevel: 3));
  @override
  Future<void> processOfflineQueue() async {}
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

List<Override> _overrides(
  FirstUseStep? firstUseStep, {
  required int questionsLeft,
}) {
  final images = _ImageMock();
  final auth = _AuthMock();
  final pets = _PetMock();
  final food = _FoodMock();
  final water = _WaterMock();
  final weight = _WeightMock();
  final health = _HealthMock();
  final notifications = _NotificationMock();
  final reports = _ReportShareMock();
  when(() => reports.fetchVetSummary(
        petId: any(named: 'petId'),
        until: any(named: 'until'),
      )).thenAnswer((_) async => _visitSummary);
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
  when(() => auth.fetchAccount()).thenAnswer((_) async => account);
  when(() => auth.localAccount()).thenAnswer((_) async => account);
  when(() => pets.getActivePetFromLocalCache()).thenAnswer((_) async => null);
  when(() => pets.getLocalPets()).thenAnswer((_) async => []);
  when(() => food.loadEntriesByDate(
        petId: any(named: 'petId'),
        date: any(named: 'date'),
      )).thenAnswer((_) async => []);
  when(() => water.loadByDate(
        petId: any(named: 'petId'),
        date: any(named: 'date'),
      )).thenAnswer((_) async => null);
  when(() => weight.fetchLocal(petId: any(named: 'petId')))
      .thenAnswer((_) async => []);
  when(() => weight.fetchAll(petId: any(named: 'petId')))
      .thenAnswer((_) async => []);
  when(() => health.loadHistory(any())).thenAnswer((_) async => []);
  when(() => notifications.fetch()).thenAnswer((_) async => []);
  when(() => notifications.subscribe())
      .thenAnswer((_) => const Stream.empty());
  return [
    localImageStorageServiceProvider.overrideWithValue(images),
    authRepositoryProvider.overrideWithValue(auth),
    petRepositoryProvider.overrideWithValue(pets),
    foodRepositoryProvider.overrideWithValue(food),
    waterRepositoryProvider.overrideWithValue(water),
    weightRepositoryProvider.overrideWithValue(weight),
    consultationRepositoryProvider.overrideWithValue(_consultations),
    aiQuotaRepositoryProvider.overrideWithValue(_QuotaFixture(questionsLeft)),
    healthCheckRepositoryProvider.overrideWithValue(health),
    reportShareRepositoryProvider.overrideWithValue(reports),
    hospitalRepositoryProvider.overrideWithValue(hospitals),
    locationRepositoryProvider.overrideWithValue(location),
    notificationRepositoryProvider.overrideWithValue(notifications),
    notificationSettingsRepositoryProvider
        .overrideWithValue(notificationSettings),
    activePetViewModelProvider.overrideWith(_ActiveFixture.new),
    petListViewModelProvider.overrideWith(_ListFixture.new),
    homeViewModelProvider.overrideWith(_HomeFixture.new),
    firstUseViewModelProvider
        .overrideWith(() => _FirstUseFixture(firstUseStep)),
  ];
}

Map<String, Object> _coachMarksSeen() => {
      for (final screen in [
        'home',
        'records',
        'chatbot',
        'health_check_main',
        'bhi_detail',
        'pet_profile_detail',
      ])
        'coach_mark_seen_$screen': true,
    };

Widget _app(
  GoRouter router, {
  required String language,
  required double scale,
  required int questionsLeft,
  FirstUseStep? firstUseStep,
}) {
  return ProviderScope(
    overrides: _overrides(firstUseStep, questionsLeft: questionsLeft),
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

Future<void> _frames(WidgetTester tester, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

typedef _Scenario = ({String label, String language, Size size, double scale});

const _scenarios = <_Scenario>[
  (label: 'en 320x568 @1.0x', language: 'en', size: Size(320, 568), scale: 1.0),
  (label: 'ko 390x844 @2.0x', language: 'ko', size: Size(390, 844), scale: 2.0),
];

typedef _Route = ({String path, Object? extra});

final _routes = <String, _Route>{
  'angbaksa': (path: RoutePaths.angbaksa, extra: null),
  'angbaksa-limit': (path: RoutePaths.angbaksa, extra: null),
  'angbaksa-chat': (path: '${RoutePaths.angbaksa}/chat?bird=layout-pet', extra: null),
  'angbaksa-chat-old': (path: '${RoutePaths.angbaksa}/chat?conversation=layout-old', extra: null),
  'angbaksa-past-chats': (path: '${RoutePaths.angbaksa}/chats', extra: null),
  'records': (path: RoutePaths.records, extra: null),
  'health-summary': (path: healthSummaryPath, extra: null),
  'bhi-detail': (path: RoutePaths.bhiDetail, extra: _bhi),
  'hospital-search': (path: '${RoutePaths.angbaksa}/hospitals', extra: null),
  'hospital-emergency': (
    path: '${RoutePaths.angbaksa}/hospitals?emergency=true',
    extra: null,
  ),
  'hospital-detail': (
    path: '${RoutePaths.angbaksa}/hospitals/h1',
    extra: null,
  ),
  'vet-summary': (path: RoutePaths.vetSummary, extra: null),
  'profile': (path: RoutePaths.profile, extra: null),
  'settings': (path: '${RoutePaths.profile}/settings', extra: null),
  'linked-accounts': (
    path: '${RoutePaths.profile}/settings/accounts',
    extra: null,
  ),
  'delete-account': (
    path: '${RoutePaths.profile}/settings/delete-account',
    extra: null,
  ),
  'profile-edit': (path: '${RoutePaths.profile}/edit', extra: null),
  'faq': (path: '${RoutePaths.profile}/faq', extra: null),
  'notification-settings': (
    path: '${RoutePaths.profile}/settings/notifications',
    extra: null,
  ),
  'bird-register': (path: '${RoutePaths.profile}/bird/new', extra: null),
  'bird-profile': (path: '${RoutePaths.profile}/bird/layout-pet', extra: null),
  'bird-photos': (
    path: '${RoutePaths.profile}/bird/layout-pet/photos?open=check-1',
    extra: null,
  ),
  'bird-edit': (
    path: '${RoutePaths.profile}/bird/layout-pet/edit',
    extra: null,
  ),
  'health-check-capture': (
    path: RoutePaths.healthCheckCapture,
    extra: {'mode': VisionMode.partSpecific},
  ),
  'intro': (path: RoutePaths.onboarding, extra: null),
  'login': (path: RoutePaths.login, extra: null),
  'email-login': (path: RoutePaths.emailLogin, extra: null),
  'email-password': (path: RoutePaths.emailPassword, extra: 'bird@example.com'),
  'signup': (path: RoutePaths.signup, extra: 'bird@example.com'),
  'signup-code': (
    path: signupCodePath,
    extra: const SignupDraft(
      email: 'bird@example.com',
      password: 'password1',
      consent: TermsConsent(marketing: false),
    ),
  ),
  'password-reset': (
    path: RoutePaths.forgotPasswordReset,
    extra: 'bird@example.com',
  ),
  for (final step in ['terms', 'nickname', 'bird'])
    'first-use-$step': (path: firstUsePath, extra: null),
  'first-use-shelter': (path: firstUseShelterPath, extra: _pet),
  'weight-record': (path: RoutePaths.weightRecord, extra: null),
};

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

bool _realFontLoaded = false;

Future<void> _loadRealFont() async {
  try {
    final loader = FontLoader('Pretendard');
    for (final asset in _bundledFonts) {
      loader.addFont(rootBundle.load(asset));
    }
    await loader.load();
    _realFontLoaded = true;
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
    _realFontLoaded = true;
    return;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    registerFallbackValue(DateTime(2026));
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
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(_coachMarksSeen());
  });

  for (final scenario in _scenarios) {
    group(scenario.label, () {
      for (final entry in _routes.entries) {
        testWidgets('${entry.key} lays out without overflow', (tester) async {
          if (!_realFontLoaded) {
            markTestSkipped('실측 폭 검증에 필요한 시스템 폰트를 찾지 못했습니다 (macOS 전용).');
            return;
          }
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = scenario.size;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final router = GoRouter(
            navigatorKey: rootNavigatorKey,
            routes: AppRouter.router.configuration.routes,
            initialLocation: entry.value.path,
            initialExtra: entry.value.extra,
          );
          addTearDown(router.dispose);

          // 한 프레임에 여러 overflow가 나도 전부 모아서 보고한다.
          final layoutErrors = <String>[];
          final previous = FlutterError.onError;
          FlutterError.onError = (details) {
            if (details.exceptionAsString().contains('overflowed')) {
              // "The relevant error-causing widget was:" 다음 줄들 중
              // "Row:file:///...:line:col" 형태의 생성 위치를 찾는다.
              final lines = details.toString().split('\n');
              final index = lines.indexWhere(
                (line) => line.contains('error-causing widget'),
              );
              final widget = index < 0
                  ? ''
                  : lines
                      .skip(index + 1)
                      .take(3)
                      .firstWhere(
                        (line) => line.contains(':file:///'),
                        orElse: () => index + 1 < lines.length
                            ? lines[index + 1]
                            : '',
                      )
                      .trim();
              layoutErrors.add(
                '${details.exceptionAsString()} | ${details.context ?? ''} | $widget',
              );
            } else {
              previous?.call(details);
            }
          };
          try {
            await tester.pumpWidget(_app(
              router,
              language: scenario.language,
              scale: scenario.scale,
              firstUseStep: FirstUseStep.values
                  .asNameMap()[entry.key.replaceFirst('first-use-', '')],
              questionsLeft: entry.key == 'angbaksa-limit' ? 0 : 27,
            ));
            await _frames(tester);
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump(const Duration(seconds: 1));
          } finally {
            FlutterError.onError = previous;
          }

          expect(layoutErrors, isEmpty, reason: layoutErrors.join('\n'));
          expect(tester.takeException(), isNull);
        });
      }
    });
  }
}
