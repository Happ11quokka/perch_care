// 스펙의 "체중 → 사료 → 메모 → 다음 새 → 완료" 흐름 (H1 → S1 → S2a → S3 → H8 → H11).
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/app_feature.dart';
import 'package:perch_care/src/models/friend.dart';
import 'package:perch_care/src/models/body_shape.dart';
import 'package:perch_care/src/models/daily_record.dart';
import 'package:perch_care/src/models/day_progress.dart';
import 'package:perch_care/src/models/food_label.dart';
import 'package:perch_care/src/models/health_state.dart';
import 'package:perch_care/src/models/meal.dart';
import 'package:perch_care/src/models/notification.dart';
import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/models/registered_food.dart';
import 'package:perch_care/src/models/shelter.dart';
import 'package:perch_care/src/models/shelter_reading.dart';
import 'package:perch_care/src/models/streak.dart';
import 'package:perch_care/src/models/weight_record.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/providers/today_provider.dart';
import 'package:perch_care/src/repositories/daily_record_repository.dart';
import 'package:perch_care/src/repositories/food_label_repository.dart';
import 'package:perch_care/src/repositories/health_state_repository.dart';
import 'package:perch_care/src/repositories/meal_repository.dart';
import 'package:perch_care/src/repositories/notification_repository.dart';
import 'package:perch_care/src/repositories/registered_food_repository.dart';
import 'package:perch_care/src/repositories/shelter_repository.dart';
import 'package:perch_care/src/repositories/streak_repository.dart';
import 'package:perch_care/src/repositories/weight_repository.dart';
import 'package:perch_care/src/router/app_router.dart';
import 'package:perch_care/src/router/app_shell.dart';
import 'package:perch_care/src/router/app_tab.dart';
import 'package:perch_care/src/router/route_helpers.dart';
import 'package:perch_care/src/router/routes/chat_routes.dart';
import 'package:perch_care/src/router/routes/bird_routes.dart';
import 'package:perch_care/src/router/routes/food_routes.dart';
import 'package:perch_care/src/router/routes/graph_routes.dart';
import 'package:perch_care/src/screens/records/day_detail.dart';
import 'package:perch_care/src/screens/records/record_graph.dart';
import 'package:perch_care/src/screens/records/records_home_screen.dart';
import 'package:perch_care/src/view_models/feature_switch/feature_switch_view_model.dart';
import 'package:perch_care/src/view_models/pet/active_pet_view_model.dart';
import 'package:perch_care/src/view_models/pet/bird_registration_view_model.dart';
import 'package:perch_care/src/view_models/pet/pet_list_view_model.dart';
import 'package:perch_care/src/view_models/records/records_home_view_model.dart';
import 'package:perch_care/src/view_models/streak/streak_view_model.dart';
import 'package:perch_care/src/widgets/bird_art.dart';

import '../../support/analytics_events.dart';
import '../../support/fake_friends.dart';
import '../support/first_use_fakes.dart';
import '../support/record_screen_harness.dart';

class _MockWeightRepository extends Mock implements WeightRepository {}

class _HealthRepository implements HealthStateRepository {
  final sent = <(CareState?, DateTime)>[];
  final visits = <DateTime>[];

  /// 표시를 받은 뒤의 상태.
  HealthState? after;

  @override
  Future<void> setCare(String petId, CareState? state, DateTime since) async {
    sent.add((state, since));
    this.state = after;
  }

  @override
  Future<void> markVetVisit(String petId, DateTime day) async {
    if (after == null) throw Exception('offline');
    visits.add(day);
    state = after;
  }

  /// 되돌린 뒤의 상태.
  HealthState? undone;

  @override
  Future<void> forgetCare(String petId, {DateTime? since}) async {
    forgotten.add(since);
    state = undone;
  }

  final forgotten = <DateTime?>[];

  @override
  Future<void> forgetVetVisit(String petId, DateTime day) async {
    visits.remove(day);
    state = undone;
  }

  AlertLimits? limits;

  @override
  Future<AlertLimits?> alertLimits(String petId) async => limits;

  @override
  final ValueNotifier<int> recordsArrived = ValueNotifier(0);

  /// null이면 받지 못한다.
  HealthState? state;

  @override
  Future<HealthState> fetch(String petId) async =>
      state ?? (throw Exception('offline'));
}

/// 기기에만 저장하는 사료 기록.
class _Meals extends Fake implements MealRepository {
  List<Meal> meals = [];
  final saved = <Meal>[];

  @override
  Future<List<Meal>> fetchLocal({required String petId}) async =>
      [...meals.where((m) => m.petId == petId)];

  /// 있으면 서버의 답이 이때까지 오지 않는다.
  Completer<void>? late;

  @override
  Future<List<Meal>> fetchRecent({required String petId}) async {
    await late?.future;
    return fetchLocal(petId: petId);
  }

  @override
  Future<Meal> save(Meal meal) async {
    final withId = meal.saved(id: 'meal-${meals.length}', at: DateTime(2026));
    saved.add(withId);
    meals = [...meals, withId];
    return withId;
  }
}

/// 기기에만 저장하는 오늘의 기운과 메모.
class _Notes extends Fake implements DailyRecordRepository {
  final days = <String, DayProgress>{};
  final saved = <DailyNote>[];

  @override
  Future<DayProgress> fetchLocal(String petId, DateTime day) async =>
      days[petId] ?? const DayProgress();

  @override
  Future<DailyRecord?> getByDate(String petId, DateTime date) async =>
      days[petId]?.note;

  @override
  Future<void> saveNote(DailyNote note) async {
    saved.add(note);
    final day = await fetchLocal(note.petId, note.date);
    days[note.petId] = DayProgress(
      note: DailyRecord(petId: note.petId, recordedDate: note.date)
          .withNote(note),
      skipped: day.skipped,
    );
  }

  @override
  Future<void> skipStep(String petId, DateTime day, RecordStep step) async {
    final before = await fetchLocal(petId, day);
    days[petId] =
        DayProgress(note: before.note, skipped: {...before.skipped, step});
  }
}

/// 기기에만 저장하는 등록 사료.
class _Foods implements RegisteredFoodRepository {
  List<RegisteredFood> foods = [];

  @override
  Future<List<RegisteredFood>> fetchLocal() async => foods;

  @override
  Future<List<RegisteredFood>> fetchAll() async => foods;

  @override
  Future<RegisteredFood> register(FoodDraft draft) async {
    final food = RegisteredFood(
      id: 'food-${foods.length}',
      name: draft.name,
      kind: draft.kind,
      nutrients: draft.nutrients,
    );
    foods = [...foods, food];
    return food;
  }

  @override
  Future<void> delete(String id) async =>
      foods = [...foods.where((f) => f.id != id)];
}

/// 성분표에서 단백질과 열량만 읽힌다.
class _Labels implements FoodLabelRepository {
  FoodLabelUsage usage = const FoodLabelUsage(
      dailyLimit: 3, remaining: 0, blocked: FoodLabelBlock.dailyLimit);

  @override
  Future<FoodLabelUsage> fetchUsage() async => usage;

  @override
  Future<Uint8List?> pickPhoto({required bool fromCamera}) async =>
      Uint8List.fromList([1]);

  @override
  Future<FoodLabelReading> read(Uint8List photo) async =>
      FoodLabelRead(usage, const {
        Nutrient.protein: NutrientAmount(18, NutrientBound.min),
        Nutrient.energy: NutrientAmount(3.5),
      });
}

class _PetList extends PetListViewModel {
  _PetList(this.ids);

  final List<String> ids;

  @override
  Future<List<Pet>> build() async => [for (final id in ids) testPet(id)];
}

/// 서버 없이 바로 바뀌는 보고 있는 새.
class _SlowPetList extends PetListViewModel {
  _SlowPetList(this._pets);

  final Future<List<Pet>> _pets;

  @override
  Future<List<Pet>> build() => _pets;
}

class _ActivePet extends ControllableActivePet {
  _ActivePet() : super(initial: testPet('p1'));

  @override
  Future<void> switchPet(String petId) async => setPet(testPet(petId));
}

/// 어제까지 [days]일째이고, 기기에 저장한 체중을 더해 돌려준다.
class _Streaks extends Fake implements StreakRepository {
  _Streaks(this.days, this.saved, this.answer, this.shown);

  final int days;
  final List<WeightRecord> Function() saved;

  /// 있으면 이 기기에서 받은 적이 없고, 이때 처음 받는다.
  final Completer<void>? answer;

  /// 이 휴대폰에서 보인 것과 날. 앱을 다시 켜도 남는다.
  final Set<(StreakMoment, DateTime)> shown;

  @override
  Future<Set<StreakMoment>> shownOn(DateTime day) async =>
      {for (final (moment, on) in shown) if (on == day) moment};

  @override
  Future<void> rememberShown(StreakMoment moment, DateTime day) async =>
      shown.add((moment, day));

  @override
  final Listenable changes = ChangeNotifier();

  @override
  Future<Streak?> local() async {
    if (!(answer?.isCompleted ?? true)) return null;
    final now = DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1, 12);
    String key(DateTime d) => d.toIso8601String().split('T').first;
    final streak = Streak.fromJson({
      'best': 12,
      'has_uncounted_history': false,
      'last_run': {
        'length': days,
        'day': key(yesterday),
        'entered_at': yesterday.toUtc().toIso8601String(),
        'utc_offset_minutes': yesterday.timeZoneOffset.inMinutes,
      },
      'recent_days': [key(yesterday)],
      'last_weighed': <String, dynamic>{},
    });
    return saved().where((r) => r.id!.startsWith('m')).fold<Streak>(
          streak,
          (s, r) => s.add(r.petId, r.date, StreakEntry.now(now)),
        );
  }

  @override
  Future<Streak?> fetch() async {
    await answer?.future;
    return local();
  }
}

/// 축하 시트를 열려고 하면 실패한다.
class _BrokenCelebration extends StreakViewModel {
  @override
  void celebrated() => throw StateError('celebration');
}

class _Shelters extends Fake implements ShelterRepository {
  final _seen = <String, DateTime>{};

  @override
  Future<List<Shelter>> getMine() async => const [];

  @override
  Future<List<ShelterQuestion>> getQuestions() async => const [];

  /// 휴대폰의 저장소를 읽지 못한다.
  bool broken = false;

