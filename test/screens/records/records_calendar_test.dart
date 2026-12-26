// 스펙의 "캘린더 잠금 → 오늘 체중 기록 → 열림" 흐름 (R0 → S1 → R1).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/daily_record.dart';
import 'package:perch_care/src/models/day_progress.dart';
import 'package:perch_care/src/models/day_record.dart';
import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/models/weight_record.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/providers/today_provider.dart';
import 'package:perch_care/src/repositories/calendar_repository.dart';
import 'package:perch_care/src/repositories/daily_record_repository.dart';
import 'package:perch_care/src/repositories/meal_repository.dart';
import 'package:perch_care/src/repositories/registered_food_repository.dart';
import 'package:perch_care/src/repositories/weight_repository.dart';
import 'package:perch_care/src/router/route_names.dart';
import 'package:perch_care/src/screens/notification/notification_bell.dart';
import 'package:perch_care/src/screens/records/day_detail.dart';
import 'package:perch_care/src/screens/records/month_calendar.dart';
import 'package:perch_care/src/screens/records/records_home_screen.dart';
import 'package:perch_care/src/view_models/pet/active_pet_view_model.dart';
import 'package:perch_care/src/view_models/pet/pet_list_view_model.dart';
import 'package:perch_care/src/widgets/perch/perch.dart';
import 'package:perch_care/src/widgets/today_watcher.dart';

import '../../support/analytics_events.dart';
import '../support/record_screen_harness.dart';

class _MockWeightRepository extends Mock implements WeightRepository {}

class _MockCalendarRepository extends Mock implements CalendarRepository {}

class _MockMealRepository extends Mock implements MealRepository {}

class _MockFoodRepository extends Mock implements RegisteredFoodRepository {}

class _NoNotes extends Fake implements DailyRecordRepository {
  @override
  Future<DayProgress> fetchLocal(String petId, DateTime day) async =>
      const DayProgress();

  @override
  Future<DailyRecord?> getByDate(String petId, DateTime date) async => null;
}

class _PetList extends PetListViewModel {
  @override
  Future<List<Pet>> build() async => [testPet('p1')];
}

