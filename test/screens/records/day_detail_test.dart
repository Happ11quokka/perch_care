// 날짜 상세에서 기록을 더하고 고치고 지우는 흐름 (R1 빈 날 → R2 → S1p, S4).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/body_shape.dart';
import 'package:perch_care/src/models/daily_record.dart';
import 'package:perch_care/src/models/day_progress.dart';
import 'package:perch_care/src/models/day_record.dart';
import 'package:perch_care/src/models/health_check_record.dart';
import 'package:perch_care/src/models/health_state.dart';
import 'package:perch_care/src/models/meal.dart';
import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/models/registered_food.dart';
import 'package:perch_care/src/models/streak.dart';
import 'package:perch_care/src/models/weight_record.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/calendar_repository.dart';
import 'package:perch_care/src/repositories/daily_record_repository.dart';
import 'package:perch_care/src/repositories/health_check_repository.dart';
import 'package:perch_care/src/repositories/health_state_repository.dart';
import 'package:perch_care/src/repositories/meal_repository.dart';
import 'package:perch_care/src/repositories/registered_food_repository.dart';
import 'package:perch_care/src/repositories/streak_repository.dart';
import 'package:perch_care/src/repositories/weight_repository.dart';
import 'package:perch_care/src/router/app_shell.dart';
import 'package:perch_care/src/router/app_tab.dart';
import 'package:perch_care/src/router/route_helpers.dart';
import 'package:perch_care/src/router/routes/chat_routes.dart';
import 'package:perch_care/src/screens/records/day_detail.dart';
import 'package:perch_care/src/screens/records/month_calendar.dart';
import 'package:perch_care/src/screens/records/records_home_screen.dart';
import 'package:perch_care/src/view_models/pet/active_pet_view_model.dart';
import 'package:perch_care/src/view_models/pet/pet_list_view_model.dart';
import 'package:perch_care/src/widgets/record_chart.dart';

import '../support/record_screen_harness.dart';
import '../../support/server_photos.dart';

/// 기기에만 저장하는 기록 전부. 저장소마다 이 하나를 읽고 고친다.
class _Store {
  List<String> birds = ['p1'];
  List<WeightRecord> weights = [];
  List<Meal> meals = [];
  final notes = <DateTime, DailyRecord>{};
  List<HealthCheckRecord> photos = [];
  bool online = true;
  HealthState? health;
  int healthFetches = 0;
  final forgotten = <(DateTime, bool)>[];
  int _ids = 0;
  String nextId() => 'new-${_ids++}';
}

class _Weights extends Fake implements WeightRepository {
  _Weights(this.store);
  final _Store store;

  @override
  Future<List<WeightRecord>> fetchLocal({required String petId}) async =>
      [...store.weights.where((r) => r.petId == petId)];
  @override
  Future<List<WeightRecord>> fetchAll({required String petId}) async =>
      [...store.weights];

  @override
  Future<WeightRecord> saveRecord(WeightRecord record) async {
    final saved = record.copyWith(
      id: store.nextId(),
      date: DateUtils.dateOnly(record.date),
      createdAt: DateTime.now(),
    );
    store.weights = [...store.weights, saved];
    return saved;
  }

  @override
  Future<WeightRecord> editRecord(
    WeightRecord record, {
    required double weight,
    required ({int hour, int minute})? time,
  }) async {
    final edited =
        record.edited(weight: weight, time: time, at: DateTime.now());
    store.weights = [
      for (final r in store.weights) r.id == record.id ? edited : r,
    ];
    return edited;
  }

  @override
  Future<void> deleteRecord(WeightRecord record) async => store.weights = [
        ...store.weights.where((r) => r.id != record.id),
      ];
}

class _Meals extends Fake implements MealRepository {
  _Meals(this.store);
  final _Store store;

  @override
  Future<List<Meal>> fetchLocal({required String petId}) async =>
      [...store.meals];
  @override
  Future<List<Meal>> fetchRecent({required String petId}) async =>
      [...store.meals];

  @override
  Future<Meal> save(Meal meal) async {
    final saved = meal.saved(id: store.nextId(), at: DateTime.now());
    store.meals = [...store.meals, saved];
    return saved;
  }

