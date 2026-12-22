// 기간별 그래프 값: 구간, 빈 날, 먹은 양을 모르는 날, 평균의 기준.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/day_record.dart';
import 'package:perch_care/src/models/meal.dart';
import 'package:perch_care/src/models/weight_history.dart';
import 'package:perch_care/src/models/weight_record.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/providers/today_provider.dart';
import 'package:perch_care/src/repositories/calendar_repository.dart';
import 'package:perch_care/src/repositories/meal_repository.dart';
import 'package:perch_care/src/repositories/weight_repository.dart';
import 'package:perch_care/src/view_models/pet/active_pet_view_model.dart';
import 'package:perch_care/src/view_models/records/record_graph_view_model.dart';
import 'package:perch_care/src/view_models/records/records_home_view_model.dart';

import '../../screens/support/record_screen_harness.dart';

class _MockWeightRepository extends Mock implements WeightRepository {}

class _MockCalendarRepository extends Mock implements CalendarRepository {}

class _MockMealRepository extends Mock implements MealRepository {}

final _today = DateTime(2026, 12, 9);
DateTime _ago(int days) =>
    DateTime(_today.year, _today.month, _today.day - days);

WeightRecord _weight(DateTime date, double weight, {int hour = 9}) =>
    WeightRecord(
      id: '$date-$hour',
      petId: 'p1',
      date: date,
      weight: weight,
      recordedHour: hour,
      recordedMinute: 0,
    );

