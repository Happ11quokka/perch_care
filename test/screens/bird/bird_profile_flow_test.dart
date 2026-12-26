// 새 프로필의 흐름: 펼쳐 보기, 지난 사진 결과, 정보 수정, 사료와 새 삭제, 앵박사에게 묻기.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/app_feature.dart';
import 'package:perch_care/src/repositories/breed_repository.dart';
import 'package:perch_care/src/models/breed_standard.dart';
import 'package:perch_care/src/models/body_shape.dart';
import 'package:perch_care/src/models/day_progress.dart';
import 'package:perch_care/src/models/health_check_record.dart';
import 'package:perch_care/src/models/health_state.dart';
import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/models/pet_birth.dart';
import 'package:perch_care/src/models/registered_food.dart';
import 'package:perch_care/src/models/streak.dart';
import 'package:perch_care/src/models/weight_record.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/providers/service_providers.dart';
import 'package:perch_care/src/repositories/calendar_repository.dart';
import 'package:perch_care/src/repositories/daily_record_repository.dart';
import 'package:perch_care/src/repositories/health_check_repository.dart';
import 'package:perch_care/src/repositories/health_state_repository.dart';
import 'package:perch_care/src/repositories/pet_repository.dart';
import 'package:perch_care/src/repositories/registered_food_repository.dart';
import 'package:perch_care/src/repositories/streak_repository.dart';
import 'package:perch_care/src/repositories/weight_repository.dart';
import 'package:perch_care/src/router/bird_navigation.dart';
import 'package:perch_care/src/router/route_helpers.dart';
import 'package:perch_care/src/router/route_names.dart';
import 'package:perch_care/src/router/routes/bird_routes.dart';
import 'package:perch_care/src/router/routes/chat_routes.dart';
import 'package:perch_care/src/services/storage/local_image_storage_service.dart';
import 'package:perch_care/src/view_models/records/records_calendar_view_model.dart';
import 'package:perch_care/src/view_models/feature_switch/feature_switch_view_model.dart';
import 'package:perch_care/src/view_models/pet/active_pet_view_model.dart';
import 'package:perch_care/src/screens/bird/bird_page.dart';
import 'package:perch_care/src/screens/bird/recent_weight_chart.dart';
import 'package:perch_care/src/screens/pet/registration/option_tile.dart';
import 'package:perch_care/src/widgets/perch/perch.dart';

import '../support/record_screen_harness.dart';
import '../../support/server_photos.dart';

class _Pets extends Mock implements PetRepository {}

class _Weights extends Mock implements WeightRepository {}

class _Checks extends Mock implements HealthCheckRepository {}

class _Foods extends Mock implements RegisteredFoodRepository {}

class _Notes extends Mock implements DailyRecordRepository {}

class _Images extends Mock implements LocalImageStorageService {}

class _Calendar extends Mock implements CalendarRepository {}

/// 지금 앱 언어의 품종 목록. 비어 있으면 받지 못한다.
class _Breeds implements BreedRepository {
  List<BreedStandard> all = [];

  @override
  Future<List<BreedStandard>> getBreeds() async =>
      all.isEmpty ? throw Exception('offline') : all;
}

class _Health extends Fake implements HealthStateRepository {
  @override
  Future<AlertLimits?> alertLimits(String petId) async => null;

  HealthState? state;
  final sent = <(CareState?, DateTime)>[];

  @override
  Future<void> setCare(String petId, CareState? state, DateTime since) async =>
      sent.add((state, since));

  @override
  final ValueNotifier<int> recordsArrived = ValueNotifier(0);

  @override
  Future<HealthState> fetch(String petId) async =>
      state ?? (throw Exception('offline'));
}

class _Streaks extends Fake implements StreakRepository {
  int fetches = 0;

  @override
  final Listenable changes = ValueNotifier(0);
  @override
  Future<Streak?> local() async => null;
  @override
  Future<Streak?> fetch() async {
    fetches++;
    return null;
  }
}

HealthCheckRecord _check(
  String id,
  int daysAgo, {
  bool old = false,
  String? imageUrl,
}) => HealthCheckRecord(
  id: id,
  petId: 'b',
  mode: old ? 'droppings' : 'photo',
  status: 'critical',
  imageUrl: imageUrl,
  checkedAt: DateTime.now().subtract(Duration(days: daysAgo)),
  result: old
      ? {
          'overall_status': 'critical',
          'findings': [
            {'observation': '간 질환이 의심됩니다', 'severity': 'critical'},
          ],
        }
      : {
          'wording': 'observed',
          'target': 'droppings',
          'findings': [
            {'observation': '배설물이 묽어 보여요', 'severity': 'caution'},
          ],
        },
);