  @override
  Future<Meal> edit(
    Meal meal, {
    required String? foodId,
    required String foodName,
    required double grams,
  }) async {
    final edited = meal.edited(
      foodId: foodId,
      foodName: foodName,
      grams: grams,
      at: DateTime.now(),
    );
    store.meals = [for (final m in store.meals) m.id == meal.id ? edited : m];
    return edited;
  }

  @override
  Future<void> delete(Meal meal) async =>
      store.meals = [...store.meals.where((m) => m.id != meal.id)];
}

class _Notes extends Fake implements DailyRecordRepository {
  _Notes(this.store);
  final _Store store;

  @override
  Future<DayProgress> fetchLocal(String petId, DateTime day) async =>
      DayProgress(note: store.notes[day]);
  @override
  Future<DailyRecord?> getByDate(String petId, DateTime date) async =>
      store.notes[date];

  @override
  Future<void> saveNote(DailyNote note) async => store.notes[note.date] =
      DailyRecord.adding(note, to: store.notes[note.date]);
}

class _Calendar extends Fake implements CalendarRepository {
  _Calendar(this.store);
  final _Store store;

  @override
  Map<DateTime, DayRecord>? cachedMonth({
    required String petId,
    required DateTime month,
  }) =>
      null;

  @override
  Future<Map<DateTime, DayRecord>> fetchMonth({
    required String petId,
    required DateTime month,
  }) async {
    if (!store.online) throw Exception('offline');
    return {
      for (final day in {
        ...store.meals.map((m) => m.date),
        ...store.notes.keys,
      })
        if (DateUtils.isSameMonth(day, month))
          day: ?DayRecord.from(
            MealHistory(store.meals).on(day),
            store.notes[day],
          ),
    };
  }

  @override
  Future<Map<DateTime, double?>> fetchFoodTotals({
    required String petId,
  }) async =>
      store.online
          ? MealHistory(store.meals).eatenByDay
          : throw Exception('offline');
}

class _Health extends Fake implements HealthStateRepository {
  @override
  Future<AlertLimits?> alertLimits(String petId) async => null;

  _Health(this.store);
  final _Store store;

  @override
  final ValueNotifier<int> recordsArrived = ValueNotifier(0);
  @override
  Future<HealthState?> fetch(String petId) async {
    store.healthFetches++;
    return store.health;
  }
}

class _Streaks extends Fake implements StreakRepository {
  _Streaks(this.store);
  final _Store store;

  @override
  final Listenable changes = ChangeNotifier();
  @override
  Future<Streak?> local() async => null;
  @override
  Future<Streak?> fetch() async => null;
  @override
  Future<void> forgetDay(
    String petId,
    DateTime day, {
    required bool someoneWeighed,
  }) async =>
      store.forgotten.add((day, someoneWeighed));
}

class _Foods extends Fake implements RegisteredFoodRepository {
  @override
  Future<List<RegisteredFood>> fetchLocal() => fetchAll();
  @override
  Future<List<RegisteredFood>> fetchAll() async => const [
        RegisteredFood(id: 'pellet', name: '펠릿', kind: FoodKind.pellet),
      ];
}

class _Photos extends Mock implements HealthCheckRepository {}

class _PetList extends PetListViewModel {
  _PetList(this.store);
  final _Store store;

  @override
  Future<List<Pet>> build() async => store.birds.map(testPet).toList();
}