Meal _meal(DateTime date, double grams, {bool isServing = false}) => Meal(
      id: '$date-$grams-$isServing',
      petId: 'p1',
      date: date,
      foodName: '펠릿',
      grams: grams,
      isServing: isServing,
    );

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  late _MockCalendarRepository calendar;
  late List<WeightRecord> weights;
  late List<Meal> recentMeals;

  setUpAll(() => registerFallbackValue(DateTime(2026)));

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    calendar = _MockCalendarRepository();
    weights = [];
    recentMeals = [];
    when(() => calendar.cachedMonth(
          petId: any(named: 'petId'),
          month: any(named: 'month'),
        )).thenReturn(null);
  });

  void stubMonths(Future<List<Meal>> Function(DateTime month) mealsOf) {
    when(() => calendar.fetchMonth(
          petId: 'p1',
          month: any(named: 'month'),
        )).thenAnswer((call) async {
      final month = call.namedArguments[#month] as DateTime;
      final meals = await mealsOf(month);
      return {
        for (final day in {for (final m in meals) m.date})
          day: ?DayRecord.from(MealHistory(meals).on(day), null),
      };
    });
  }

  Future<ProviderContainer> open() async {
    final repository = _MockWeightRepository();
    when(() => repository.fetchLocal(petId: 'p1'))
        .thenAnswer((_) async => weights);
    when(() => repository.fetchAll(petId: 'p1'))
        .thenAnswer((_) async => weights);
    final meals = _MockMealRepository();
    when(() => meals.fetchLocal(petId: 'p1'))
        .thenAnswer((_) async => recentMeals);
    when(() => meals.fetchRecent(petId: 'p1'))
        .thenAnswer((_) async => recentMeals);
    final container = ProviderContainer(overrides: [
      weightRepositoryProvider.overrideWithValue(repository),
      calendarRepositoryProvider.overrideWithValue(calendar),
      mealRepositoryProvider.overrideWithValue(meals),
      activePetViewModelProvider
          .overrideWith(() => ControllableActivePet(initial: testPet('p1'))),
      clockProvider
          .overrideWithValue(() => _today.add(const Duration(hours: 21))),
    ]);
    addTearDown(container.dispose);
    container.listen(recordsHomeViewModelProvider, (_, _) {});
    container.listen(graphPeriodProvider, (_, _) {});
    await container.read(recordsHomeViewModelProvider.future);
    await pumpEventQueue();
    return container;
  }

  Future<RecordGraph> food(ProviderContainer c, DateTime day) async {
    c.listen(foodGraphProvider(day), (_, _) {});
    await pumpEventQueue();
    return c.read(foodGraphProvider(day))!;
  }

  test('구간은 오늘부터 거꾸로 나눠 그 안의 날을 골라도 움직이지 않는다', () {
    GraphRange week(int ago) =>
        GraphPeriod.week.rangeOf(_ago(ago), today: _today);
    expect(week(0), (start: _ago(6), end: _today));
    expect(week(6), week(0));
    expect(week(7), (start: _ago(13), end: _ago(7)));
    expect(
      GraphPeriod.month.rangeOf(_ago(29), today: _today),
      (start: _ago(29), end: _today),
    );
    GraphRange all(DateTime? first) =>
        GraphPeriod.all.rangeOf(_ago(2), today: _today, first: first);
    expect(all(_ago(400)), (start: _ago(400), end: _today));
    expect(all(_ago(1)), (start: _ago(6), end: _today));
    expect(all(null), (start: _ago(6), end: _today));
  });

  test('체중은 하루에 대표 하나이고, 재지 않은 날은 없다', () async {
    weights = [
      _weight(_ago(8), 41),
      _weight(_ago(3), 39, hour: 8),
      _weight(_ago(3), 40, hour: 20),
      _weight(_today, 38.5),
    ];
    stubMonths((_) async => []);
    final container = await open();
    final graph = container.read(weightGraphProvider(_today))!;
    expect(graph.values, hasLength(2));
    expect(graph.values.keys, [_ago(3), _today]);
    expect(
      graph.values[_ago(3)],
      WeightHistory.representative(weights.sublist(1, 3))!.weight,
    );
    expect(container.read(weighedDaysProvider), 3);

    container.read(graphPeriodProvider.notifier).state = GraphPeriod.all;
    final all = container.read(weightGraphProvider(_today))!;
    expect(all.values.keys.first, _ago(8));
    expect(all.totalDays, 9);
    expect((all.low, all.high), (38.5, 41));
  });

  test('먹은 양의 평균은 양을 적은 날만으로 낸다', () async {
    stubMonths((month) async => [
          if (month.month == 12) ...[
            _meal(_today, 4),
            _meal(_today, 2),
            _meal(_ago(1), 9, isServing: true),
            _meal(_ago(2), 0),
          ],
        ]);
    final graph = await food(await open(), _today);
    expect(graph.values, {_ago(2): 0, _today: 6});
    expect(graph.unknownDays, {_ago(1)});
    expect(graph.average, 3);
    expect((graph.isLoading, graph.hasFailed), (false, false));
  });

  test('달을 걸치면 두 달을 모두 읽고, 못 받은 달은 기기의 끼니로 채우며 알린다', () async {
    recentMeals = [_meal(DateTime(2026, 11, 28), 5), _meal(_today, 99)];
    stubMonths((month) async => month.month == 11
        ? throw Exception('offline')
        : [_meal(_today, 6)]);
    final container = await open();
    container.read(graphPeriodProvider.notifier).state = GraphPeriod.month;
    final graph = await food(container, _today);
    expect(graph.values, {DateTime(2026, 11, 28): 5, _today: 6});
    expect(graph.hasFailed, isTrue);
  });

  test('전체는 하루 합계를 쓰고, 받는 동안에는 비었다고 하지 않는다', () async {
    recentMeals = [_meal(_today, 6)];
    stubMonths((_) async => []);
    final reply = Completer<Map<DateTime, double?>>();
    when(() => calendar.fetchFoodTotals(petId: 'p1'))
        .thenAnswer((_) => reply.future);
    final container = await open();
    container.read(graphPeriodProvider.notifier).state = GraphPeriod.all;
    var graph = await food(container, _today);
    expect(graph.isLoading, isTrue);
    expect(graph.values, {_today: 6});

    reply.complete({_ago(500): 3, _ago(10): null, _today: 6});
    await pumpEventQueue();
    graph = container.read(foodGraphProvider(_today))!;
    expect(graph.isLoading, isFalse);
    expect(graph.range, (start: _ago(500), end: _today));
    expect(graph.values, {_ago(500): 3, _today: 6});
    expect(graph.unknownDays, {_ago(10)});
  });

  test('긴 기간은 한 주마다 기록한 날의 평균으로 줄이고, 빈 주는 비운다', () {
    RecordGraph graph(Map<DateTime, double> values, int days) => RecordGraph(
          period: GraphPeriod.all,
          range: (start: _ago(days - 1), end: _today),
          values: values,
        );
    expect(graph({_today: 40}, 120).weeklyAverages, isNull);
    final weekly = graph(
      {_ago(15): 50, _ago(6): 38, _today: 40},
      200,
    ).weeklyAverages!;
    expect(weekly, {_ago(17): 50, _ago(3): 39});
    expect(weekly.keys, [_ago(17), _ago(3)]);
  });
}