void main() {
  late _Pets pets;
  late _Breeds breeds;
  late _Weights weights;
  late _Checks checks;
  late _Foods foods;
  late _Images images;
  late _Notes notes;
  late _Health health;
  late _Streaks streaks;
  late _Calendar calendar;
  late Set<AppFeature> features;
  late List<Pet> birds;
  late List<HealthCheckRecord> photos;
  late List<RegisteredFood> pantry;
  late ProviderContainer container;
  late GoRouter router;

  setUpAll(() {
    dotenv.testLoad(fileInput: 'API_BASE_URL=https://bird.invalid/api/v1');
    registerFallbackValue(testPet('p'));
    registerFallbackValue(_check('x', 0));
    registerFallbackValue(PetBirth.month(2026, 1));
    registerFallbackValue(DateTime(2026));
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    pets = _Pets();
    breeds = _Breeds();
    weights = _Weights();
    checks = _Checks();
    foods = _Foods();
    images = _Images();
    notes = _Notes();
    health = _Health();
    streaks = _Streaks();
    calendar = _Calendar();
    photos = [];
    pantry = [];
    features = {};
    // 앱은 토리(a)를 보고 있고, 프로필은 콩이(b)의 것을 연다.
    birds = [
      testPet('a').copyWith(name: '토리', isActive: true),
      testPet('b').copyWith(
        name: '콩이',
        breed: '코뉴어',
        isActive: false,
        birth: PetBirth.month(2024, 9),
        adoptionDate: DateTime(2024, 12, 1),
        gender: 'male',
        currentGrowthStage: 'adult',
      ),
    ];
    when(
      () => pets.getMyPets(forceRefresh: any(named: 'forceRefresh')),
    ).thenAnswer((_) async => birds);
    when(() => pets.getLocalPets()).thenAnswer((_) async => birds);
    when(
      () => pets.getActivePet(forceRefresh: any(named: 'forceRefresh')),
    ).thenAnswer((_) async => birds.where((b) => b.isActive).firstOrNull);
    when(() => pets.setActivePet(any())).thenAnswer((_) async {});
    when(() => pets.removeLocalCache(any())).thenAnswer((_) async {});
    when(() => pets.upsertLocalCache(any())).thenAnswer((_) async {});
    when(
      () => weights.fetchLocal(petId: any(named: 'petId')),
    ).thenAnswer((_) async => []);
    when(
      () => weights.fetchAll(petId: any(named: 'petId')),
    ).thenAnswer((_) async => []);
    when(() => checks.loadHistory(any())).thenAnswer((_) async => [...photos]);
    when(() => foods.fetchLocal()).thenAnswer((_) async => [...pantry]);
    when(() => foods.fetchAll()).thenAnswer((_) async => [...pantry]);
    when(
      () => notes.fetchLocal(any(), any()),
    ).thenAnswer((_) async => const DayProgress());
    when(
      () => images.getImage(
        ownerType: any(named: 'ownerType'),
        ownerId: any(named: 'ownerId'),
      ),
    ).thenAnswer((_) async => null);
  });

  void weigh(Map<int, double> byDaysAgo) {
    final now = DateTime.now();
    final records = [
      for (final MapEntry(key: ago, value: weight) in byDaysAgo.entries)
        WeightRecord(
          id: 'w$ago',
          petId: 'b',
          date: DateTime(now.year, now.month, now.day - ago),
          weight: weight,
          createdAt: DateTime(2026),
        ),
    ];
    when(() => weights.fetchLocal(petId: 'b')).thenAnswer((_) async => records);
    when(() => weights.fetchAll(petId: 'b')).thenAnswer((_) async => records);
  }

  Future<void> open(WidgetTester tester, [String path = '']) async {
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    container = ProviderContainer(
      overrides: [
        petRepositoryProvider.overrideWithValue(pets),
        breedRepositoryProvider.overrideWithValue(breeds),
        weightRepositoryProvider.overrideWithValue(weights),
        healthCheckRepositoryProvider.overrideWithValue(checks),
        registeredFoodRepositoryProvider.overrideWithValue(foods),
        dailyRecordRepositoryProvider.overrideWithValue(notes),
        healthStateRepositoryProvider.overrideWithValue(health),
        streakRepositoryProvider.overrideWithValue(streaks),
        calendarRepositoryProvider.overrideWithValue(calendar),
        localImageStorageServiceProvider.overrideWithValue(images),
        for (final feature in features)
          featureEnabledProvider(feature).overrideWithValue(true),
      ],
    );
    addTearDown(container.dispose);
    router = GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: '/profile/bird/b$path',
      routes: [
        GoRoute(
          path: '/records',
          name: RouteNames.records,
          builder: (_, _) => const Scaffold(body: Text('기록 탭')),
        ),
        GoRoute(
          path: '/profile',
          builder: (_, _) => const Scaffold(body: Text('프로필 탭')),
          routes: birdRoutes,
        ),
        GoRoute(
          path: '/chat',
          name: chatRouteName,
          builder: (_, state) => Scaffold(
            body: Text(
              '대화 ${state.uri.queryParametersAll['bird']}'
              '${switch ((state.extra! as ChatStart).photo) {
                final photo? => ' 사진 ${photo.checkId}',
                _ => '',
              }}',
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await container.read(activePetViewModelProvider.future);
    await tester.pumpWidget(
      recordTestRouterApp(container: container, routerConfig: router),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  String? active() =>
      container.read(activePetViewModelProvider).valueOrNull?.name;

  /// 알림이 사라질 때까지 기다린다.
  Future<void> letToastGo(WidgetTester tester) =>
      tester.pumpAndSettle(const Duration(seconds: 4));

  testWidgets('보고 있는 새를 바꾸지 않고 다른 새를 보여 준다', (tester) async {
    weigh({7: 40, 3: 39.2, 0: 38.6});
    await open(tester);

    expect(find.text('콩이'), findsNWidgets(2)); // 제목과 이름
    expect(find.textContaining('코뉴어 · '), findsOneWidget);
    expect(find.textContaining(' · 성체'), findsOneWidget);
    expect(find.text('38.6g'), findsOneWidget);
    expect(find.text('최근 7일 −1.4g'), findsOneWidget);
    expect(find.text('2024년 9월'), findsOneWidget);
    expect(find.text('먹는 사료'), findsNothing);
    expect(find.text('아직 사진으로 확인한 적이 없어요'), findsOneWidget);
    expect(active(), '토리');

    await tap(tester, '콩이에 대해 앵박사에게 물어보기');
    expect(find.text('대화 [b]'), findsOneWidget);
    expect(active(), '토리');
  });

  testWidgets('표에서 고른 종은 지금 앱 언어의 이름으로, 직접 적은 종은 적은 대로 보인다', (tester) async {
    final typed = birds;
    breeds.all = const [
      BreedStandard(
        id: 'conure',
        displayName: 'Conure',
        speciesCategory: 'parrot',
        weightMinG: 1,
        weightIdealMinG: 2,
        weightIdealMaxG: 3,
        weightMaxG: 4,
      ),
    ];
    birds = [for (final bird in typed) bird.copyWith(breedId: 'conure')];
    await open(tester);
    expect(find.textContaining('Conure'), findsOneWidget);
    expect(find.textContaining('코뉴어'), findsNothing);

    // 목록을 받지 못하면 저장된 이름이다.
    breeds.all = [];
    await tester.pumpWidget(const SizedBox());
    await open(tester);
    expect(find.textContaining('코뉴어'), findsOneWidget);

    birds = typed;
    breeds.all = const [];
    await tester.pumpWidget(const SizedBox());
    await open(tester);
    expect(find.textContaining('코뉴어'), findsOneWidget);
  });

  testWidgets('기록에서 자세히 보기는 이 새의 기록으로 간다', (tester) async {
    weigh({0: 38.6});
    await open(tester);
    expect(find.textContaining('최근 7일'), findsNothing); // 견줄 날이 없다
    await tap(tester, '기록에서 자세히 보기');
    expect(find.text('기록 탭'), findsOneWidget);
    expect(active(), '콩이');
  });

  group('체형', () {
    void shape(BodyShape shape) => health.state = HealthState(
      petId: 'b',
      message: HealthMessage.stable,
      lastWeight: 50,
      lastWeightDate: DateUtils.dateOnly(DateTime.now()),
      bodyShape: shape,
    );

    const plump = BodyShape(
      step: BodyStep.slightlyPlump,
      weight: 61,
      weightsUsed: 5,
      reference: (min: 35, idealMin: 42, idealMax: 58, max: 65),
    );

    testWidgets('검토 전에는 이름과 비교 없이 다섯 단계의 그림만 보인다', (tester) async {
      weigh({0: 50});
      shape(plump);
      await open(tester);
      expect(find.text('체형'), findsOneWidget);
      expect(find.bySemanticsLabel('체형 5단계 중 4단계'), findsOneWidget);

      await tap(tester, '계산 방법 보기');
      expect(find.textContaining('마지막으로 잰 5일의 가운데 값'), findsOneWidget);
      for (final word in ['마름', '가벼움', '알맞', '통통', '과체중', '무거워', '65']) {
        expect(find.textContaining(word), findsNothing, reason: word);
        expect(find.bySemanticsLabel(RegExp(word)), findsNothing, reason: word);
      }
    });

    testWidgets('스위치를 켜면 단계의 이름과 범위를 함께 보인다', (tester) async {
      weigh({0: 50});
      shape(plump);
      features = {AppFeature.bodyShapeNames};
      await open(tester);
      expect(find.text('체형 4단계 · 조금 통통함'), findsOneWidget);
      expect(find.text('1단계 · 마름'), findsNothing);

      await tap(tester, '단계와 계산 방법 보기');
      for (final (name, grams) in [
        ('1단계 · 마름', '35g 미만'),
        ('2단계 · 조금 가벼움', '35~42g'),
        ('3단계 · 알맞음', '42~58g'),
        ('4단계 · 조금 통통함', '58~65g'),
        ('5단계 · 과체중', '65g 초과'),
      ]) {
        expect(find.text(name), findsOneWidget);
        expect(find.text(grams), findsOneWidget);
      }
      expect(find.text('최근 체중 61.0g은 알맞은 범위보다 5% 무거워요'), findsOneWidget);
      expect(find.textContaining('마지막으로 잰 5일의 가운데 값'), findsOneWidget);
      expect(find.textContaining('월령'), findsNothing);
    });

    testWidgets('단계를 모르는 새는 추이와 까닭만 보인다', (tester) async {
      weigh({1: 52, 0: 50});
      shape(const BodyShape(unavailable: BodyShapeUnavailable.growing));
      await open(tester);
      expect(find.text('체중 추이'), findsOneWidget);
      expect(findHealthText('오늘 50.0g · 어제보다 2.0g 줄었어요'), findsOneWidget);
      expect(find.text('자라는 시기라 체형 단계 대신 체중 추이를 보여 드려요'), findsOneWidget);
      expect(find.textContaining('단계 ·'), findsNothing);
      expect(find.text('단계와 계산 방법 보기'), findsNothing);

      shape(
        const BodyShape(unavailable: BodyShapeUnavailable.referenceUnderReview),
      );
      health.recordsArrived.value++;
      await tester.pumpAndSettle();
      expect(
        find.text('이 품종의 체중 기준을 확인하고 있어요. 지금은 체중 추이만 보여 드려요'),
        findsOneWidget,
      );
    });
  });

  group('새의 상태', () {
    void care(
      BirdCare? care, {
      String? stage,
      double? change,
      HealthNotice? notice,
      BodyShape shape = const BodyShape(
        step: BodyStep.justRight,
        weight: 50,
        weightsUsed: 5,
        reference: (min: 35, idealMin: 42, idealMax: 58, max: 65),
      ),
    }) {
      weigh({0: 50});
      health.state = HealthState(
        petId: 'b',
        message: notice == null ? HealthMessage.stable : HealthMessage.changed,
        notice: notice,
        changeFromMonthsAgo: -0.09,
        lastWeight: 50,
        lastWeightDate: DateUtils.dateOnly(DateTime.now()),
        bodyShape: shape,
        care: care,
        growthStage: stage,
        changeFromUsual: change,
        limits: AlertLimits(asOf: DateTime.now()),
      );
    }

    testWidgets('표시한 상태가 보이고, 끝났다고 하면 끝난 날을 보낸다', (tester) async {
      final today = DateUtils.dateOnly(DateTime.now());
      final since = DateTime(today.year, today.month, today.day - 3);
      care((state: CareState.weaning, since: since), stage: 'post_growth');
      await open(tester);
      // 이유 표시가 나이 표보다 우선한다.
      expect(find.textContaining(' · 후속 성장기'), findsOneWidget);
      await tap(tester, '새의 상태 · 이유 중');
      expect(find.textContaining('10% 이상 줄면 똑같이 알려요'), findsOneWidget);
      expect(find.textContaining('시작한 날 · '), findsOneWidget);
      await tap(tester, '저장'); // 바꾼 것이 없으면 눌리지 않는다
      expect(health.sent, isEmpty);
      await tap(tester, '없음');
      expect(find.textContaining('끝난 날 · '), findsOneWidget);
      await tap(tester, '저장');
      expect(health.sent.single, (null, today));
    });

    testWidgets('상태를 받지 못했으면 없음이라고 하지 않는다', (tester) async {
      await open(tester);
      expect(find.text('새의 상태'), findsOneWidget);
      await tap(tester, '새의 상태');
      await tap(tester, '저장');
      expect(health.sent, isEmpty);
      await tap(tester, '산란기');
      await tap(tester, '저장');
      expect(health.sent.single.$1, CareState.laying);
    });

    testWidgets('천천히 줄 때 %와 오늘 체중을 두 번 말하지 않는다', (tester) async {
      care(
        null,
        notice: HealthNotice.slowlyLosing,
        shape: const BodyShape(unavailable: BodyShapeUnavailable.noReference),
      );
      await open(tester);
      expect(find.text('체중이 천천히 줄고 있어요'), findsOneWidget);
      expect(find.textContaining('% 가벼워요'), findsOneWidget);
      expect(findHealthText('오늘 50.0g'), findsOneWidget);
    });

    testWidgets('이 새의 평소에서 얼마나 달라졌는지가 체형보다 앞에 있다', (tester) async {
      care(null, change: -0.071);
      await open(tester);
      final usual = find.text('이 새의 평소보다 7% 가벼워요');
      expect(usual, findsOneWidget);
      expect(
        tester.getTopLeft(usual).dy,
        lessThan(tester.getTopLeft(find.text('체형')).dy),
      );
    });
  });

  group('사진 결과', () {
    testWidgets('최근 결과를 펼치고, 지난 결과에서 보관 기간을 알린다', (tester) async {
      photos = [
        _check('new', 1, imageUrl: '/uploads/u/new.jpg'),
        _check('expired', 40),
        _check('old', 60, old: true),
      ];
      await open(tester);
      expect(find.textContaining('· 배설물 · 살펴볼 점 있음'), findsOneWidget);
      expect(find.textContaining('묽어 보여요'), findsNothing);

      expect(find.text('위급해요'), findsNothing);
      await tap(tester, '사진 확인');
      expect(shownServerPhotos(tester), contains('/uploads/u/new.jpg'));
      expect(find.textContaining('배설물이 묽어 보여요'), findsOneWidget);
      await tap(tester, '위급해요');
      expect(find.text('위급한 증상인가요?'), findsOneWidget);
      await tap(tester, '닫기');
      expect(find.text('AI가 사진 한 장만 보고 적은 내용이에요. 진단이 아니에요.'), findsOneWidget);

      await tap(tester, '지난 사진 결과 모두 보기');
      expect(find.text('위급해요'), findsOneWidget);
      expect(find.textContaining('30일 동안 보관해요'), findsOneWidget);
      expect(find.textContaining('배설물이 묽어 보여요'), findsOneWidget);

      // 보관 기간이 지난 사진은 결과만 남는다.
      await tester.tap(find.textContaining('· 배설물 · 살펴볼 점 있음').at(1));
      await tester.pumpAndSettle();
      expect(find.text('보관 기간이 지나 결과만 남았어요'), findsOneWidget);
      expect(find.textContaining('배설물이 묽어 보여요'), findsNWidgets(2));
    });

    testWidgets('이 새의 결과를 붙여 앵박사에게 묻는다. 예전 AI의 결과는 붙이지 않는다', (tester) async {
      photos = [_check('new', 1), _check('old', 60, old: true)];
      await open(tester);
      await tap(tester, '사진 확인');
      await tap(tester, '앵박사에게 묻기');
      expect(find.text('대화 [b] 사진 new'), findsOneWidget);
      expect(active(), '토리');

      await tester.pumpWidget(const SizedBox());
      await open(tester, '/photos?open=old');
      await tap(tester, '앵박사에게 묻기');
      expect(find.text('대화 [b]'), findsOneWidget);
      expect(find.textContaining('붙일 수 없어요'), findsOneWidget);
      await letToastGo(tester);
    });

    testWidgets('예전 AI의 결과는 날짜와 부위만 보인다', (tester) async {
      photos = [_check('old', 60, old: true)];
      await open(tester, '/photos?open=old');
      expect(find.textContaining('날짜와 부위만'), findsOneWidget);
      expect(find.textContaining('· 배설물'), findsOneWidget);
      expect(find.textContaining('간 질환'), findsNothing);
      expect(find.textContaining('살펴볼 점'), findsNothing);
    });

    testWidgets('결과 하나를 지운다. 지우지 못하면 그대로다', (tester) async {
      photos = [_check('new', 1), _check('other', 2)];
      when(() => checks.delete(any())).thenThrow(const SocketException('off'));
      await open(tester, '/photos?open=new');
      await tap(tester, '삭제');
      expect(find.textContaining('되돌릴 수 없어요'), findsOneWidget);
      expect(find.textContaining('지난 대화에는 이 사진에 대한 이야기가 남아요'), findsOneWidget);
      expect(find.textContaining('따로 지울 수 있어요'), findsOneWidget);
      await tap(tester, '삭제');
      expect(find.text('결과를 삭제하지 못했어요. 다시 시도해 주세요'), findsOneWidget);
      expect(find.textContaining('· 배설물 ·'), findsNWidgets(2));
      await letToastGo(tester);

      when(() => checks.delete(any())).thenAnswer((_) async {});
      await tap(tester, '삭제');
      await tap(tester, '삭제');
      expect(find.text('결과를 삭제했어요'), findsOneWidget);
      expect(find.textContaining('· 배설물 ·'), findsOneWidget);
      await letToastGo(tester);
    });
  });

  testWidgets('사료의 성분을 펼치고, 되묻고 지운다', (tester) async {
    pantry = [
      const RegisteredFood(
        id: 'f',
        name: '소형 펠릿',
        kind: FoodKind.pellet,
        nutrients: {
          Nutrient.protein: NutrientAmount(22, NutrientBound.min),
          Nutrient.calcium: NutrientAmount(0.8),
        },
      ),
    ];
    when(() => foods.delete(any())).thenAnswer((_) async => pantry = []);
    await open(tester);
    expect(find.text('1g당 조단백질 0.22g'), findsOneWidget);
    expect(find.text('등록한 사료는 모든 새가 함께 써요'), findsOneWidget);

    await tap(tester, '소형 펠릿');
    await tap(tester, '삭제');
    expect(find.text('소형 펠릿을 삭제할까요?'), findsOneWidget);
    expect(find.text('이 사료를 지워도 지난 기록은 남아 있어요.'), findsOneWidget);
    verifyNever(() => foods.delete(any()));
    await tap(tester, '삭제');
    verify(() => foods.delete('f')).called(1);
    expect(find.text('사료를 삭제했어요'), findsOneWidget);
    expect(find.text('먹는 사료'), findsNothing);
    await letToastGo(tester);
  });

  testWidgets('펼치는 행은 아래를 조금씩 밀어 내린다', (tester) async {
    pantry = [
      const RegisteredFood(id: 'f', name: '소형 펠릿', kind: FoodKind.pellet),
    ];
    await open(tester);
    double below() => tester.getTopLeft(find.text('정보 수정').last).dy;
    final closed = below();
    await tester.tap(find.text('소형 펠릿'));
    await tester.pump();
    expect(below(), closed);
    await tester.pump(const Duration(milliseconds: 50));
    final opening = below();
    await tester.pumpAndSettle();
    expect(opening, inExclusiveRange(closed, below()));
  });

  group('사료의 성분', () {
    void feed(Map<Nutrient, NutrientAmount> nutrients) => pantry = [
      RegisteredFood(
        id: 'f',
        name: '소형 펠릿',
        kind: FoodKind.pellet,
        nutrients: nutrients,
      ),
    ];

    const two = {
      Nutrient.protein: NutrientAmount(22, NutrientBound.min),
      Nutrient.calcium: NutrientAmount(0.8),
    };

    testWidgets('두 개 이상이면 성분 · 표기 · 1g당 표이고, 성분마다 묶어 읽는다', (tester) async {
      feed(two);
      await open(tester);
      await tap(tester, '소형 펠릿');

      double x(String text) => tester.getTopRight(find.text(text)).dx;
      double y(String text) => tester.getCenter(find.text(text)).dy;
      for (final cells in [
        ['성분', '표기', '1g당'],
        ['조단백질', '22% 이상', '0.22g'],
        ['칼슘', '0.8%', '8mg'],
      ]) {
        for (final cell in cells) {
          expect(y(cell), closeTo(y(cells.first), 1), reason: cell);
        }
      }
      // 숫자는 칸마다 오른쪽 끝을 맞춘다.
      expect(x('22% 이상'), closeTo(x('0.8%'), 0.1));
      expect(x('0.22g'), closeTo(x('8mg'), 0.1));
      expect(x('22% 이상'), lessThan(x('0.22g')));

      expect(find.bySemanticsLabel('조단백질 22% 이상 · 1g당 0.22g'), findsOneWidget);
      expect(find.bySemanticsLabel('칼슘 0.8% · 1g당 8mg'), findsOneWidget);
      expect(find.bySemanticsLabel('성분'), findsNothing);
    });

    testWidgets('하나면 한 줄이다', (tester) async {
      feed(const {Nutrient.protein: NutrientAmount(22)});
      await open(tester);
      await tap(tester, '소형 펠릿');
      expect(find.text('조단백질 22% · 1g당 0.22g'), findsOneWidget);
      expect(find.text('표기'), findsNothing);
    });

    testWidgets('큰 글씨에서는 성분마다 쌓는다', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      feed(two);
      await open(tester);
      await tap(tester, '소형 펠릿');
      expect(find.text('표기'), findsNothing);
      expect(
        tester.getTopLeft(find.text('22% 이상')).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(find.text('조단백질')).dy),
      );
      expect(
        tester.getTopLeft(find.text('0.22g')).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(find.text('22% 이상')).dy),
      );
      expect(find.bySemanticsLabel('조단백질 22% 이상 · 1g당 0.22g'), findsOneWidget);
    });
  });

  group('최근 체중', () {
    final change = find.text('최근 7일 −1.4g');

    testWidgets('변화는 카드 오른쪽 끝에 있고, 자세히 보기에는 화살표가 있다', (tester) async {
      weigh({7: 40, 3: 39.2, 0: 38.6});
      await open(tester);
      expect(
        tester.getTopRight(change).dx,
        closeTo(tester.getTopRight(find.byType(RecentWeightChart)).dx, 0.1),
      );
      expect(
        find.descendant(
          of: find.widgetWithText(InlineAction, '기록에서 자세히 보기'),
          matching: find.byWidgetPredicate(
            (w) => w is PerchIcon && w.icon == PerchIconData.chevronRight,
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('자리가 없으면 변화가 다음 줄로 내려간다', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      weigh({7: 40, 0: 38.6});
      await open(tester);
      expect(
        tester.getTopLeft(change).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(find.text('38.6g')).dy),
      );
    });

    /// 작은 그래프의 실선 묶음 수와 점선의 토막 수.
    ({int solid, int dashes}) lines(WidgetTester tester) {
      final chart = find.descendant(
        of: find.byType(RecentWeightChart),
        matching: find.byType(CustomPaint),
      );
      final canvas = TestRecordingCanvas();
      tester
          .widget<CustomPaint>(chart)
          .painter!
          .paint(canvas, tester.getSize(chart));
      int drawn(Symbol method) => canvas.invocations
          .where((i) => i.invocation.memberName == method)
          .length;
      return (solid: drawn(#drawPath), dashes: drawn(#drawLine));
    }

    testWidgets('작은 그래프는 이웃한 날을 실선으로, 빠진 날은 점선으로 잇는다', (tester) async {
      weigh({3: 40, 2: 39.2, 1: 39, 0: 38.6});
      await open(tester);
      expect(lines(tester), (solid: 1, dashes: 0));

      await tester.pumpWidget(const SizedBox());
      weigh({7: 40, 0: 38.6});
      await open(tester);
      expect(lines(tester).solid, 0);
      expect(lines(tester).dashes, greaterThan(1));

      await tester.pumpWidget(const SizedBox());
      weigh({7: 40, 6: 39.8, 1: 39, 0: 38.6});
      await open(tester);
      expect(lines(tester).solid, 2);
      expect(lines(tester).dashes, greaterThan(1));
    });

    testWidgets('작은 그래프도 사이가 7일보다 길면 잇지 않는다', (tester) async {
      await tester.pumpWidget(
        const RecentWeightChart([(day: 0, weight: 40), (day: 8, weight: 39)]),
      );
      expect(lines(tester), (solid: 0, dashes: 0));
    });
  });

  group('정보 수정', () {
    late Map<Symbol, dynamic> sent;

    setUp(() {
      sent = {};
      when(
        () => pets.updatePet(
          petId: any(named: 'petId'),
          name: any(named: 'name'),
          species: any(named: 'species'),
          breed: any(named: 'breed'),
          breedId: any(named: 'breedId'),
          updateBreedFields: any(named: 'updateBreedFields'),
          birth: any(named: 'birth'),
          gender: any(named: 'gender'),
          adoptionDate: any(named: 'adoptionDate'),
          clearAdoptionDate: any(named: 'clearAdoptionDate'),
        ),
      ).thenAnswer((call) async {
        sent = {
          for (final e in call.namedArguments.entries)
            if (e.value != null && e.value != false) e.key: e.value,
        };
        return birds.last;
      });
    });

    testWidgets('바꾼 것만 보내고 프로필로 돌아온다', (tester) async {
      await open(tester);
      await tap(tester, '정보 수정');
      expect(find.text('성장 단계는 생일로 자동 계산돼요'), findsOneWidget);
      await tester.enterText(find.byType(EditableText).first, '콩이콩이');
      await tap(tester, '암컷');
      await tap(tester, '저장');

      expect(sent, {#petId: 'b', #name: '콩이콩이', #gender: 'female'});
      expect(find.text('저장했어요'), findsOneWidget);
      expect(find.text('기본 정보'), findsOneWidget);
      expect(active(), '토리');
      await letToastGo(tester);
    });

    testWidgets('생일은 아는 만큼 보내고, 태어나기 전에 가족이 될 수는 없다', (tester) async {
      await open(tester, '/edit');
      await tap(tester, '정확히 몰라요');
      await tap(tester, '1살 미만');
      expect(find.textContaining('태어난 때보다 빨라요'), findsOneWidget);
      await tap(tester, '저장');
      expect(sent, isEmpty);

      await tap(tester, '2024년 12월 1일');
      await tap(tester, '선택 안 함');
      await tap(tester, '저장');
      expect(sent.keys, {#petId, #birth, #clearAdoptionDate});
      expect((sent[#birth] as PetBirth).precision, BirthPrecision.approximate);
      await letToastGo(tester);
    });

    testWidgets('성별은 칸 가운데에 적혀 있다', (tester) async {
      await open(tester, '/edit');
      for (final gender in ['수컷', '암컷', '모름']) {
        final tile = find.widgetWithText(OptionTile, gender);
        final text = find.descendant(of: tile, matching: find.text(gender));
        expect(
          tester.getCenter(text).dx,
          closeTo(tester.getCenter(tile).dx, 0.1),
          reason: gender,
        );
      }
    });

    testWidgets('이름을 비우면 저장할 수 없다', (tester) async {
      await open(tester, '/edit');
      await tester.enterText(find.byType(EditableText).first, ' ');
      await tester.pumpAndSettle();
      await tap(tester, '저장');
      expect(sent, isEmpty);
      expect(find.text('성장 단계는 생일로 자동 계산돼요'), findsOneWidget);
    });
  });

  group('새 삭제', () {
    Future<void> askToDelete(WidgetTester tester) async {
      await tester.tap(find.byTooltip('새 관리 메뉴'));
      await tester.pumpAndSettle();
      await tap(tester, '새 삭제');
    }

    testWidgets('사라지는 것과 남는 것을 알리고, 지운 뒤 보던 새의 기록으로 간다', (tester) async {
      when(
        () => pets.deletePet('b'),
      ).thenAnswer((_) async => birds = [birds.first]);
      await open(tester);
      await askToDelete(tester);
      expect(find.text('콩이를 삭제할까요?'), findsOneWidget);
      for (final word in [
        '체중, 사료 기록, 메모와 기운, 사진과 확인 결과',
        '병원 방문 요약 링크',
        '연속 기록에 그대로 남아요',
        '지난 대화에도 이 새의 이름과 이야기가 남아요',
        '따로 지울 수 있어요',
      ]) {
        expect(find.textContaining(word), findsOneWidget);
      }
      await tap(tester, '취소');
      verifyNever(() => pets.deletePet(any()));

      await askToDelete(tester);
      await tap(tester, '삭제');
      expect(find.text('콩이를 삭제했어요'), findsOneWidget);
      expect(find.text('기록 탭'), findsOneWidget);
      expect(active(), '토리');
      await letToastGo(tester);
    });

    testWidgets('지운 새의 달력과 사료 합계를 들고 있지 않는다', (tester) async {
      final month = DateTime(2026, 12);
      when(() => calendar.fetchMonth(petId: 'b', month: month))
          .thenAnswer((_) async => {});
      when(() => calendar.fetchFoodTotals(petId: 'b'))
          .thenAnswer((_) async => {});
      when(
        () => pets.deletePet('b'),
      ).thenAnswer((_) async => birds = [birds.first]);
      await open(tester);
      Future<void> read() async {
        await container.read(
          monthRecordsProvider((petId: 'b', month: month)).future,
        );
        await container.read(foodTotalsProvider('b').future);
      }

      await read();
      await read();
      verify(() => calendar.fetchMonth(petId: 'b', month: month)).called(1);
      verify(() => calendar.fetchFoodTotals(petId: 'b')).called(1);

      await askToDelete(tester);
      await tap(tester, '삭제');
      await read();
      verify(() => calendar.fetchMonth(petId: 'b', month: month)).called(1);
      verify(() => calendar.fetchFoodTotals(petId: 'b')).called(1);
      await letToastGo(tester);
    });

    testWidgets('마지막 새를 지우면 보는 새가 없다', (tester) async {
      birds = [birds.last.copyWith(isActive: true)];
      when(() => pets.deletePet('b')).thenAnswer((_) async => birds = []);
      await open(tester);
      await askToDelete(tester);
      await tap(tester, '삭제');
      expect(find.text('기록 탭'), findsOneWidget);
      expect(active(), isNull);
      await letToastGo(tester);
    });

    testWidgets('지우지 못하면 프로필에 그대로 있다', (tester) async {
      when(() => pets.deletePet('b')).thenThrow(const SocketException('off'));
      await open(tester);
      await askToDelete(tester);
      await tap(tester, '삭제');
      expect(find.textContaining('삭제하지 못했어요'), findsOneWidget);
      expect(find.text('기본 정보'), findsOneWidget);
      await letToastGo(tester);
    });
  });

  testWidgets('없는 새의 주소로 열면 그렇게 말한다', (tester) async {
    birds = [birds.first];
    await open(tester);
    expect(find.text('새를 찾을 수 없어요'), findsOneWidget);
    expect(find.byTooltip('새 관리 메뉴'), findsNothing);
  });

  testWidgets('openBirdProfile로 연다', (tester) async {
    await open(tester);
    router.go('/profile');
    await tester.pumpAndSettle();
    openBirdProfile(tester.element(find.text('프로필 탭')), 'b');
    await tester.pumpAndSettle();
    expect(find.text('기본 정보'), findsOneWidget);
  });
}