void main() {
  late _Store store;
  final now = DateTime.now();
  final today = DateUtils.dateOnly(now);
  DateTime past(int day) => DateTime(now.year, now.month - 1, day);

  WeightRecord weight(
    String id,
    DateTime day,
    double grams, {
    int? hour,
    String source = 'manual',
  }) =>
      WeightRecord(
        id: id,
        petId: 'p1',
        date: day,
        weight: grams,
        recordedHour: hour,
        recordedMinute: hour == null ? null : 0,
        source: source,
        createdAt: DateTime(2026),
      );

  Meal meal(String id, DateTime day, double grams) => Meal(
        id: id,
        petId: 'p1',
        date: day,
        hour: 9,
        minute: 0,
        foodId: 'pellet',
        foodName: '펠릿',
        grams: grams,
      );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    store = _Store()
      ..weights = [weight('t1', today, 38.9, hour: 0)]
      ..meals = [meal('tm', today, 6)];
  });

  Future<void> open(
    WidgetTester tester, {
    double textScale = 1,
    double width = 390,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, 844);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.view.reset);
    final photos = _Photos();
    when(() => photos.loadHistory(any())).thenAnswer((_) async => store.photos);
    final container = ProviderContainer(overrides: [
      weightRepositoryProvider.overrideWithValue(_Weights(store)),
      mealRepositoryProvider.overrideWithValue(_Meals(store)),
      dailyRecordRepositoryProvider.overrideWithValue(_Notes(store)),
      calendarRepositoryProvider.overrideWithValue(_Calendar(store)),
      healthStateRepositoryProvider.overrideWithValue(_Health(store)),
      streakRepositoryProvider.overrideWithValue(_Streaks(store)),
      registeredFoodRepositoryProvider.overrideWithValue(_Foods()),
      healthCheckRepositoryProvider.overrideWithValue(photos),
      activePetViewModelProvider
          .overrideWith(() => ControllableActivePet(initial: testPet('p1'))),
      petListViewModelProvider.overrideWith(() => _PetList(store)),
    ]);
    addTearDown(container.dispose);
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
            for (final tab in AppTab.values)
              StatefulShellBranch(routes: [
                tabRootRoute(
                  tab,
                  tab == AppTab.records
                      ? const RecordsHomeScreen()
                      : Text('${tab.name} 화면'),
                  routes: const [],
                ),
              ]),
          ],
        ),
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

  final detailScroll = find
      .descendant(
        of: find.byType(DayDetailView),
        matching: find.byType(Scrollable),
      )
      .first;

  Future<void> tap(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(finder, 100, scrollable: detailScroll);
    }
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) =>
      tap(tester, find.text(text));

  /// [record]로 시작하는 기록의 더 보기.
  Future<void> more(WidgetTester tester, String record) =>
      tap(tester, find.bySemanticsLabel(RegExp('^$record.*더 보기\$')));

  Future<void> openToday(WidgetTester tester) async {
    await open(tester);
    await tapText(tester, '오늘 기록 보기·추가');
    expect(find.byType(DayDetailView), findsOneWidget);
  }

  /// 지난달 [day]일을 고른다. 펼치지는 않는다.
  Future<void> pickPast(WidgetTester tester, int day) async {
    await tester.tap(find.text('캘린더').last);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('이전 달'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
      of: find.byType(CalendarDay),
      matching: find.text('$day'),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> pickPastOpen(WidgetTester tester, int day) async {
    await pickPast(tester, day);
    await tester.tap(find.bySemanticsLabel(RegExp('${past(day).month}월')).last);
    await tester.pumpAndSettle();
    expect(find.byType(DayDetailView), findsOneWidget);
  }

  testWidgets('오늘 단계를 마친 뒤에도 두 번째 체중과 끼니를 더한다', (tester) async {
    await openToday(tester);
    await tapText(tester, '체중 추가');
    await tester.tap(find.text('−0.1'));
    await tapText(tester, '저장');
    expect([for (final r in store.weights) r.weight], [38.9, 38.8]);
    expect(find.byType(DayDetailView), findsOneWidget);
    // 두 측정이 모두 보이고 늦게 잰 것이 대표가 된다.
    expect(find.text('38.9g'), findsOneWidget);
    expect(find.text('38.8g'), findsNWidgets(2));
    expect(find.textContaining('이날의 대표 체중'), findsOneWidget);

    await tapText(tester, '사료 추가');
    await tapText(tester, '저장');
    expect([for (final m in store.meals) m.grams], [6, 6]);
    expect(store.meals.last.hour, isNotNull);
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.text('모두 12g'), findsOneWidget);
  });

  testWidgets('오늘 메모를 다시 열어 기운만 비우고, 모두 지운다', (tester) async {
    store.notes[today] = DailyRecord(
      petId: 'p1',
      recordedDate: today,
      mood: 'bad',
      notes: '덜 먹었어요',
    );
    await openToday(tester);
    await more(tester, '기운과 메모');
    await tapText(tester, '수정');
    await tapText(tester, '처져요');
    await tapText(tester, '저장');
    expect(
      (store.notes[today]!.mood, store.notes[today]!.notes),
      (null, '덜 먹었어요'),
    );
    expect(find.text('덜 먹었어요'), findsOneWidget);

    await more(tester, '기운과 메모');
    await tapText(tester, '삭제');
    expect(find.text('지운 기록은 되돌릴 수 없어요.'), findsOneWidget);
    await tapText(tester, '지우기');
    expect(store.notes[today]!.notes, isNull);
    expect(find.text('남긴 메모가 없어요'), findsOneWidget);
    expect(find.text('메모 남기기'), findsOneWidget);
  });

  testWidgets('빈 날은 연속 기록에 들어가지 않는다고 알리고 기록을 더한다', (tester) async {
    await open(tester);
    await pickPast(tester, 12);
    expect(find.text('지난 날 기록은 연속 기록에 들어가지 않아요'), findsOneWidget);
    await tapText(tester, '이 날 기록 추가');
    // 앞선 기록이 없으면 그 뒤의 기록에서 시작한다.
    expect(find.text('가운데 = 이후 기록 38.9g'), findsOneWidget);
    await tapText(tester, '저장');
    final saved = store.weights.last;
    expect((saved.date, saved.weight), (past(12), 38.9));
    expect(find.text('체중 기록이 없어요'), findsNothing);

    await tapText(tester, '사료 추가');
    await tapText(tester, '저장');
    expect((store.meals.last.date, store.meals.last.hour), (past(12), null));

    await tapText(tester, '메모 남기기');
    await tapText(tester, '좋아요');
    await tapText(tester, '저장');
    expect(store.notes[past(12)]!.mood, 'good');
  });

  testWidgets('대표 측정을 고치고 지우면 남은 것이 대표가 된다', (tester) async {
    store.weights = [
      ...store.weights,
      weight('a', past(10), 40, hour: 8),
      weight('b', past(10), 41, hour: 20),
      // 시각을 모르고 먼저 저장한 것이라 대표가 아니다.
      weight('c', past(10), 42).copyWith(createdAt: DateTime(2025)),
    ];
    await open(tester);
    await pickPastOpen(tester, 10);
    expect(find.text('41.0g'), findsNWidgets(2));
    expect(find.text('시각 모름'), findsOneWidget);

    await more(tester, '41.0g');
    await tapText(tester, '수정');
    expect(find.text('가운데 = 원래 41.0g'), findsOneWidget);
    await tester.tap(find.text('+0.1'));
    await tapText(tester, '저장');
    expect(find.text('41.1g'), findsNWidgets(2));
    expect(store.healthFetches, greaterThan(1));

    // 삭제는 확인한 뒤에만 한다.
    await more(tester, '41.1g');
    await tapText(tester, '삭제');
    await tapText(tester, '취소');
    expect(store.weights, hasLength(4));
    await more(tester, '41.1g');
    await tapText(tester, '삭제');
    await tapText(tester, '지우기');
    expect(find.text('40.0g'), findsNWidgets(2));
    expect(store.forgotten, isEmpty);
  });

  testWidgets('쉼터 측정은 고칠 수 없고 뺄 수 있다', (tester) async {
    store.weights = [
      ...store.weights,
      weight('s', past(10), 40, hour: 8, source: 'shelter'),
    ];
    await open(tester);
    await pickPastOpen(tester, 10);
    expect(find.textContaining('Lopi 쉼터 기록'), findsOneWidget);
    await more(tester, '40.0g');
    expect(find.text('수정'), findsNothing);
    await tapText(tester, '이 측정 빼기');
    await tapText(tester, '빼기');
    expect(find.text('체중 기록이 없어요'), findsOneWidget);
    expect(store.forgotten, [(past(10), false)]);
  });

  testWidgets('오늘의 하나뿐인 체중을 지우면 캘린더가 잠긴다', (tester) async {
    await openToday(tester);
    await more(tester, '38.9g');
    await tapText(tester, '삭제');
    await tapText(tester, '지우기');
    expect(find.byType(DayDetailView), findsNothing);
    expect(find.text('Bird p1 오늘 체중을 재면\n지난 기록이 열려요'), findsOneWidget);
    expect(store.forgotten, [(today, false)]);

    // 다시 열었을 때 뒤로 가기가 남아 있지 않아야 한다.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('${AppTab.start.name} 화면').hitTestable(),
        AppTab.start == AppTab.records ? findsNothing : findsOneWidget);
  });

  testWidgets('다른 새의 체중을 이 휴대폰에서 모르면 그날을 연속 기록에서 빼지 않는다', (tester) async {
    store.birds = ['p1', 'p2'];
    await openToday(tester);
    await more(tester, '38.9g');
    await tapText(tester, '삭제');
    await tapText(tester, '지우기');
    expect(store.forgotten, [(today, true)]);
  });

  testWidgets('다른 새의 체중을 알고 그날 재지 않았으면 뺀다', (tester) async {
    store
      ..birds = ['p1', 'p2']
      ..weights.add(weight('o', past(10), 90).copyWith(petId: 'p2'));
    await openToday(tester);
    await more(tester, '38.9g');
    await tapText(tester, '삭제');
    await tapText(tester, '지우기');
    expect(store.forgotten, [(today, false)]);
  });

  testWidgets('끼니를 고치고 지운다', (tester) async {
    store.meals = [...store.meals, meal('m', past(10), 6)];
    await open(tester);
    await pickPastOpen(tester, 10);
    await more(tester, '펠릿');
    await tapText(tester, '수정');
    expect(find.text('원래 6g · 펠릿'), findsOneWidget);
    // 가운데 아래 숫자를 누르면 1g 늘어난다.
    await tester.tapAt(
      tester.getCenter(find.bySemanticsLabel('사료 양')) + const Offset(0, 40),
    );
    await tester.pumpAndSettle();
    await tapText(tester, '저장');
    expect((store.meals.last.id, store.meals.last.grams), ('m', 7));
    expect(find.text('7g'), findsOneWidget);
    await more(tester, '펠릿');
    await tapText(tester, '삭제');
    await tapText(tester, '지우기');
    expect(find.text('사료 기록이 없어요'), findsOneWidget);
  });

  testWidgets('뒤로 가기는 상세부터 접는다', (tester) async {
    await openToday(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(DayDetailView), findsNothing);
    expect(find.byType(MonthCalendar), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    if (AppTab.start != AppTab.records) {
      expect(find.text('${AppTab.start.name} 화면').hitTestable(),
          findsOneWidget);
    }
  });

  testWidgets('받지 못한 날은 비었다고 하지 않고, 그날의 사진 확인을 보여 준다', (tester) async {
    HealthCheckRecord photo(String id, DateTime at) => HealthCheckRecord(
          id: id,
          mode: 'droppings',
          result: const {'target': 'droppings'},
          status: 'normal',
          checkedAt: at,
          imageUrl: '/uploads/u/$id.jpg',
        );
    store
      ..online = false
      ..photos = [
        photo('1', past(10).add(const Duration(hours: 9)).toUtc()),
        photo('2', past(11).add(const Duration(hours: 9)).toUtc()),
      ];
    await open(tester);
    await pickPastOpen(tester, 10);
    expect(find.text('사료 기록이 없어요'), findsNothing);
    expect(find.text('남긴 메모가 없어요'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('배설물 사진 확인'),
      200,
      scrollable: detailScroll,
    );
    expect(find.text('사진 추가'), findsNothing);
    expect(shownServerPhotos(tester), ['/uploads/u/1.jpg']);
    store.online = true;
    await tapText(tester, '다시 시도');
    expect(find.text('남긴 메모가 없어요'), findsOneWidget);

    // 지난 날에 대해 묻는 대화를 연다. 질문은 보내지 않는다.
    await tester.scrollUntilVisible(
      find.text('앵박사에게 이날 물어보기'),
      200,
      scrollable: detailScroll,
    );
    await tapText(tester, '앵박사에게 이날 물어보기');
    final day = past(10).toIso8601String().split('T').first;
    expect(find.text('대화 [p1] $day null'), findsOneWidget);
  });

  group('그래프', () {
    DateTime ago(int days) =>
        DateTime(today.year, today.month, today.day - days);

    HealthState stable({
      double? accuracy = 0.93,
      BodyShape shape = const BodyShape(
        step: BodyStep.justRight,
        reference: (min: 30, idealMin: 35, idealMax: 42.5, max: 48),
      ),
      double last = 38.9,
    }) =>
        HealthState(
          petId: 'p1',
          message: HealthMessage.stable,
          accuracy: accuracy,
          lastWeight: last,
          lastWeightDate: today,
          bodyShape: shape,
        );

    void weigh(int days) => store.weights = [
          for (var i = 0; i < days; i++) weight('w$i', ago(i), 38.9 + i),
        ];

    /// 낭독기가 읽는 [name] 그래프의 요약.
    String spoken(WidgetTester tester, String name) => tester
        .widget<Semantics>(find.byWidgetPredicate(
          (w) => w is Semantics && (w.properties.label ?? '').startsWith(name),
        ))
        .properties
        .label!;

    testWidgets('기간을 바꾸면 체중과 사료가 함께 바뀌고 요약해 읽는다', (tester) async {
      store
        ..weights = [
          weight('a', today, 38.9),
          weight('b', ago(2), 40.1),
          weight('c', ago(20), 41),
          weight('d', ago(300), 44),
        ]
        ..meals = [
          meal('a', today, 6),
          meal('b', ago(2), 4),
          meal('c', ago(300), 2),
        ];
      await openToday(tester);
      expect(spoken(tester, '체중 그래프'), contains('7일 중 2일 기록'));
      expect(
        spoken(tester, '체중 그래프'),
        contains('처음 40.1g, 마지막 38.9g, 가장 낮은 체중 38.9g, 가장 높은 체중 40.1g'),
      );

      await tap(tester, find.text('월').last);
      expect(spoken(tester, '체중 그래프'), contains('30일 중 3일 기록'));
      await tap(tester, find.text('전체').first);
      expect(spoken(tester, '체중 그래프'), contains('301일 중 4일 기록'));
      expect(find.textContaining('선은 주 평균'), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('사료 추가'),
        100,
        scrollable: detailScroll,
      );
      expect(spoken(tester, '사료 그래프'), contains('3일 기록 · 평균 4g'));
      expect(find.text('사료 기록을 다 불러오지 못했어요'), findsNothing);
    });

    /// 체중 그래프의 실선 묶음 수와 점선의 토막 수. 알약 안에 한 번 더 그린 것도 센다.
    ({int solid, int dashes}) lines(WidgetTester tester) {
      final chart = find.descendant(
        of: find.byType(RecordChart),
        matching: find.byType(CustomPaint),
      );
      final canvas = TestRecordingCanvas();
      tester
          .widget<CustomPaint>(chart)
          .painter!
          .paint(canvas, tester.getSize(chart));
      Iterable<Invocation> drawn(Symbol method) => canvas.invocations
          .map((i) => i.invocation)
          .where((i) => i.memberName == method);
      return (
        solid: drawn(#drawPath).length,
        dashes: drawn(#drawLine)
            .where((i) => (i.positionalArguments[2] as Paint).strokeWidth == 2)
            .length,
      );
    }

    testWidgets('이웃한 날은 실선, 사이가 7일 이하면 점선으로 잇는다', (tester) async {
      // 이웃한 두 날, 사흘, 이레, 여드레 사이.
      store.weights = [
        for (final (i, days) in [0, 1, 4, 11, 19].indexed)
          weight('w$i', ago(days), 40),
      ];
      await openToday(tester);
      await tap(tester, find.text('월').last);
      final joined = lines(tester);
      expect(joined.solid, 2);
      expect(joined.dashes, greaterThan(0));
      // 없는 날을 값으로 세거나 읽지 않는다.
      expect(spoken(tester, '체중 그래프'), contains('30일 중 5일 기록'));
    });

    testWidgets('사이가 7일보다 길면 잇지 않는다', (tester) async {
      store.weights = [
        for (final (i, days) in [0, 8, 16, 24].indexed)
          weight('w$i', ago(days), 40),
      ];
      await openToday(tester);
      await tap(tester, find.text('월').last);
      expect(lines(tester), (solid: 0, dashes: 0));
    });

    testWidgets('점선이 지나는 날을 골라도 값이 없다', (tester) async {
      store.weights = [
        for (final (i, days) in [0, 2, 4, 6].indexed)
          weight('w$i', ago(days), 40.0 + i),
      ];
      await openToday(tester);
      expect(lines(tester).dashes, greaterThan(0));
      final chart = find.byType(RecordChart);
      await tester.ensureVisible(chart);
      await tester.pumpAndSettle();
      await tester.tapAt(tester.getRect(chart).center);
      await tester.pumpAndSettle();
      final selected = tester.widget<RecordChart>(chart);
      expect(selected.selected, ago(3));
      expect(selected.days[ago(3)], isNull);
      expect(spoken(tester, '체중 그래프'), contains('7일 중 4일 기록'));
    });

    testWidgets('그래프에서 고른 날로 옮겨도 보던 자리에 있다', (tester) async {
      weigh(5);
      await openToday(tester);
      final chart = find.byType(RecordChart);
      await tester.ensureVisible(chart);
      await tester.pumpAndSettle();
      final top = tester.getTopLeft(chart).dy;
      final box = tester.getRect(chart);
      // 한 주의 넷째 날은 사흘 전이다.
      await tester.tapAt(box.center);
      await tester.pumpAndSettle();
      expect(tester.widget<RecordChart>(chart).selected, ago(3));
      expect(tester.getTopLeft(chart).dy, closeTo(top, 40));
      expect(find.text('분석 정확도'), findsNothing);
    });

    testWidgets('정확도는 건강 상태의 값이고, 화면의 기록과 다르면 보여 주지 않는다', (tester) async {
      weigh(7);
      store.health = stable();
      await openToday(tester);
      await tester.scrollUntilVisible(
        find.text('분석 정확도'),
        100,
        scrollable: detailScroll,
      );
      expect(find.text('높음'), findsOneWidget);
      expect(find.textContaining('건강한 정도가 아니에요'), findsOneWidget);
      expect(find.textContaining('번 더 재면'), findsNothing);
    });

    testWidgets('못 보낸 기록이 있으면 정확도를 기다린다', (tester) async {
      weigh(7);
      store.health = stable(last: 50);
      await openToday(tester);
      await tester.scrollUntilVisible(
        find.text('분석 정확도'),
        100,
        scrollable: detailScroll,
      );
      expect(find.text('높음'), findsNothing);
      expect(find.textContaining('서버에 전해지면'), findsOneWidget);
    });

    testWidgets('기록이 모자라면 그래프 바로 아래에서 한 번만 몇 번 더 하면 되는지 알린다', (tester) async {
      weigh(2);
      store.health = const HealthState(
        petId: 'p1',
        message: HealthMessage.needRecords,
        recordsNeeded: 2,
      );
      await openToday(tester);
      final needed = find.text('2번 더 기록하면 체중 흐름을 볼 수 있어요');
      final chart = find.byType(RecordChart);
      await tester.ensureVisible(chart);
      await tester.pumpAndSettle();
      expect(tester.widget<RecordChart>(chart).drawLine, isFalse);
      expect(
        tester.getTopLeft(needed).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(chart).dy),
      );
      expect(
        tester.getBottomLeft(needed).dy,
        lessThan(tester.getTopLeft(find.text('체중 추가')).dy),
      );
      expect(find.textContaining('일 기록 중'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('사료 추가'),
        100,
        scrollable: detailScroll,
      );
      expect(find.textContaining('번 더 재면'), findsNothing);
      expect(find.textContaining('번 남음'), findsNothing);
    });

    testWidgets('흐름을 볼 만큼 쟀어도 비교할 기록이 모자라면 카드로 알린다', (tester) async {
      weigh(5);
      store.health = HealthState(
        petId: 'p1',
        message: HealthMessage.needRecords,
        recordsNeeded: 1,
        lastWeight: 38.9,
        lastWeightDate: today,
      );
      await openToday(tester);
      expect(find.text('Bird p1의 체중 총 5일 기록 중'), findsOneWidget);
      expect(find.textContaining('체중 흐름을 볼 수'), findsNothing);
      await tester.scrollUntilVisible(
        find.textContaining('1번 더 재면'),
        100,
        scrollable: detailScroll,
      );
    });

    testWidgets('사료는 이름, 양, 기간과 평균 한 줄의 순서로 보인다', (tester) async {
      store.meals = [meal('a', today, 6), meal('b', ago(2), 4)];
      // 테스트 글꼴은 실제보다 훨씬 넓다.
      await open(tester, width: 700);
      await tapText(tester, '오늘 기록 보기·추가');
      final average = find.text('2일 기록 · 평균 5g');
      await tester.scrollUntilVisible(average, 100, scrollable: detailScroll);
      await tester.ensureVisible(average);
      await tester.pumpAndSettle();
      final name = tester.getRect(find.textContaining('펠릿'));
      final grams = tester.getRect(find.text('6g'));
      final period = tester.getRect(
        find.textContaining(RegExp(r'^\d+월 \d+일~\d+월 \d+일$')).last,
      );
      expect(name.bottom, lessThanOrEqualTo(grams.top));
      expect(grams.bottom, lessThan(period.top));
      expect(period.center.dy, tester.getRect(average).center.dy);
      expect(period.right, lessThan(tester.getRect(average).left));
    });

    testWidgets('품종 참고 범위를 누르면 설명을 연다', (tester) async {
      store.health = stable();
      await openToday(tester);
      await tapText(tester, '성체 참고 체중 35~42.5g');
      expect(find.textContaining('참고 체중이란?'), findsOneWidget);
      expect(find.textContaining('참고용 값'), findsOneWidget);
      await tapText(tester, '확인');
      expect(find.textContaining('참고 체중이란?'), findsNothing);
    });

    for (final (reason, text) in [
      (BodyShapeUnavailable.noReference, '품종을 모르거나'),
      (BodyShapeUnavailable.referenceUnderReview, '제공하지 않아요'),
      (BodyShapeUnavailable.growing, '자라는 새'),
      (BodyShapeUnavailable.ageUnknown, '생일이나 대략 나이'),
    ]) {
      testWidgets('참고 범위가 없으면 까닭을 알린다: ${reason.key}', (tester) async {
        store.health = stable(shape: BodyShape(unavailable: reason));
        await openToday(tester);
        expect(find.textContaining(text), findsOneWidget);
        expect(find.textContaining('성체 참고 체중 '), findsNothing);
      });
    }

    for (final period in ['주', '월', '전체']) {
      testWidgets('320 너비에 글자가 두 배여도 $period 그래프가 넘치지 않는다', (tester) async {
        weigh(900);
        store
          ..meals = [for (var i = 0; i < 900; i += 2) meal('$i', ago(i), 6)]
          ..health = stable();
        await open(tester, textScale: 2, width: 320);
        await tapText(tester, '오늘 기록 보기·추가');
        await tap(tester, find.text(period).last);
        await tester.scrollUntilVisible(
          find.text('앵박사에게 이날 물어보기'),
          200,
          scrollable: detailScroll,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('글자를 크게 해도 넘치지 않는다', (tester) async {
    store
      ..weights = [...store.weights, weight('s', today, 40, source: 'shelter')]
      ..notes[today] = DailyRecord(
        petId: 'p1',
        recordedDate: today,
        mood: 'bad',
        notes: '덜 먹었어요',
      );
    await open(tester, textScale: 2);
    await tapText(tester, '오늘 기록 보기·추가');
    await tester.scrollUntilVisible(
      find.text('앵박사에게 이날 물어보기'),
      200,
      scrollable: detailScroll,
    );
    expect(tester.takeException(), isNull);
  });
}