void main() {
  late _MockWeightRepository weightRepo;
  late _MockCalendarRepository calendarRepo;
  late _MockMealRepository mealRepo;
  late _MockFoodRepository foodRepo;
  late List<WeightRecord> records;
  late DateTime Function() clock;

  final now = DateTime.now();
  final lastMonth = DateTime(now.year, now.month - 1);
  DateTime past(int day) => DateTime(lastMonth.year, lastMonth.month, day);

  WeightRecord record(DateTime date, double weight) => WeightRecord(
        id: '$date',
        petId: 'p1',
        date: date,
        weight: weight,
        createdAt: DateTime(2026),
      );

  setUpAll(() {
    registerFallbackValue(record(DateTime(2026), 1));
    registerFallbackValue(DateTime(2026));
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    clock = DateTime.now;
    records = [record(past(9), 38.9), record(past(10), 38.6)];
    weightRepo = _MockWeightRepository();
    when(() => weightRepo.fetchLocal(petId: 'p1'))
        .thenAnswer((_) async => records);
    when(() => weightRepo.fetchAll(petId: 'p1'))
        .thenAnswer((_) async => records);
    when(() => weightRepo.saveRecord(any())).thenAnswer((i) async {
      final saved = (i.positionalArguments.single as WeightRecord).copyWith(
        id: 'new',
        createdAt: DateTime.now(),
      );
      records = [
        ...records,
        saved.copyWith(date: DateUtils.dateOnly(saved.date)),
      ];
      return saved;
    });
    mealRepo = _MockMealRepository();
    when(() => mealRepo.fetchLocal(petId: 'p1')).thenAnswer((_) async => []);
    when(() => mealRepo.fetchRecent(petId: 'p1')).thenAnswer((_) async => []);
    foodRepo = _MockFoodRepository();
    when(() => foodRepo.fetchLocal()).thenAnswer((_) async => []);
    when(() => foodRepo.fetchAll()).thenAnswer((_) async => []);
    calendarRepo = _MockCalendarRepository();
    when(() => calendarRepo.fetchMonth(
          petId: any(named: 'petId'),
          month: any(named: 'month'),
        )).thenAnswer((_) async => {
          past(11): const DayRecord(
            foodGrams: 6,
            mood: Mood.good,
            memo: '잘 놀았어요',
          ),
        });
  });

  Future<void> openCalendar(
    WidgetTester tester, {
    Size size = const Size(390, 760),
    double textScale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.view.reset);
    final container = ProviderContainer(overrides: [
      weightRepositoryProvider.overrideWithValue(weightRepo),
      calendarRepositoryProvider.overrideWithValue(calendarRepo),
      mealRepositoryProvider.overrideWithValue(mealRepo),
      dailyRecordRepositoryProvider.overrideWithValue(_NoNotes()),
      registeredFoodRepositoryProvider.overrideWithValue(foodRepo),
      activePetViewModelProvider
          .overrideWith(() => ControllableActivePet(initial: testPet('p1'))),
      petListViewModelProvider.overrideWith(_PetList.new),
      clockProvider.overrideWithValue(() => clock()),
    ]);
    addTearDown(container.dispose);
    final router = GoRouter(routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const TodayWatcher(child: RecordsHomeScreen()),
        routes: [
          GoRoute(
            path: 'vet',
            name: RouteNames.vetSummary,
            builder: (_, _) => const Text('방문 요약 화면'),
          ),
        ],
      ),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      recordTestRouterApp(container: container, routerConfig: router),
    );
    await pumpFrames(tester);
    await tester.tap(find.text('캘린더').last);
    await tester.pumpAndSettle();
  }

  Finder day(int number) => find.descendant(
        of: find.byType(CalendarDay),
        matching: find.text('$number'),
      );
  final lockMessage = find.text('Bird p1 오늘 체중을 재면\n지난 기록이 열려요');

  Future<void> weighToday(WidgetTester tester) async {
    await tester.tap(find.text('체중 재기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
  }

  testWidgets('오늘 체중을 재면 열리고 지난 날의 기록을 본다', (tester) async {
    await openCalendar(tester);
    expect(lockMessage, findsOneWidget);
    expect(find.byType(NotificationBell), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('잠김')), findsOneWidget);
    // 잠긴 달력은 비쳐 보일 뿐이라 누를 수 없고, 다른 기록도 부르지 않는다.
    verifyNever(() => calendarRepo.fetchMonth(
        petId: any(named: 'petId'), month: any(named: 'month')));

    await weighToday(tester);
    expect(lockMessage, findsNothing);
    expect(find.bySemanticsLabel(RegExp('잠김')), findsNothing);
    expect(find.text('체중 38.6g · 지난 기록과 같아요'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('이전 달'));
    await tester.pumpAndSettle();
    await tester.tap(day(10));
    await tester.pumpAndSettle();
    expect(find.text('체중 38.6g · 전날보다 0.3g 줄었어요'), findsOneWidget);

    await tester.tap(day(11));
    await tester.pumpAndSettle();
    expect(find.text('체중 기록이 없어요'), findsOneWidget);
    expect(find.text('사료 6.0g · 메모: 잘 놀았어요'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('기록 있음')), findsNWidgets(3));

    await tester.tap(day(12));
    await tester.pumpAndSettle();
    expect(find.textContaining('· 기록 없음'), findsOneWidget);

    // 요약을 누르면 날짜 상세가 펼쳐진다. 그 뒤는 day_detail_test가 본다.
    await tester.tap(find.textContaining('· 기록 없음'));
    await tester.pumpAndSettle();
    expect(find.byType(DayDetailView), findsOneWidget);
  });

  for (final (size, textScale) in const [
    (Size(390, 760), 1.0),
    (Size(320, 504), 1.0),
    (Size(320, 504), 2.0),
  ]) {
    // 2026년 10월은 다섯 주, 8월은 여섯 주다.
    for (final today in [
      DateTime(2026, 10, 1),
      DateTime(2026, 10, 9),
      DateTime(2026, 10, 14),
      DateTime(2026, 10, 20),
      DateTime(2026, 10, 31),
      DateTime(2026, 8, 31),
    ]) {
      testWidgets(
          '잠긴 안내가 오늘(${today.month}/${today.day})을 가리지 않는다: '
          '${size.width}x${size.height}, 글자 $textScale배', (tester) async {
        clock = () => today.add(const Duration(hours: 9));
        await openCalendar(tester, size: size, textScale: textScale);
        final card = tester.getRect(
          find.ancestor(of: lockMessage, matching: find.byType(PerchCard)),
        );
        expect(card.overlaps(tester.getRect(day(today.day))), isFalse);
        expect(tester.takeException(), isNull);
        if (textScale == 1) {
          expect(find.text('체중 재기').hitTestable(), findsOneWidget);
        }
        await tester.ensureVisible(find.text('체중 재기'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('체중 재기'));
        await tester.pumpAndSettle();
        expect(find.text('저장'), findsOneWidget);
      });
    }
  }

  testWidgets('잠긴 캘린더를 연 것과 거기서 시작한 체중을 나눠 남긴다', (tester) async {
    final events = recordAnalyticsEvents();
    await openCalendar(tester);
    expect(
      events,
      contains('button_tap button_id=calendar_open screen=/ locked=true'),
    );

    await weighToday(tester);
    expect(
      events.where((e) => e.startsWith('record_input')),
      [
        'record_input_start record_type=weight entry_point=calendar_locked',
        'record_input_saved record_type=weight entry_point=calendar_locked',
      ],
    );

    events.clear();
    await tester.tap(find.text('기록').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('캘린더').last);
    await tester.pumpAndSettle();
    expect(
      events,
      contains('button_tap button_id=calendar_open screen=/ locked=false'),
    );
  });

  testWidgets('잠겨 있어도 병원 방문 요약을 연다', (tester) async {
    await openCalendar(tester);
    expect(lockMessage, findsOneWidget);
    await tester.tap(find.text('병원 방문 요약'));
    await tester.pumpAndSettle();
    expect(find.text('방문 요약 화면'), findsOneWidget);
  });

  testWidgets('보고 있는 동안 자정이 지나면 다시 잠긴다', (tester) async {
    records = [...records, record(DateUtils.dateOnly(now), 38.6)];
    clock = () => DateTime(now.year, now.month, now.day, 23, 59);
    await openCalendar(tester);
    expect(lockMessage, findsNothing);

    clock = () => DateTime(now.year, now.month, now.day + 1);
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(lockMessage, findsOneWidget);
  });

  testWidgets('다음 날 앱으로 돌아오면 다시 잠긴다', (tester) async {
    records = [...records, record(DateUtils.dateOnly(now), 38.6)];
    await openCalendar(tester);
    expect(lockMessage, findsNothing);

    clock = () => DateTime(now.year, now.month, now.day + 1, 8);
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
    expect(lockMessage, findsOneWidget);
  });

  testWidgets('사료와 메모를 못 불러오면 기록이 없다고 하지 않고 다시 받는다', (tester) async {
    records = [...records, record(DateUtils.dateOnly(now), 38.6)];
    var online = false;
    when(() => calendarRepo.fetchMonth(
          petId: any(named: 'petId'),
          month: any(named: 'month'),
        )).thenAnswer((_) async => online ? {} : throw Exception('offline'));
    await openCalendar(tester);
    await tester.tap(find.bySemanticsLabel('이전 달'));
    await tester.pumpAndSettle();
    await tester.tap(day(12));
    await tester.pumpAndSettle();
    expect(find.text('사료와 메모를 불러오지 못했어요'), findsOneWidget);
    expect(find.textContaining('· 기록 없음'), findsNothing);

    online = true;
    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();
    expect(find.text('사료와 메모를 불러오지 못했어요'), findsNothing);
    expect(find.textContaining('· 기록 없음'), findsOneWidget);
  });
}