  @override
  Future<bool> sawFirstWeight(String petId, DateTime day) async =>
      broken ? throw Exception('storage') : _seen[petId] == day;

  @override
  Future<void> rememberFirstWeight(String petId, DateTime day) async =>
      _seen[petId] = day;
}

class _NoNotifications extends Fake implements NotificationRepository {
  @override
  final ValueNotifier<String?> currentUserId = ValueNotifier('test-user');

  @override
  final ValueNotifier<Set<String>> openedFromPush = ValueNotifier(const {});

  @override
  Future<List<AppNotification>> fetch({
    int? limit,
    bool unreadOnly = false,
  }) async =>
      const [];

  @override
  Stream<List<AppNotification>> subscribe() => const Stream.empty();
}

/// 네 단계를 마치고 완료 화면에 있는 새 등록.
class _RegisteredBird extends BirdRegistrationViewModel {
  @override
  BirdRegistrationState build() => BirdRegistrationState(
        step: BirdRegistrationStep.done,
        registered: testPet('p1'),
      );
}

void main() {
  late _MockWeightRepository repo;
  late List<WeightRecord> records;
  late _HealthRepository health;
  late _Meals meals;
  late _Foods foods;
  late _Notes notes;
  late List<String> birds;
  late _Labels labels;
  late FakeFriends friends;

  /// 쉼터 기능을 켠다. 연결한 쉼터는 없다.
  late bool shelterOn;
  late _Shelters shelters;
  late Completer<void>? streakAnswer;
  late Set<(StreakMoment, DateTime)> streakShown;

  setUpAll(() {
    registerFallbackValue(
        WeightRecord(petId: 'p', date: DateTime(2026), weight: 1));
    registerFallbackValue(DateTime(2026));
  });

  late DateTime Function() now;

  setUp(() {
    friends = FakeFriends();
    SharedPreferences.setMockInitialValues({});
    repo = _MockWeightRepository();
    records = [];
    health = _HealthRepository();
    meals = _Meals();
    foods = _Foods();
    notes = _Notes();
    birds = ['p1'];
    shelterOn = false;
    shelters = _Shelters();
    streakAnswer = null;
    streakShown = {};
    now = DateTime.now;
    Future<List<WeightRecord>> recordsOf(Invocation i) async => [
          ...records.where((r) => r.petId == i.namedArguments[#petId]),
        ];
    when(() => repo.fetchLocal(petId: any(named: 'petId')))
        .thenAnswer(recordsOf);
    when(() => repo.fetchAll(petId: any(named: 'petId')))
        .thenAnswer(recordsOf);
    labels = _Labels();
    when(() => repo.saveRecord(any())).thenAnswer((i) async {
      final record = i.positionalArguments.single as WeightRecord;
      final saved = record.copyWith(
        id: 'm${records.length}',
        date: DateUtils.dateOnly(record.date),
        createdAt: DateTime.now(),
      );
      records = [...records, saved];
      return saved;
    });
  });

  WeightRecord record(int daysAgo, double weight) {
    final now = DateTime.now();
    return WeightRecord(
      id: 'old-$daysAgo',
      petId: 'p1',
      date: DateTime(now.year, now.month, now.day - daysAgo),
      weight: weight,
      recordedHour: 0,
      recordedMinute: 0,
      createdAt: DateTime(2026),
    );
  }

  List<Override> overrides({int streak = 3}) => [
        healthStateRepositoryProvider.overrideWithValue(health),
        friendRepositoryProvider.overrideWithValue(friends),
        streakRepositoryProvider
            .overrideWithValue(_Streaks(streak, () => records, streakAnswer, streakShown)),
        weightRepositoryProvider.overrideWithValue(repo),
        mealRepositoryProvider.overrideWithValue(meals),
        registeredFoodRepositoryProvider.overrideWithValue(foods),
        foodLabelRepositoryProvider.overrideWithValue(labels),
        dailyRecordRepositoryProvider.overrideWithValue(notes),
        activePetViewModelProvider.overrideWith(_ActivePet.new),
        petListViewModelProvider.overrideWith(() => _PetList(birds)),
        clockProvider.overrideWithValue(() => now()),
        if (shelterOn) ...[
          featureEnabledProvider.overrideWith(
            (_, feature) => feature == AppFeature.shelter,
          ),
          shelterRepositoryProvider.overrideWithValue(shelters),
        ],
      ];

  Future<void> open(WidgetTester tester, {int streak = 3}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final container = ProviderContainer(overrides: [
      ...overrides(streak: streak),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      recordTestApp(container: container, home: const RecordsHomeScreen()),
    );
    await pumpFrames(tester);
  }

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.text('체중 기록하기'));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<WeightRecord> save(WidgetTester tester) async {
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    return verify(() => repo.saveRecord(captureAny())).captured.last
        as WeightRecord;
  }

  testWidgets('어제 값에서 시작해 버튼으로 고치고 저장하면 바로 보인다', (tester) async {
    records = [record(1, 38.9)];
    await open(tester);
    await openSheet(tester);
    expect(find.text('38.9'), findsOneWidget);
    expect(find.text('가운데 = 어제 38.9g'), findsOneWidget);

    await tester.tap(find.text('−0.1'));
    await tester.tap(find.text('−0.1'));
    await tester.tap(find.text('−0.1'));
    await tester.pump();
    expect(find.text('38.6'), findsOneWidget);

    final saved = await save(tester);
    expect(saved.weight, 38.6);
    expect(saved.hasTime, isTrue);
    expect(findHealthText('오늘 38.6g · 어제보다 0.3g 줄었어요'), findsOneWidget);
  });

  testWidgets('체중 입력을 시작하고 저장한 것을 이용 통계에 남긴다', (tester) async {
    final events = recordAnalyticsEvents();
    records = [record(1, 38.9)];
    await open(tester);
    await openSheet(tester);
    expect(events, [
      'button_tap button_id=weight_record_open screen=/',
      'record_input_start record_type=weight entry_point=record_tab',
    ]);

    events.clear();
    await save(tester);
    expect(
      events.where((e) => e.startsWith('record_input_saved')),
      ['record_input_saved record_type=weight entry_point=record_tab'],
    );
  });

  testWidgets('저장하지 않고 닫으면 시작만 남는다', (tester) async {
    final events = recordAnalyticsEvents();
    records = [record(1, 38.9)];
    await open(tester);
    await openSheet(tester);
    await tester.tapAt(const Offset(195, 20));
    await tester.pumpAndSettle();
    expect(events.last, startsWith('record_input_start'));
  });

  testWidgets('숫자를 지운 채 저장하면 닫지 않고 전 값을 다시 보여 준다', (tester) async {
    records = [record(1, 38.9)];
    await open(tester);
    await openSheet(tester);
    await tester.tap(find.text('38.9'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '');
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    verifyNever(() => repo.saveRecord(any()));
    expect(find.text('38.9'), findsOneWidget);
    expect((await save(tester)).weight, 38.9);
  });

  testWidgets('시트를 열어 둔 채 자정이 지나면 연 날의 기록으로 저장한다', (tester) async {
    final today = DateUtils.dateOnly(DateTime.now());
    now = () => today.add(const Duration(hours: 23, minutes: 59));
    records = [record(1, 38.9)];
    await open(tester);
    await openSheet(tester);
    now = () => today.add(const Duration(days: 1, minutes: 1));
    final weight = await save(tester);
    expect((weight.date, weight.recordedHour, weight.recordedMinute),
        (today, 23, 59));
  });

  testWidgets('연결이 없어도 크게 줄어든 체중은 바로 알리고, 서버의 답이 오면 그것을 따른다', (tester) async {
    health.limits = AlertLimits(
        asOf: DateTime.now(), weight: 35, moods: const ['sick']);
    records = [record(1, 38.9)];
    await open(tester);
    Future<void> weigh(String grams) async {
      await openSheet(tester);
      final shown = records.last.weight.toStringAsFixed(1);
      await tester.tap(find.text(shown));
      await tester.pump();
      await tester.enterText(find.byType(TextField), grams);
      await save(tester);
    }

    await weigh('35.0');
    expect(findHealthText('한 번 더 재볼까요? · 오늘 35.0g'), findsOneWidget);
    expect(find.text('기록을 비교한 결과이며 진단이 아니에요'), findsOneWidget);

    health.state = HealthState(
      petId: 'p1',
      message: HealthMessage.stable,
      lastWeight: 35,
      lastWeightDate: DateTime.now(),
    );
    health.recordsArrived.value++;
    await tester.pumpAndSettle();
    expect(findHealthText('평소와 비슷해요 · 오늘 35.0g'), findsOneWidget);
  });

  group('체중 알림', () {
    HealthState judged(
      HealthMessage message, {
      HealthNotice? notice,
      double? months,
      double usual = -0.12,
      bool eating = false,
      bool resets = false,
      bool asks = false,
      BirdCare? care,
      List<DateTime> visits = const [],
      List<EndedCare> ended = const [],
    }) => HealthState(
          petId: 'p1',
          message: message,
          notice: notice,
          changeFromMonthsAgo: months,
          comparedMonths: months == null ? null : 6,
          changeFromUsual: usual,
          droppedOn: DateTime(2026, 3, 4),
          checkWeight: (date: DateTime(2026, 12, 3), weight: 950),
          eatingButLosing: eating,
          visitResetsUsual: resets,
          asksIfCareEnded: asks,
          care: care,
          vetVisits: visits,
          endedCare: ended,
          lastWeight: 38.9,
          lastWeightDate: DateUtils.dateOnly(records.last.date),
          limits: AlertLimits(asOf: DateTime.now()),
        );

    testWidgets('무엇이 달라졌고 무엇을 하면 좋은지 말한다', (tester) async {
      records = [record(0, 38.9)];
      for (final (notice, words) in [
        (HealthNotice.noEnergy, '지금 조류 병원에 전화'),
        (HealthNotice.noEnergyLaying, '지금 바로 조류 병원에 전화'),
        (HealthNotice.bigDrop, '오늘 조류 병원에 전화'),
        (HealthNotice.losing, '계속 재 보세요'),
        (HealthNotice.losingWeaning, '이유 중에는 조금 줄 수 있어요'),
        (HealthNotice.slowlyLosing, '두세 달 전보다 8% 가벼워요'),
        (HealthNotice.lighterThanBefore, '약 6개월 전보다 8% 가벼워요. 다음 진료 때'),
        (HealthNotice.bigDropHeld, '2026년 3월에 줄어든 뒤 아직 돌아오지 않았어요. 그 전보다 12% 가벼워요. 진료받았거나 지금이 평소 체중이면'),
        (HealthNotice.checkWeight, '12월 3일에 적은 950g이 다른 기록과 크게 달라요'),
        (HealthNotice.notGaining, '조류 병원에 물어보세요'),
        (HealthNotice.fastGainMaybeEgg, '알 때문일 수도'),
        (HealthNotice.unknown, '조류 병원에 물어보세요'),
      ]) {
        health.state = judged(HealthMessage.changed, notice: notice, months: -0.08);
        await tester.pumpWidget(const SizedBox());
        await open(tester);
        expect(find.textContaining(words), findsOneWidget, reason: '$notice');
        expect(
          find.text('진료받았거나 이유가 있나요?'),
          notice.canBeMarked ? findsOneWidget : findsNothing,
          reason: '$notice',
        );
      }
    });

    testWidgets('먹이는 줄지 않았는데 체중이 줄었으면 그것도 말한다', (tester) async {
      records = [record(0, 38.9)];
      health.state =
          judged(HealthMessage.changed, notice: HealthNotice.bigDrop, eating: true);
      await open(tester);
      expect(find.textContaining('먹이는 줄지 않았는데'), findsOneWidget);
    });

    testWidgets('진료받았다고 표시하면 알림이 끝난다. 연결이 없으면 그대로다', (tester) async {
      records = [record(0, 38.9)];
      health.state =
          judged(HealthMessage.changed, notice: HealthNotice.bigDrop, resets: true);
      await open(tester);
      await tap(tester, '진료받았거나 이유가 있나요?');
      await tap(tester, '진료받았어요');
      // 무엇이 바뀌는지 되묻는다. 취소하면 아무것도 하지 않는다.
      expect(find.textContaining('지금 체중을 새 평소로 삼고'), findsNWidgets(2));
      await tap(tester, '취소');
      expect(health.visits, isEmpty);
      expect(find.textContaining('저장하지 못했어요'), findsNothing);
      await tap(tester, '진료받았어요');
      await tap(tester, '표시하기');
      expect(health.visits, isEmpty);
      expect(find.textContaining('저장하지 못했어요'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 5));

      final before = health.state;
      final today = DateUtils.dateOnly(DateTime.now());
      health
        ..after = judged(HealthMessage.stable, visits: [today])
        ..undone = before;
      await tap(tester, '진료받았어요');
      await tap(tester, '표시하기');
      expect(health.visits.single, today);
      expect(find.textContaining('10% 이상 줄었어요'), findsNothing);
      expect(find.textContaining('체중 기록은 평소와 비슷해요'), findsOneWidget);
      // 시트가 열린 채라 바로 되돌릴 수 있고, 되돌리면 알림이 다시 나온다.
      expect(find.text('진료받았어요'), findsNothing);
      await tap(tester, '되돌리기');
      expect(health.visits, isEmpty);
      expect(find.textContaining('10% 이상 줄었어요'), findsOneWidget);
      expect(find.text('진료받았어요'), findsOneWidget);
    });

    testWidgets('알릴 것이 없을 때는 방문만 적는다고 말한다', (tester) async {
      records = [record(0, 38.9)];
      health.state = judged(
        HealthMessage.stable,
        asks: true,
        care: (state: CareState.laying, since: DateTime(2026, 9, 1)),
        visits: [DateTime(2026, 11, 2)],
      );
      await open(tester);
      await tap(tester, '산란기가 끝났나요?'); // 켠 지 오래된 상태는 끝났는지 묻는다
      expect(find.textContaining('비교하는 평소 체중은 바뀌지 않아요'), findsOneWidget);
      expect(find.textContaining('2026년 11월 2일에'), findsOneWidget);
      health.undone = judged(HealthMessage.stable);
      await tap(tester, '잘못 표시했어요');
      expect(find.text('산란기가 끝났나요?'), findsNothing);
      expect(find.text('잘못 표시했어요'), findsNothing);
    });

    testWidgets('끝난 감량 표시도 잘못이면 거둘 수 있다', (tester) async {
      records = [record(0, 38.9)];
      final since = DateTime(2026, 11, 20);
      health.state = judged(
        HealthMessage.stable,
        asks: true,
        care: (state: CareState.laying, since: DateTime(2026, 9, 1)),
        ended: [
          (state: CareState.plannedLoss, since: since, until: DateTime(2026, 12, 1)),
        ],
      );
      await open(tester);
      await tap(tester, '산란기가 끝났나요?');
      expect(find.text('수의사와 정한 감량 · 11월 20일 – 12월 1일'), findsOneWidget);
      health.undone = judged(HealthMessage.changed, notice: HealthNotice.bigDrop);
      await tap(tester, '되돌리기');
      expect(health.forgotten, [since]);
      expect(find.textContaining('수의사와 정한 감량 ·'), findsNothing);
      expect(find.textContaining('10% 이상 줄었어요'), findsOneWidget);
    });

    testWidgets('오래전에 줄고 그대로면 지금이 평소라고 표시할 수 있다', (tester) async {
      records = [record(0, 38.9)];
      health.state =
          judged(HealthMessage.changed, notice: HealthNotice.bigDropHeld, resets: true);
      await open(tester);
      expect(find.textContaining('전화해 주세요'), findsNothing);
      await tap(tester, '진료받았거나 이유가 있나요?');
      expect(find.text('지금이 평소 체중이에요'), findsOneWidget);
    });

    testWidgets('조금 돌아온 새에게는 10% 넘게 줄었다고 하지 않는다', (tester) async {
      records = [record(0, 38.9)];
      health.state =
          judged(HealthMessage.changed, notice: HealthNotice.bigDrop, usual: -0.07);
      await open(tester);
      expect(find.textContaining('아직 다 돌아오지 않았어요'), findsOneWidget);
      expect(find.textContaining('10% 이상'), findsNothing);
      expect(find.textContaining('오늘 조류 병원에 전화'), findsOneWidget);
    });

    testWidgets('조금 가벼워진 새는 비슷하다고도, 살펴보라고도 하지 않는다', (tester) async {
      records = [record(0, 38.9)];
      health.state = judged(HealthMessage.slightlyLighter, months: -0.08);
      await open(tester);
      expect(find.text('약 6개월 전보다 8% 가벼워요.'), findsOneWidget);
      expect(find.textContaining('비슷해요'), findsNothing);
      expect(health.state!.message.needsAttention, isFalse);
    });

    testWidgets('정한 감량이라고 표시하면 그렇게 말한다', (tester) async {
      records = [record(0, 38.9)];
      health
        ..state = judged(HealthMessage.changed, notice: HealthNotice.slowlyLosing, months: -0.08)
        ..after = judged(HealthMessage.plannedLoss, notice: HealthNotice.plannedLoss);
      await open(tester);
      await tap(tester, '진료받았거나 이유가 있나요?');
      await tap(tester, '수의사와 정한 감량');
      expect(find.textContaining('천천히 줄 때의 알림만 꺼요'), findsOneWidget);
      await tap(tester, '저장');
      expect(health.sent.single.$1, CareState.plannedLoss);
      expect(DateUtils.isSameDay(health.sent.single.$2, DateTime.now()), isTrue);
      expect(findHealthText('정한 감량 중이에요 · 오늘 38.9g'), findsOneWidget);
    });
  });

  testWidgets('저장한 체중이 서버에 도착하면 건강 상태로 바뀐다', (tester) async {
    HealthState judged(double weight, HealthMessage message) => HealthState(
          petId: 'p1',
          message: message,
          lastWeight: weight,
          lastWeightDate: DateUtils.dateOnly(records.last.date),
        );
    records = [record(1, 38.9)];
    health.state = judged(38.9, HealthMessage.stable);
    await open(tester);
    expect(findHealthText('체중 기록은 평소와 비슷해요 · 어제 38.9g'), findsOneWidget);
    // 체중만 본 것이라고 함께 알린다.
    expect(find.text('체중이 그대로여도 아플 수 있어요. 진단이 아니에요'), findsOneWidget);

    await openSheet(tester);
    await tester.tap(find.text('38.9'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '30.0');
    await save(tester);
    // 아직 이 체중으로 계산한 상태가 아니다.
    expect(find.textContaining('평소와'), findsNothing);
    expect(findHealthText('오늘 30.0g · 어제보다 8.9g 줄었어요'), findsOneWidget);

    health.state = judged(30, HealthMessage.reweigh);
    health.recordsArrived.value++;
    await tester.pumpAndSettle();
    expect(findHealthText('한 번 더 재볼까요? · 오늘 30.0g'), findsOneWidget);
  });

  testWidgets('기록이 모자라면 비슷하다고 하지 않고 몇 번 더 필요한지 알린다', (tester) async {
    health.state = const HealthState(
      petId: 'p1',
      message: HealthMessage.needRecords,
      recordsNeeded: 4,
    );
    await open(tester);
    expect(find.text('아직 체중 기록이 없어요'), findsOneWidget);
    expect(find.text('4번 더 재면 평소와 비교할 수 있어요'), findsOneWidget);
  });

  testWidgets('첫 기록을 저장하면 시작했다는 말과 남은 횟수가 보인다', (tester) async {
    HealthState needs(int count) => HealthState(
          petId: 'p1',
          message: HealthMessage.needRecords,
          recordsNeeded: count,
          lastWeight: records.lastOrNull?.weight,
          lastWeightDate: records.lastOrNull?.date,
        );
    health.state = needs(4);
    await open(tester);
    await openSheet(tester);
    await save(tester);
    health.state = needs(3);
    health.recordsArrived.value++;
    await tester.pumpAndSettle();
    expect(findHealthText('첫 기록이에요 · 오늘 50.0g'), findsOneWidget);
    expect(find.text('3번 더 재면 평소와 비교할 수 있어요'), findsOneWidget);
    expect(find.textContaining('부족해요'), findsNothing);

    // 앞선 날의 기록이 있으면 첫 기록이 아니다.
    records = [record(3, 49), ...records];
    health.recordsArrived.value++;
    await tester.pumpAndSettle();
    expect(find.textContaining('첫 기록이에요'), findsNothing);
    expect(findHealthText('오늘 50.0g · 지난 기록보다 1.0g 늘었어요'), findsOneWidget);
  });

  /// [text]가 있는 상태 줄에서 마지막 "·" 뒤의 말이 어느 폭에서도 한 줄에 있다.
  Future<void> expectLastPartUnbroken(WidgetTester tester, String text) async {
    for (var width = 320.0; width <= 430; width += 5) {
      tester.view.physicalSize = Size(width, 844);
      await tester.pump();
      final line = tester.renderObject<RenderParagraph>(find.descendant(
        of: findHealthText(text),
        matching: find.byType(RichText),
      ));
      final plain = line.text.toPlainText(includeSemanticsLabels: false);
      final tops = {
        for (final box in line.getBoxesForSelection(TextSelection(
          baseOffset: plain.lastIndexOf('·') + 2,
          extentOffset: plain.length,
        )))
          box.top,
      };
      expect(tops, hasLength(1), reason: '폭 $width');
    }
  }

  testWidgets('지난 기록의 날짜는 어느 폭에서도 중간에 끊기지 않는다', (tester) async {
    records = [record(9, 38.9)];
    final date = records.single.date;
    health.state = HealthState(
      petId: 'p1',
      message: HealthMessage.stable,
      lastWeight: 38.9,
      lastWeightDate: date,
    );
    await open(tester);
    // 화면 읽기에는 줄바꿈을 막는 글자를 넣지 않는다.
    expect(
      find.bySemanticsLabel(RegExp(
        '비슷해요 · 지난 기록 38.9g · ${date.month}월 ${date.day}일',
      )),
      findsOneWidget,
    );

    await expectLastPartUnbroken(tester, '지난 기록 38.9g');
  });

  testWidgets('오늘과 어제의 체중은 어느 폭에서도 갈라지지 않는다', (tester) async {
    for (final (daysAgo, day) in [(0, '오늘'), (1, '어제')]) {
      records = [record(daysAgo, 38.9)];
      health.state = HealthState(
        petId: 'p1',
        message: HealthMessage.changed,
        notice: HealthNotice.losing,
        lastWeight: 38.9,
        lastWeightDate: records.single.date,
      );
      await tester.pumpWidget(const SizedBox());
      await open(tester);
      expect(
        find.bySemanticsLabel(RegExp('· $day 38.9g')),
        findsOneWidget,
      );
      await expectLastPartUnbroken(tester, '$day 38.9g');
    }
  });

  testWidgets('이력을 받지 못했으면 첫 기록이라고 하지 않는다', (tester) async {
    when(() => repo.fetchAll(petId: any(named: 'petId')))
        .thenThrow(Exception('offline'));
    await open(tester);
    await openSheet(tester);
    expect(find.text('첫 기록이에요'), findsNothing);
    await save(tester);
    expect(findHealthText('오늘 50.0g'), findsOneWidget);
    expect(find.textContaining('첫 기록이에요'), findsNothing);
  });

  testWidgets('첫날 두 번째로 재면 첫 기록이라고 하지 않는다', (tester) async {
    await open(tester);
    await openSheet(tester);
    await save(tester);
    expect(findHealthText('첫 기록이에요 · 오늘 50.0g'), findsOneWidget);
    records = [...records, records.single.copyWith(id: 'm-second')];
    health.recordsArrived.value++;
    await tester.pumpAndSettle();
    expect(findHealthText('오늘 50.0g'), findsOneWidget);
    expect(find.textContaining('첫 기록이에요'), findsNothing);
  });

  testWidgets('첫 기록은 품종을 몰라도 시작값이 있고, 끌거나 직접 쳐서 고친다', (tester) async {
    await open(tester);
    expect(find.text('아직 체중 기록이 없어요'), findsOneWidget);
    await openSheet(tester);
    expect(find.text('첫 기록이에요'), findsOneWidget);

    await tester.drag(find.bySemanticsLabel('체중 다이얼'), const Offset(60, 0));
    await tester.pump();
    final dragged = double.parse(tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .firstWhere((t) => RegExp(r'^\d+\.\d$').hasMatch(t)));
    expect(dragged, greaterThan(50));

    await tester.tap(find.text(dragged.toStringAsFixed(1)));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '92.4');

    expect((await save(tester)).weight, 92.4);
    expect(findHealthText('첫 기록이에요 · 오늘 92.4g'), findsOneWidget);
  });

  testWidgets('측정 시간을 바꿔 저장한다', (tester) async {
    records = [record(1, 38.9)];
    await open(tester);
    await openSheet(tester);

    await tester.tap(find.textContaining('시간 바꾸기'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    // 0시 0분은 언제 돌려도 지금보다 늦지 않다.
    final fields = find.descendant(
      of: find.byType(TimePickerDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.first, '12');
    await tester.enterText(fields.last, '00');
    await tester.tap(find.text('오전'));
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();

    final saved = await save(tester);
    expect((saved.recordedHour, saved.recordedMinute), (0, 0));
  });

  Future<void> openWithRouter(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final container = ProviderContainer(overrides: [
    ...overrides(),
  ]);
    addTearDown(container.dispose);
    final router = GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: AppTab.records.path,
      routes: [
        tabRootRoute(AppTab.records, const RecordsHomeScreen(),
            routes: foodRoutes),
        GoRoute(
          path: '/chat',
          name: chatRouteName,
          builder: (_, state) {
            final start = state.extra! as ChatStart;
            return Text(
              '대화 ${state.uri.queryParametersAll['bird']} '
              '${start.day?.toIso8601String().split('T').first} ${start.question}',
            );
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      recordTestRouterApp(container: container, routerConfig: router),
    );
    await pumpFrames(tester);
  }

  group('체형', () {
    BirdArt art(WidgetTester tester) =>
        tester.widget<BirdArt>(find.byType(BirdArt).first);

    HealthState withShape(BodyShape shape, {double weight = 50}) => HealthState(
          petId: 'p1',
          message: HealthMessage.stable,
          lastWeight: weight,
          lastWeightDate: DateUtils.dateOnly(DateTime.now()),
          bodyShape: shape,
        );

    const plump = BodyShape(
      step: BodyStep.slightlyPlump,
      weight: 61,
      weightsUsed: 5,
      reference: (min: 35, idealMin: 42, idealMax: 58, max: 65),
    );

    testWidgets('첫 기록 전에는 흐린 새, 기록하면 바로 또렷한 새, 단계를 받으면 그 단계의 새', (tester) async {
      health.state = const HealthState(
        petId: 'p1',
        message: HealthMessage.needRecords,
        recordsNeeded: 4,
        bodyShape:
            BodyShape(unavailable: BodyShapeUnavailable.noRecentWeight),
      );
      await open(tester);
      expect(art(tester).faint, isTrue);
      expect(find.text('첫 체중을 기록하면 체형을 알려 드려요'), findsOneWidget);

      await openSheet(tester);
      await save(tester);
      expect((art(tester).faint, art(tester).step), (false, null));

      health.state = withShape(plump);
      health.recordsArrived.value++;
      await tester.pumpAndSettle();
      expect(art(tester).step, BodyStep.slightlyPlump);
      // 화면 읽기에는 이름 없이 자리만 알린다.
      expect(
        tester.getSemantics(find.bySemanticsLabel('새 프로필 보기')),
        isSemantics(value: '체형 5단계 중 4단계'),
      );
    });
  });

  testWidgets('건강 알림이 있는 동안에는 반짝이지 않는 새를 보인다', (tester) async {
    BirdArt art() => tester.widget<BirdArt>(find.byType(BirdArt).first);
    HealthState judged(HealthMessage message, [HealthNotice? notice]) =>
        HealthState(
          petId: 'p1',
          message: message,
          notice: notice,
          lastWeight: records.last.weight,
          lastWeightDate: DateUtils.dateOnly(records.last.date),
        );
    Future<void> judge(HealthMessage message, [HealthNotice? notice]) async {
      health.state = judged(message, notice);
      health.recordsArrived.value++;
      await tester.pumpAndSettle();
    }

    /// 새 위에 겹치는 축하 반짝이.
    double sparkle() => tester
        .widget<AnimatedOpacity>(find
            .ancestor(
              of: find.byWidgetPredicate(
                (w) =>
                    w is SvgPicture &&
                    '${w.bytesLoader}'.contains('bird_sparkle'),
              ),
              matching: find.byType(AnimatedOpacity),
            )
            .first)
        .opacity;

    records = [record(1, 38.9)];
    health.state = judged(HealthMessage.changed, HealthNotice.bigDrop);
    await open(tester);
    expect((art().calm, art().step), (true, null));

    // 새로 잰 체중의 답을 받기 전에도 앞선 알림을 따른다. 저장한 것을 축하하는 반짝이도
    // 그리지 않고 +1만 보인다.
    await openSheet(tester);
    await save(tester);
    expect((art().calm, sparkle()), (true, 0));
    expect(find.textContaining('+1'), findsOneWidget);

    await judge(HealthMessage.stable);
    expect((art().calm, sparkle()), (false, 1));
    // 서버가 늦게 알림을 주면 그때 거둔다.
    await judge(HealthMessage.reweigh);
    expect((art().calm, sparkle()), (true, 0));
    expect(find.textContaining('+1'), findsOneWidget);
    // 정한 감량 중이고 알릴 것이 없으면 평소의 새다.
    await judge(HealthMessage.plannedLoss, HealthNotice.plannedLoss);
    expect(art().calm, isFalse);
  });

  group('체중 다음 사료', () {
    const powder = RegisteredFood(
        id: 'powder', name: '이유식 파우더', kind: FoodKind.formula);
    const pellet =
        RegisteredFood(id: 'pellet', name: '소형 펠릿', kind: FoodKind.pellet);

    Meal meal(int daysAgo, RegisteredFood food, double grams) {
      final now = DateTime.now();
      return Meal(
        id: 'old-$daysAgo-${food.id}',
        petId: 'p1',
        date: DateTime(now.year, now.month, now.day - daysAgo),
        hour: 20,
        minute: 0,
        foodId: food.id,
        foodName: food.name,
        grams: grams,
      );
    }

    testWidgets('마지막 사료와 양에서 시작하고, 사료를 바꾸면 그 사료의 양이 된다',
        (tester) async {
      records = [record(1, 38.9)];
      foods.foods = [pellet, powder];
      meals.meals = [meal(3, pellet, 9), meal(1, powder, 6)];
      await open(tester);
      await openSheet(tester);
      await save(tester);

      await tap(tester, '사료 기록하기');
      expect(find.text('Bird p1 사료'), findsOneWidget);
      expect(find.text('어제 6g · 이유식 파우더'), findsOneWidget);
      final wheel = find.bySemanticsLabel('사료 양');
      expect(tester.getSemantics(wheel), isSemantics(value: '6g'));

      await tester.tap(find.text('소형 펠릿'));
      await tester.pumpAndSettle();
      expect(tester.getSemantics(wheel), isSemantics(value: '9g'));

      // 가운데 아래 숫자를 누르면 1g 늘어난다.
      await tester.tapAt(tester.getCenter(wheel) + const Offset(0, 40));
      await tester.pumpAndSettle();
      await tester.tap(find.text('저장'));
      await tester.pumpAndSettle();

      final saved = meals.saved.single;
      expect((saved.petId, saved.foodId, saved.foodName, saved.grams),
          ('p1', 'pellet', '소형 펠릿', 10.0));
      expect(saved.date, DateUtils.dateOnly(DateTime.now()));
      expect(saved.hour, isNotNull);
      expect(find.text('Bird p1 사료'), findsNothing);
    });

    testWidgets('사료 시트를 열어 둔 채 자정이 지나도 연 날의 기록으로 저장한다', (tester) async {
      final today = DateUtils.dateOnly(DateTime.now());
      now = () => today.add(const Duration(hours: 23, minutes: 59));
      foods.foods = [powder];
      await open(tester);
      await openSheet(tester);
      await save(tester);
      await tap(tester, '사료 기록하기');
      now = () => today.add(const Duration(days: 1, minutes: 1));
      await tap(tester, '저장');
      final saved = meals.saved.single;
      expect((saved.date, saved.hour, saved.minute), (today, 23, 59));
    });

    testWidgets('건너뛰면 사료 없이 체중만 남는다', (tester) async {
      foods.foods = [powder];
      await open(tester);
      await openSheet(tester);
      await save(tester);
      await tap(tester, '사료 기록하기');
      expect(find.text('이유식 파우더 첫 기록이에요'), findsOneWidget);

      await tester.tap(find.text('건너뛰기'));
      await tester.pumpAndSettle();
      expect(meals.saved, isEmpty);
      expect(find.text('Bird p1 사료'), findsNothing);
      expect(findHealthText('첫 기록이에요 · 오늘 50.0g'), findsOneWidget);
      expect(find.text('메모 남기기'), findsOneWidget);
    });

    testWidgets('등록한 사료가 없으면 성분을 적어 등록하고 바로 기록한다', (tester) async {
      await openWithRouter(tester);
      await openSheet(tester);
      await save(tester);
      await tap(tester, '사료 기록하기');

      await tester.tap(find.text('사료 등록'));
      await tester.pumpAndSettle();
      expect(find.text('오늘 3번 중 0번 남았어요'), findsOneWidget);

      // 횟수를 다 써도 직접 입력으로 이어진다.
      await tester.tap(find.text('성분표 찍기'));
      await tester.pumpAndSettle();
      expect(find.text('오늘 성분표 읽기 3번을\n다 썼어요'), findsOneWidget);
      await tester.tap(find.text('직접 입력하기'));
      await tester.pumpAndSettle();

      // 이름이 없거나 성분이 말이 안 되면 등록하지 않는다.
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(1), '180');
      await tester.pump();
      expect(find.text('조단백질: 100%를 넘을 수 없어요'), findsOneWidget);
      await tester.ensureVisible(find.text('저장').last);
      await tester.tap(find.text('저장').last);
      await tester.pumpAndSettle();
      expect(foods.foods, isEmpty);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      await tester.enterText(fields.at(0), ' 소형 펠릿 ');
      await tester.enterText(fields.at(1), '18');
      await tester.pump();
      expect(find.text('0.18g'), findsOneWidget);
      await tester.enterText(fields.at(5), '0.8');
      await tester.pump();
      expect(find.text('8mg'), findsOneWidget);
      // 쓰기를 마친 칸은 봉지에 적힌 모양으로 보인다.
      expect(find.text('18% 이상'), findsOneWidget);

      await tester.ensureVisible(find.text('저장').last);
      await tester.tap(find.text('저장').last);
      await tester.pumpAndSettle();
      final food = foods.foods.single;
      expect((food.name, food.kind), ('소형 펠릿', FoodKind.pellet));
      expect(food.nutrients.keys, [Nutrient.protein, Nutrient.calcium]);
      expect(find.text('소형 펠릿 첫 기록이에요'), findsOneWidget);

      await tester.tap(find.text('저장'));
      await tester.pumpAndSettle();
      expect((meals.saved.single.foodId, meals.saved.single.grams),
          (food.id, 5.0));
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('성분표를 찍으면 읽은 값만 채워지고, 고쳐서 등록하면 바로 고를 수 있다',
        (tester) async {
      labels.usage = const FoodLabelUsage(dailyLimit: 3, remaining: 3);
      await openWithRouter(tester);
      await openSheet(tester);
      await save(tester);
      await tap(tester, '사료 기록하기');
      await tester.tap(find.text('사료 등록'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('성분표 찍기'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('사진 찍기'));
      await tester.pumpAndSettle();

      expect(find.text('성분표에서 읽은 값'), findsOneWidget);
      expect(find.text('18% 이상'), findsOneWidget);
      expect(find.text('0.18g'), findsOneWidget);
      expect(find.text('3.5kcal/g'), findsOneWidget);
      // 나머지 여섯은 비어 있고, 예시 숫자도 보이지 않는다.
      expect(find.text('못 읽었어요'), findsWidgets);
      expect(find.text('—'), findsNWidgets(6));
      expect(find.textContaining('예: 6%'), findsNothing);

      // 값과 이상·이하를 모두 고칠 수 있다.
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(1), '20');
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('이상·이하 바꾸기'));
      await tester.pump();
      await tester.enterText(fields.at(2), '6');
      await tester.enterText(fields.at(0), '소형 펠릿');
      await tester.pump();
      expect(find.text('20% 이하'), findsOneWidget);
      expect(find.text('6% 이상'), findsOneWidget);

      await tester.ensureVisible(find.text('저장').last);
      await tester.tap(find.text('저장').last);
      await tester.pumpAndSettle();
      final food = foods.foods.single;
      expect(food.toJson()['nutrients'], {
        'protein': {'value': 20.0, 'bound': 'max'},
        'fat': {'value': 6.0, 'bound': 'min'},
        'energy': {'value': 3.5},
      });
      expect(find.text('소형 펠릿 첫 기록이에요'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
    });
  });

  group('이어서 기록하기', () {
    const powder = RegisteredFood(
        id: 'powder', name: '이유식 파우더', kind: FoodKind.formula);

    /// 이름과 "오늘 기록함"이 함께 읽히는 새 칩.
    Finder recordedChip(String name) =>
        find.bySemanticsLabel(RegExp('$name\n오늘 기록함'));

    testWidgets('체중, 사료, 메모를 마치면 다음 새로 이어지고, 모두 마치면 완료가 보인다',
        (tester) async {
      birds = ['p1', 'p2'];
      foods.foods = [powder];
      records = [record(1, 38.9)];
      await open(tester);
      expect(recordedChip('Bird p1'), findsNothing);

      await tap(tester, '체중 기록하기');
      await save(tester);
      expect(recordedChip('Bird p1'), findsOneWidget);
      expect(recordedChip('Bird p2'), findsNothing);

      await tap(tester, '사료 기록하기');
      await tap(tester, '저장');
      expect(meals.saved.single.foodId, 'powder');

      await tap(tester, '메모 남기기');
      // 아무것도 적지 않으면 저장할 것이 없다.
      await tap(tester, '저장');
      expect(find.text('오늘 기운'), findsOneWidget);
      await tap(tester, '처져요');
      await tester.enterText(find.byType(TextField), ' 씨앗에 관심을 보여요 ');
      await tester.pump();
      await tap(tester, '저장');
      final note = notes.saved.single;
      expect((note.petId, note.date, note.mood, note.notes),
          ('p1', DateUtils.dateOnly(DateTime.now()), Mood.bad, '씨앗에 관심을 보여요'));

      await tap(tester, 'Bird p2도 기록하기');
      expect(find.text('아직 체중 기록이 없어요'), findsOneWidget);
      await tap(tester, '체중 기록하기');
      expect((await save(tester)).petId, 'p2');
      await tap(tester, '사료 기록하기');
      await tap(tester, '건너뛰기');
      await tap(tester, '메모 남기기');
      await tap(tester, '건너뛰기');

      expect(find.text('오늘 Bird p2 기록 완료'), findsOneWidget);
      expect((meals.saved.length, notes.saved.length), (1, 1));
      await tap(tester, 'Bird p1');
      expect(find.text('오늘 Bird p1 기록 완료'), findsOneWidget);
    });

    group('체중을 저장한 직후의 +1, 반짝이, 쉼터 소개', () {
      const intro = '쉼터에 앉으면 체중이 자동으로 기록돼요';

      void expectCelebrating(WidgetTester tester, bool celebrating) {
        expect(
          find.text('4일째${celebrating ? ' +1' : ''} · 오늘 1마리 중 1마리 기록'),
          findsOneWidget,
        );
        final sparkle = find.byWidgetPredicate(
          (w) =>
              w is SvgPicture && '${w.bytesLoader}'.contains('bird_sparkle'),
        );
        expect(
          tester
              .widget<FadeTransition>(find
                  .ancestor(of: sparkle, matching: find.byType(FadeTransition))
                  .first)
              .opacity
              .value,
          celebrating ? 1 : 0,
        );
        expect(find.text(intro), celebrating ? findsOneWidget : findsNothing);
        expect(recordedChip('Bird p1'), findsOneWidget);
      }

      Future<void> weigh(WidgetTester tester) async {
        foods.foods = [powder];
        shelterOn = true;
        await open(tester);
        await openSheet(tester);
        await save(tester);
        expectCelebrating(tester, true);
      }

      for (final button in ['저장', '건너뛰기']) {
        testWidgets('사료 시트에서 $button 버튼을 누르면 사라진다', (tester) async {
          await weigh(tester);
          // 그냥 닫으면 아직 체중을 저장한 직후다.
          await tap(tester, '사료 기록하기');
          await tester.tapAt(const Offset(195, 20));
          await tester.pumpAndSettle();
          expectCelebrating(tester, true);

          await tap(tester, '사료 기록하기');
          await tap(tester, button);
          expect(find.text('메모 남기기'), findsOneWidget);
          expectCelebrating(tester, false);
        });
      }

      testWidgets('사료를 먼저 마친 날에는 메모를 마치면 사라진다', (tester) async {
        notes.days['p1'] = const DayProgress(skipped: {RecordStep.food});
        await weigh(tester);
        await tap(tester, '메모 남기기');
        await tap(tester, '건너뛰기');
        expectCelebrating(tester, false);
      });

      testWidgets('날짜 상세에서 사료를 더해도 사라진다', (tester) async {
        await weigh(tester);
        await tap(tester, '오늘 기록 보기·추가');
        await tester.dragUntilVisible(
          find.text('사료 추가'),
          find.byType(DayDetailView),
          const Offset(0, -200),
        );
        await tester.pumpAndSettle();
        await tap(tester, '사료 추가');
        await tap(tester, '저장');
        expect(meals.saved, hasLength(1));
        await tester.pump(const Duration(seconds: 2));
        await tester.tap(find.text('기록').first);
        await tester.pumpAndSettle();
        expectCelebrating(tester, false);
      });

      testWidgets('남은 단계가 없으면 잠시 뒤 스스로 사라진다', (tester) async {
        notes.days['p1'] =
            const DayProgress(skipped: {RecordStep.food, RecordStep.memo});
        await weigh(tester);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        expectCelebrating(tester, false);
      });

      testWidgets('오늘 체중이 지워지면 거두고, 다시 생겨도 나오지 않는다', (tester) async {
        await weigh(tester);
        final saved = records;
        records = [];
        health.recordsArrived.value++;
        await tester.pumpAndSettle();
        expect(find.textContaining('+1'), findsNothing);
        records = saved;
        health.recordsArrived.value++;
        await tester.pumpAndSettle();
        expectCelebrating(tester, false);
      });
    });

    group('쉼터가 잰 그날 첫 체중', () {
      /// 쉼터가 오늘 [petId]를 쟀다. 서버가 오늘을 연속 기록에 센다.
      WeightRecord measured([String petId = 'p1']) {
        final now = DateTime.now();
        return WeightRecord(
          id: 'm-shelter-$petId',
          petId: petId,
          date: DateTime(now.year, now.month, now.day),
          weight: 38.6,
          recordedHour: 0,
          recordedMinute: 5,
          source: 'shelter',
          createdAt: DateTime(2026),
        );
      }

      void expectSparkle(WidgetTester tester, bool shown) => expect(
            tester
                .widget<AnimatedOpacity>(find
                    .ancestor(
                      of: find.byWidgetPredicate(
                        (w) =>
                            w is SvgPicture &&
                            '${w.bytesLoader}'.contains('bird_sparkle'),
                      ),
                      matching: find.byType(AnimatedOpacity),
                    )
                    .first)
                .opacity,
            shown ? 1 : 0,
          );

      Future<void> comeBack(WidgetTester tester) async {
        for (final state in [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
          AppLifecycleState.paused,
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          tester.binding.handleAppLifecycleStateChanged(state);
        }
        await tester.pumpAndSettle();
      }

      setUp(() {
        shelterOn = true;
        birds = ['p1', 'p2'];
        foods.foods = [powder];
      });

      testWidgets('앱으로 돌아와 처음 보이면 한 번 축하하고, 다음 단계에서 사라진다',
          (tester) async {
        records = [record(1, 38.9)];
        await open(tester);
        expect(find.textContaining('+1'), findsNothing);
        expectSparkle(tester, false);

        records = [...records, measured()];
        await comeBack(tester);
        expect(find.text('4일째 +1 · 오늘 2마리 중 1마리 기록'), findsOneWidget);
        expectSparkle(tester, true);
        // 손으로 저장한 것이 아니라 쉼터를 소개하지 않는다.
        expect(find.textContaining('쉼터에 앉으면'), findsNothing);

        await tap(tester, '사료 기록하기');
        await tap(tester, '건너뛰기');
        expect(find.textContaining('+1'), findsNothing);
        expectSparkle(tester, false);
      });

      testWidgets('다른 기기에서 적은 끼니가 뒤늦게 와도 사라지지 않는다', (tester) async {
        records = [record(1, 38.9)];
        await open(tester);
        records = [...records, measured()];
        final late = meals.late = Completer<void>();
        await comeBack(tester);
        expect(find.textContaining('+1'), findsOneWidget);

        final now = DateTime.now();
        meals.meals = [
          Meal(
            id: 'other-phone',
            petId: 'p1',
            date: DateTime(now.year, now.month, now.day),
            foodId: powder.id,
            foodName: powder.name,
            grams: 6,
          ),
        ];
        late.complete();
        await tester.pumpAndSettle();
        expect(find.text('메모 남기기'), findsOneWidget);
        expect(find.textContaining('+1'), findsOneWidget);
        expectSparkle(tester, true);
      });

      testWidgets('오늘 봤는지 읽지 못했으면 다음에 다시 보고 축하한다', (tester) async {
        records = [measured()];
        shelters.broken = true;
        await open(tester);
        await tester.pumpAndSettle();
        expectSparkle(tester, false);

        shelters.broken = false;
        await comeBack(tester);
        expect(find.textContaining('+1'), findsOneWidget);
        expectSparkle(tester, true);
      });

      testWidgets('앱을 다시 켜면 또 축하하지 않는다', (tester) async {
        records = [record(1, 38.9), measured()];
        await open(tester);
        await tester.pumpAndSettle();
        expect(find.textContaining('+1'), findsOneWidget);

        await tester.pumpWidget(const SizedBox());
        await open(tester);
        await tester.pumpAndSettle();
        expect(find.text('4일째 · 오늘 2마리 중 1마리 기록'), findsOneWidget);
        expectSparkle(tester, false);
      });

      testWidgets('두 번째 새는 반짝이만 보인다. +1은 하루에 한 번이다', (tester) async {
        records = [measured(), measured('p2')];
        await open(tester);
        await tester.pumpAndSettle();
        expect(find.textContaining('+1'), findsOneWidget);

        await tap(tester, 'Bird p2');
        expectSparkle(tester, true);
        expect(find.textContaining('+1'), findsNothing);

        await tap(tester, 'Bird p1');
        expectSparkle(tester, false);
      });

      testWidgets('그날 손으로 기록한 새는 축하하지 않고, 그 값을 지워도 마찬가지다',
          (tester) async {
        records = [record(0, 38.4), measured()];
        await open(tester);
        await tester.pumpAndSettle();
        expect(find.textContaining('+1'), findsNothing);
        expectSparkle(tester, false);

        records = [measured()];
        await comeBack(tester);
        expect(find.textContaining('+1'), findsNothing);
        expectSparkle(tester, false);
      });

      testWidgets('다른 새를 손으로 저장해 +1을 봤으면 앱을 다시 켜도 반짝이만 보인다',
          (tester) async {
        await open(tester);
        await openSheet(tester);
        await save(tester);
        expect(find.textContaining('+1'), findsOneWidget);

        records = [...records, measured('p2')];
        await tester.pumpWidget(const SizedBox());
        await open(tester);
        await tap(tester, 'Bird p2');
        expectSparkle(tester, true);
        expect(find.textContaining('+1'), findsNothing);
      });

      testWidgets('쉼터 스위치가 꺼져 있으면 축하도 쉼터 안내도 없다', (tester) async {
        shelterOn = false;
        records = [measured()];
        await open(tester);
        await tester.pumpAndSettle();
        expect(find.textContaining('+1'), findsNothing);
        expectSparkle(tester, false);
        expect(find.textContaining('쉼터'), findsNothing);
      });
    });

    testWidgets('시트를 그냥 닫으면 그 단계에 머물고, 앱을 다시 켜면 남은 단계부터 한다',
        (tester) async {
      records = [record(0, 38.9)];
      foods.foods = [powder];
      await open(tester);
      await tap(tester, '사료 기록하기');
      await tester.tapAt(const Offset(195, 20));
      await tester.pumpAndSettle();
      expect(find.text('사료 기록하기'), findsOneWidget);

      await tap(tester, '사료 기록하기');
      await tap(tester, '건너뛰기');
      await tester.pumpWidget(const SizedBox());
      await open(tester);
      expect(find.text('메모 남기기'), findsOneWidget);
    });

    testWidgets('기운이 없어요면 저장한 뒤 오늘에 대해 앵박사에게 물을 수 있다', (tester) async {
      records = [record(0, 38.9)];
      notes.days['p1'] = const DayProgress(skipped: {RecordStep.food});
      await openWithRouter(tester);
      await tap(tester, '메모 남기기');
      const link = '앵박사에게도 물어보기';
      const call = '지금 조류 병원에 전화해 주세요.';
      expect(find.text(link), findsNothing);
      expect(find.text(call), findsNothing);
      expect(find.textContaining('낮잠이 아니라'), findsOneWidget);
      await tap(tester, '없어요');
      expect(find.text(call), findsOneWidget);
      await tap(tester, link);

      expect(notes.saved.single.mood, Mood.sick);
      // 대화만 열고 묻지는 않는다.
      final today = DateTime.now().toIso8601String().split('T').first;
      expect(find.text('대화 [p1] $today null'), findsOneWidget);
    });
  });

  testWidgets('그날 첫 체중을 저장하면 배지가 하루 늘고, 다시 재면 늘지 않는다', (tester) async {
    await open(tester, streak: 3);
    expect(find.text('3일째 · 오늘 1마리 중 0마리 기록'), findsOneWidget);

    await openSheet(tester);
    final weight = (await save(tester)).weight;
    expect(find.text('4일째 +1 · 오늘 1마리 중 1마리 기록'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('최고 기록 12일'), findsNothing);

    // 기록 버튼은 사료로 넘어갔어도 다시 재 보라는 말을 눌러 잴 수 있다.
    health.state = HealthState(
      petId: 'p1',
      message: HealthMessage.reweigh,
      lastWeight: weight,
      lastWeightDate: DateTime.now(),
    );
    health.recordsArrived.value++;
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('한 번 더 재볼까요?'));
    await tester.pumpAndSettle();
    await save(tester);
    expect(records, hasLength(2));
    expect(find.text('4일째 · 오늘 1마리 중 1마리 기록'), findsOneWidget);

    await tester.tap(find.textContaining('4일째'));
    await tester.pumpAndSettle();
    expect(find.text('최고 기록 12일'), findsOneWidget);
    expect(find.textContaining('지난 날짜를 나중에 채우면'), findsOneWidget);
  });

  testWidgets('연속 기록 시트에 함께하는 친구의 수가 보인다', (tester) async {
    friends.now = const Friends(friends: [
      Friend(id: 'a', streak: 3, together: FriendTogether.on),
      Friend(id: 'b', streak: 3, together: FriendTogether.requested),
    ]);
    await open(tester, streak: 3);
    await tap(tester, '3일째 · 오늘 1마리 중 0마리 기록');
    expect(find.text('최고 기록 12일 · 함께하는 친구 1명'), findsOneWidget);
  });

  group('축하 시트', () {
    const praise = '7일 연속 기록했어요! 일주일이 쌓였어요';
    const invitation = '내일도 잊지 않게 알려 드릴까요?';
    const powder = RegisteredFood(
        id: 'powder', name: '이유식 파우더', kind: FoodKind.formula);

    /// 앱의 실제 라우트를 기록 탭에서 연다. 시트가 바깥 Navigator에 열리므로 탭까지
    /// 있어야 한다. 어제까지 엿새를 이어 기록했다.
    Future<void> openOnSeventhDay(
      WidgetTester tester, [
      List<Override> more = const [],
      bool readStreakFirst = false,
    ]) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      final container = ProviderContainer(overrides: [
        ...overrides(streak: 6),
        firstUseRepositoryProvider.overrideWithValue(FakeFirstUseRepository()),
        notificationSettingsRepositoryProvider
            .overrideWithValue(FakeNotificationSettingsRepository()),
        notificationRepositoryProvider.overrideWithValue(_NoNotifications()),
        ...more,
      ]);
      addTearDown(container.dispose);
      if (readStreakFirst) await container.read(streakViewModelProvider.future);
      final router = GoRouter(
        navigatorKey: rootNavigatorKey,
        routes: AppRouter.router.configuration.routes,
        initialLocation: AppTab.records.path,
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        recordTestRouterApp(container: container, routerConfig: router),
      );
      await pumpFrames(tester);
    }

    Future<void> weighOnSeventhDay(
      WidgetTester tester, [
      List<Override> more = const [],
    ]) async {
      await openOnSeventhDay(tester, more);
      await openSheet(tester);
      await save(tester);
      expect(find.text(praise), findsNothing);
    }

    Future<void> wait(WidgetTester tester, [int seconds = 2]) async {
      await tester.pump(Duration(seconds: seconds));
      await tester.pumpAndSettle();
    }

    Future<void> closeSheet(WidgetTester tester) async {
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
    }

    testWidgets('7일째에 저절로 한 번 열리고, 닫으면 기록 알림을 권한다', (tester) async {
      foods.foods = [powder];
      await weighOnSeventhDay(tester);
      await wait(tester);
      expect(find.text(praise), findsOneWidget);
      expect(find.text(invitation), findsNothing);

      await closeSheet(tester);
      expect(find.text(praise), findsNothing);
      await wait(tester);
      expect(find.text(invitation), findsOneWidget);
      await tap(tester, '나중에');

      await tap(tester, '사료 기록하기');
      await tap(tester, '저장');
      expect(meals.saved, hasLength(1));
      await wait(tester, 5);
      expect(find.text(praise), findsNothing);

      await tap(tester, '메모 남기기');
      await tap(tester, '없어요');
      await tap(tester, '저장');
      expect(notes.saved, hasLength(1));
      await wait(tester, 5);
      expect(find.text(praise), findsNothing);
    });

    testWidgets('바로 다음 단계로 가면 그 시트를 닫은 뒤에 열린다', (tester) async {
      await weighOnSeventhDay(tester);
      await tap(tester, '사료 기록하기');
      await wait(tester, 5);
      expect(find.text(praise), findsNothing);

      await tap(tester, '건너뛰기');
      await wait(tester);
      expect(find.text(praise), findsOneWidget);
      await closeSheet(tester);
      await wait(tester);
      expect(find.text(praise), findsNothing);
      expect(find.text(invitation), findsOneWidget);
    });

    testWidgets('다른 화면을 열었으면 돌아온 뒤에 열린다', (tester) async {
      await weighOnSeventhDay(tester);
      await tester.tap(find.byTooltip('알림'));
      await tester.pumpAndSettle();
      await wait(tester, 5);
      expect(find.text(praise), findsNothing);

      await tester.tap(find.byTooltip('뒤로 가기'));
      await tester.pumpAndSettle();
      await wait(tester);
      expect(find.text(praise), findsOneWidget);
    });

    testWidgets('배지를 눌러 먼저 봤으면 저절로 다시 열리지 않는다', (tester) async {
      await weighOnSeventhDay(tester);
      await tester.tap(find.textContaining('7일째'));
      await tester.pumpAndSettle();
      expect(find.text(praise), findsOneWidget);

      await closeSheet(tester);
      await wait(tester);
      expect(find.text(praise), findsNothing);
      await wait(tester);
      expect(find.text(invitation), findsOneWidget);
    });

    group('쉼터가 잰 체중으로 7일째가 되면', () {
      setUp(() {
        shelterOn = true;
        final now = DateTime.now();
        records = [
          WeightRecord(
            id: 'm-shelter',
            petId: 'p1',
            date: DateTime(now.year, now.month, now.day),
            weight: 38.6,
            recordedHour: 0,
            recordedMinute: 5,
            source: 'shelter',
            createdAt: DateTime(2026),
          ),
        ];
      });

      testWidgets('볼 때 한 번 열리고, 기록 알림은 권하지 않는다', (tester) async {
        await openOnSeventhDay(tester);
        await wait(tester);
        expect(find.text(praise), findsOneWidget);
        await closeSheet(tester);
        await wait(tester, 5);
        expect(find.text(praise), findsNothing);
        expect(find.text(invitation), findsNothing);

        // 앱을 다시 켜도 그날은 또 열리지 않는다.
        await tester.pumpWidget(const SizedBox());
        await openOnSeventhDay(tester);
        await wait(tester, 5);
        expect(find.textContaining('7일째'), findsOneWidget);
        expect(find.text(praise), findsNothing);
      });

      testWidgets('다른 화면을 보고 있으면 돌아온 뒤에 열린다', (tester) async {
        await openOnSeventhDay(tester);
        await tester.tap(find.byTooltip('알림'));
        await tester.pumpAndSettle();
        await wait(tester, 5);
        expect(find.text(praise), findsNothing);
        await tester.tap(find.byTooltip('뒤로 가기'));
        await tester.pumpAndSettle();
        await wait(tester);
        expect(find.text(praise), findsOneWidget);
      });
    });

    testWidgets('시트를 본 뒤 오늘 체중을 지우고 다시 재도 또 열리지 않는다', (tester) async {
      await weighOnSeventhDay(tester);
      await wait(tester);
      await closeSheet(tester);
      await wait(tester);
      await tap(tester, '나중에');

      records = [];
      health.recordsArrived.value++;
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('알림'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('뒤로 가기'));
      await tester.pumpAndSettle();
      expect(find.textContaining('6일째'), findsOneWidget);

      await openSheet(tester);
      await save(tester);
      expect(find.textContaining('7일째 +1'), findsOneWidget);
      await wait(tester, 5);
      expect(find.text(praise), findsNothing);
    });

    group('두 마리를 쉼터와 손으로 나누어 재도 하루에 한 번 축하한다:', () {
      WeightRecord measured(String petId) {
        final now = DateTime.now();
        return WeightRecord(
          id: 'm-shelter-$petId',
          petId: petId,
          date: DateTime(now.year, now.month, now.day),
          weight: 38.6,
          recordedHour: 0,
          recordedMinute: 5,
          source: 'shelter',
          createdAt: DateTime(2026),
        );
      }

      setUp(() {
        shelterOn = true;
        birds = ['p1', 'p2'];
      });

      testWidgets('쉼터가 먼저 잰 새를 아직 보지 않았으면 손으로 저장할 때', (tester) async {
        records = [measured('p2')];
        await weighOnSeventhDay(tester);
        expect(find.textContaining('7일째 +1'), findsOneWidget);
        await wait(tester);
        expect(find.text(praise), findsOneWidget);
        await closeSheet(tester);
        await wait(tester);
        expect(find.text(invitation), findsOneWidget);
        await tap(tester, '나중에');

        await tap(tester, 'Bird p2');
        expect(find.textContaining('+1'), findsNothing);
        await wait(tester, 5);
        expect(find.text(praise), findsNothing);
      });

      testWidgets('쉼터가 잰 새를 먼저 봤으면 그때', (tester) async {
        records = [measured('p1')];
        await openOnSeventhDay(tester);
        expect(find.textContaining('7일째 +1'), findsOneWidget);
        await wait(tester);
        expect(find.text(praise), findsOneWidget);
        await closeSheet(tester);

        await tap(tester, 'Bird p2');
        await openSheet(tester);
        await save(tester);
        expect(find.textContaining('+1'), findsNothing);
        await wait(tester, 5);
        expect(find.text(praise), findsNothing);
      });
    });

    for (final byHand in [false, true]) {
      testWidgets(
          '${byHand ? '손으로 저장한' : '쉼터가 잰'} 뒤에 연속 기록을 처음 받으면 받은 뒤에 열린다',
          (tester) async {
        shelterOn = true;
        final answer = streakAnswer = Completer<void>();
        if (byHand) {
          await weighOnSeventhDay(tester);
        } else {
          final now = DateTime.now();
          records = [
            WeightRecord(
              id: 'm-shelter',
              petId: 'p1',
              date: DateTime(now.year, now.month, now.day),
              weight: 38.6,
              source: 'shelter',
              createdAt: DateTime(2026),
            ),
          ];
          await openOnSeventhDay(tester);
        }
        await wait(tester, 3);
        expect(find.text(praise), findsNothing);
        if (byHand) await tap(tester, '나중에');

        answer.complete();
        await tester.pumpAndSettle();
        expect(find.textContaining('7일째 +1'), findsOneWidget);
        await wait(tester);
        expect(find.text(praise), findsOneWidget);
      });
    }

    group('시트가 열리기 전에 앱이 꺼졌으면', () {
      setUp(() {
        final now = DateTime.now();
        records = [
          WeightRecord(
            id: 'm-shelter',
            petId: 'p1',
            date: DateTime(now.year, now.month, now.day),
            weight: 38.6,
            source: 'shelter',
            createdAt: DateTime(2026),
          ),
        ];
      });

      /// 앱이 꺼진다. 휴대폰에 남긴 것만 남는다.
      Future<void> killApp(WidgetTester tester) async {
        expect(find.text(praise), findsNothing);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 5));
      }

      testWidgets('연속 기록을 기다리던 중이어도 다시 켜서 받은 뒤에 한 번 열린다', (tester) async {
        shelterOn = true;
        streakAnswer = Completer<void>();
        await openOnSeventhDay(tester);
        await killApp(tester);

        final answer = streakAnswer = Completer<void>();
        await openOnSeventhDay(tester);
        await wait(tester, 5);
        expect(find.text(praise), findsNothing);
        answer.complete();
        await tester.pumpAndSettle();
        await wait(tester);
        expect(find.text(praise), findsOneWidget);
        await closeSheet(tester);

        await killApp(tester);
        await openOnSeventhDay(tester);
        await wait(tester, 5);
        expect(find.text(praise), findsNothing);
      });

      testWidgets('다시 켠 뒤 기록 탭보다 먼저 연속 기록을 읽었어도 열린다', (tester) async {
        shelterOn = true;
        await openOnSeventhDay(tester);
        await killApp(tester);
        await openOnSeventhDay(tester, const [], true);
        await wait(tester);
        expect(find.text(praise), findsOneWidget);
      });

      testWidgets('쉼터 스위치가 꺼져 있으면 다시 켜도 열리지 않는다', (tester) async {
        records = [];
        await weighOnSeventhDay(tester);
        await killApp(tester);
        await openOnSeventhDay(tester);
        await wait(tester, 5);
        expect(find.textContaining('7일째'), findsOneWidget);
        expect(find.text(praise), findsNothing);
      });
    });

    testWidgets('열지 못해도 기록 알림은 권한다', (tester) async {
      await weighOnSeventhDay(tester, [
        streakViewModelProvider.overrideWith(_BrokenCelebration.new),
      ]);
      await wait(tester);
      expect(find.text(praise), findsNothing);
      await wait(tester);
      expect(find.text(invitation), findsOneWidget);
    });
  });

  testWidgets('없어요라고 적은 뒤에는 그 전의 판정을 보여 주지 않는다', (tester) async {
    records = [record(0, 38.9)];
    notes.days['p1'] = const DayProgress(skipped: {RecordStep.food});
    health.state = HealthState(
      petId: 'p1',
      message: HealthMessage.stable,
      lastWeight: 38.9,
      lastWeightDate: DateTime.now(),
    );
    await open(tester);
    expect(find.textContaining('평소와 비슷해요'), findsOneWidget);
    await tap(tester, '메모 남기기');
    await tap(tester, '없어요');
    await tap(tester, '저장');
    expect(find.textContaining('평소와 비슷해요'), findsNothing);
  });

  /// 탭 셋이 있는 앱을 기록 탭에서 연다.
  Future<(ProviderContainer, GoRouter)> openTabs(
    WidgetTester tester, [
    List<Override> more = const [],
  ]) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final container = ProviderContainer(overrides: [...overrides(), ...more]);
    addTearDown(container.dispose);

    StatefulShellBranch tab(AppTab tab, Widget screen,
            [List<RouteBase> routes = const []]) =>
        StatefulShellBranch(
            routes: [tabRootRoute(tab, screen, routes: routes)]);
    final router = GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: AppTab.records.path,
      routes: [
        StatefulShellRoute(
          builder: (_, _, shell) => AppShell(navigationShell: shell),
          navigatorContainerBuilder: (_, shell, children) =>
              AnimatedBranchContainer(
            currentIndex: shell.currentIndex,
            children: children,
          ),
          branches: [
            tab(AppTab.angbaksa, const SizedBox()),
            tab(AppTab.records, const RecordsHomeScreen(), graphRoutes),
            tab(AppTab.profile, const Text('프로필 첫 화면'), birdRoutes),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      recordTestRouterApp(container: container, routerConfig: router),
    );
    await pumpFrames(tester);
    return (container, router);
  }

  group('주간 요약 알림의 그래프', () {
    testWidgets('알림이 말한 새의 그래프를 펼치고, 다시 눌러도 열린다', (tester) async {
      birds = ['p1', 'p2'];
      records = [record(1, 38.6), record(0, 38.7).copyWith(petId: 'p2')];
      final (container, router) = await openTabs(tester);
      for (var i = 0; i < 2; i++) {
        router.go(AppTab.angbaksa.path);
        await tester.pumpAndSettle();
        router.go(birdGraphPath('p2'));
        await tester.pumpAndSettle();
        expect(container.read(activePetViewModelProvider).value!.id, 'p2');
        expect(find.byType(WeightGraph), findsOneWidget);
        await tester.tap(find.text('기록').first);
        await tester.pumpAndSettle();
        expect(find.byType(WeightGraph), findsNothing);
      }
    });

    testWidgets('로그인한 직후라 새를 아직 읽지 못했으면 읽은 뒤에 펼친다', (tester) async {
      records = [record(0, 38.7).copyWith(petId: 'p2')];
      final list = Completer<List<Pet>>();
      final (container, router) = await openTabs(tester, [
        petListViewModelProvider.overrideWith(() => _SlowPetList(list.future)),
      ]);
      router.go(birdGraphPath('p2'));
      await pumpFrames(tester);
      expect(container.read(recordsRequestProvider), isNull);

      list.complete([testPet('p1'), testPet('p2')]);
      await tester.pumpAndSettle();
      expect(container.read(activePetViewModelProvider).value!.id, 'p2');
      expect(find.byType(WeightGraph), findsOneWidget);
    });

    testWidgets('오늘 체중이 없어도 잠그지 않고, 거기서 재도 접히지 않는다', (tester) async {
      records = [record(1, 38.6)];
      final (container, router) = await openTabs(tester);
      // 지운 새의 알림이면 보고 있는 새의 그래프다.
      router.go(birdGraphPath('gone'));
      await tester.pumpAndSettle();
      expect(container.read(activePetViewModelProvider).value!.id, 'p1');
      expect(find.byType(WeightGraph), findsOneWidget);
      expect(find.text('체중 재기'), findsNothing);

      await tap(tester, '체중 추가');
      await save(tester);
      expect(find.byType(WeightGraph), findsOneWidget);
      // 이제 캘린더도 열렸다.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(WeightGraph), findsNothing);
      expect(find.text('체중 재기'), findsNothing);
    });

    testWidgets('그래프에서 나가면 캘린더는 전처럼 잠겨 있다', (tester) async {
      birds = ['p1', 'p2'];
      records = [record(1, 38.6), record(1, 50).copyWith(petId: 'p2')];
      final (_, router) = await openTabs(tester);

      Future<void> openGraph() async {
        router.go(AppTab.angbaksa.path);
        await tester.pumpAndSettle();
        router.go(birdGraphPath('p1'));
        await tester.pumpAndSettle();
        expect(find.byType(WeightGraph), findsOneWidget);
      }

      void expectLocked() {
        expect(find.byType(WeightGraph), findsNothing);
        expect(find.text('체중 재기'), findsOneWidget);
      }

      await openGraph();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expectLocked();

      await openGraph();
      await tester.tap(find.text('기록').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('캘린더').last);
      await tester.pumpAndSettle();
      expectLocked();

      await openGraph();
      for (final bird in ['Bird p2', 'Bird p1']) {
        await tester.tap(find.text(bird).first);
        await tester.pumpAndSettle();
        expectLocked();
      }
    });
  });

  testWidgets('남은 기록을 이어서 하자고 하면 다음 단계의 시트를 연다', (tester) async {
    records = [record(0, 38.6)];
    final (container, router) = await openTabs(tester);
    router.go(AppTab.angbaksa.path);
    await tester.pumpAndSettle();
    container.read(recordsRequestProvider.notifier).state =
        (petId: 'p1', task: RecordsTask.nextStep, entryPoint: 'angbaksa_card');
    router.go(AppTab.records.path);
    await tester.pumpAndSettle();
    expect(find.text('Bird p1 사료'), findsOneWidget);
    expect(container.read(recordsRequestProvider), isNull);
  });

  group('새 등록을 마친 뒤', () {
    Future<void> openRegistered(WidgetTester tester) async {
      final (_, router) = await openTabs(tester, [
        birdRegistrationViewModelProvider.overrideWith(_RegisteredBird.new),
      ]);
      // 기록 탭을 이미 본 상태에서 프로필 탭의 새 추가로 들어간다.
      router.go('${AppTab.profile.path}/bird/new');
      await tester.pumpAndSettle();
      expect(find.byType(RecordsHomeScreen), findsNothing);
    }

    testWidgets('첫 체중 기록하기는 기록 탭에서 시트를 열고 그 새에 저장한다', (tester) async {
      await openRegistered(tester);
      await tester.tap(find.text('첫 체중 기록하기'));
      await tester.pumpAndSettle();
      expect(find.text('Bird p1 체중'), findsOneWidget);
      expect(find.text('첫 기록이에요'), findsOneWidget);

      final saved = await save(tester);
      expect((saved.petId, saved.weight), ('p1', 50.0));
      expect(findHealthText('첫 기록이에요 · 오늘 50.0g'), findsOneWidget);
      // 한 번만 열린다.
      expect(find.text('첫 기록이에요'), findsNothing);
    });

    testWidgets('나중에를 고르면 기록 탭만 열린다', (tester) async {
      await openRegistered(tester);
      await tester.tap(find.text('나중에'));
      await tester.pumpAndSettle();
      expect(find.text('아직 체중 기록이 없어요'), findsOneWidget);
      expect(find.text('첫 기록이에요'), findsNothing);
      verifyNever(() => repo.saveRecord(any()));

      // 등록을 마친 화면이 프로필 탭에 남지 않는다.
      await tester.tap(find.text('프로필'));
      await tester.pumpAndSettle();
      expect(find.text('프로필 첫 화면'), findsOneWidget);
      expect(find.text('첫 체중 기록하기'), findsNothing);
    });
  });
}
