import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/day_record.dart';
import 'package:perch_care/src/models/meal.dart';
import 'package:perch_care/src/models/weight_record.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/providers/today_provider.dart';
import 'package:perch_care/src/repositories/calendar_repository.dart';
import 'package:perch_care/src/repositories/meal_repository.dart';
import 'package:perch_care/src/repositories/weight_repository.dart';
import 'package:perch_care/src/view_models/food/meal_add_view_model.dart';
import 'package:perch_care/src/view_models/pet/active_pet_view_model.dart';
import 'package:perch_care/src/view_models/records/records_calendar_view_model.dart';
import 'package:perch_care/src/view_models/records/records_home_view_model.dart';

import '../../screens/support/record_screen_harness.dart';

class _MockWeightRepository extends Mock implements WeightRepository {}

class _MockCalendarRepository extends Mock implements CalendarRepository {}

class _MockMealRepository extends Mock implements MealRepository {}

final _today = DateTime(2026, 12, 9);
final _yesterday = DateTime(2026, 12, 8);

WeightRecord _record(
  DateTime date, {
  String petId = 'p1',
  String source = 'manual',
}) =>
    WeightRecord(
      id: '$petId-$date',
      petId: petId,
      date: date,
      weight: 38.6,
      source: source,
    );

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  late _MockWeightRepository weights;
  late _MockCalendarRepository calendar;
  late _MockMealRepository meals;
  late ControllableActivePet activePet;
  late DateTime now;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    weights = _MockWeightRepository();
    calendar = _MockCalendarRepository();
    meals = _MockMealRepository();
    when(() => meals.fetchLocal(petId: any(named: 'petId')))
        .thenAnswer((_) async => []);
    when(() => meals.fetchRecent(petId: any(named: 'petId')))
        .thenAnswer((_) async => []);
    now = _today.add(const Duration(hours: 21));
  });

  /// [server]를 주지 않으면 오프라인이다.
  void stub(
    String petId,
    List<WeightRecord> local, {
    List<WeightRecord>? server,
  }) {
    when(() => weights.fetchLocal(petId: petId)).thenAnswer((_) async => local);
    when(() => weights.fetchAll(petId: petId)).thenAnswer(
      (_) async => server ?? (throw Exception('offline')),
    );
  }

  Future<ProviderContainer> open() async {
    activePet = ControllableActivePet(initial: testPet('p1'));
    final container = ProviderContainer(overrides: [
      weightRepositoryProvider.overrideWithValue(weights),
      calendarRepositoryProvider.overrideWithValue(calendar),
      mealRepositoryProvider.overrideWithValue(meals),
      activePetViewModelProvider.overrideWith(() => activePet),
      clockProvider.overrideWithValue(() => now),
    ]);
    addTearDown(container.dispose);
    container.listen(calendarUnlockedProvider, (_, _) {});
    container.listen(recordsCalendarViewModelProvider, (_, _) {});
    await container.read(recordsHomeViewModelProvider.future);
    // 뒤에서 받는 서버 기록까지 기다린다.
    await pumpEventQueue();
    return container;
  }

  bool? unlocked(ProviderContainer c) => c.read(calendarUnlockedProvider);
  CalendarView view(ProviderContainer c) =>
      c.read(recordsCalendarViewModelProvider);

  group('잠금', () {
    test('오늘 체중이 있는 새만 열린다', () async {
      stub('p1', [_record(_today)]);
      stub('p2', [_record(_yesterday, petId: 'p2')]);
      final container = await open();
      expect(unlocked(container), isTrue);

      activePet.setPet(testPet('p2'));
      await container.read(recordsHomeViewModelProvider.future);
      await pumpEventQueue();
      expect(unlocked(container), isFalse);
    });

    test('쉼터가 보낸 오늘 체중이 도착하면 열린다', () async {
      stub('p1', [
        _record(_yesterday),
      ], server: [
        _record(_yesterday),
        _record(_today, source: 'shelter'),
      ]);
      final container = await open();
      await pumpEventQueue();
      expect(unlocked(container), isTrue);
    });

    test('날짜가 바뀌면 잠기고 새 오늘을 고른다', () async {
      stub('p1', [_record(_today)]);
      final container = await open();
      container.read(recordsCalendarViewModelProvider.notifier)
        ..showPreviousMonth()
        ..select(DateTime(2026, 11, 3));
      expect(unlocked(container), isTrue);

      now = DateTime(2026, 12, 10);
      container.read(todayProvider.notifier).refresh();
      await pumpEventQueue();
      expect(unlocked(container), isFalse);
      expect(view(container).selected, DateTime(2026, 12, 10));
      expect(view(container).month, DateTime(2026, 12));
    });
  });

  group('달과 날짜', () {
    test('같은 날 앱으로 돌아오면 보던 날짜와 상세가 그대로다', () async {
      stub('p1', [_record(_today)]);
      final container = await open();
      container.read(recordsCalendarViewModelProvider.notifier)
        ..select(_yesterday)
        ..open(_yesterday);
      container.read(todayProvider.notifier).refresh();
      await pumpEventQueue();
      expect(view(container).selected, _yesterday);
      expect(view(container).isOpen, isTrue);
    });

    test('이번 달 뒤로 가거나 미래 날짜를 고를 수 없다', () async {
      stub('p1', [_record(_today)]);
      final container = await open();
      final calendar = container.read(recordsCalendarViewModelProvider.notifier)
        ..showNextMonth()
        ..select(DateTime(2026, 12, 10));
      expect(view(container).month, DateTime(2026, 12));
      expect(view(container).selected, _today);

      calendar
        ..showPreviousMonth()
        ..select(DateTime(2026, 11, 3))
        ..showNextMonth();
      expect(view(container).month, DateTime(2026, 12));
      expect(view(container).selected, DateTime(2026, 11, 3));
    });

    test('새를 바꿔도 보던 달을 지킨다', () async {
      stub('p1', [_record(_today)]);
      stub('p2', [_record(_today, petId: 'p2')]);
      final container = await open();
      container
          .read(recordsCalendarViewModelProvider.notifier)
          .showPreviousMonth();

      activePet.setPet(testPet('p2'));
      await container.read(recordsHomeViewModelProvider.future);
      await pumpEventQueue();
      expect(view(container).month, DateTime(2026, 11));
    });
  });

  test('받은 달은 기억하고 실패한 달은 다시 받는다', () async {
    stub('p1', [_record(_today)]);
    final container = await open();
    final key = (petId: 'p1', month: DateTime(2026, 12));
    var calls = 0;
    when(() => calendar.fetchMonth(petId: 'p1', month: DateTime(2026, 12)))
        .thenAnswer((_) async {
      if (++calls == 1) throw Exception('offline');
      return {_today: const DayRecord(foodGrams: 6)};
    });

    Future<Map<DateTime, DayRecord>?> look() async {
      final sub = container.listen(monthRecordsProvider(key), (_, _) {});
      await pumpEventQueue();
      final days = sub.read().valueOrNull;
      sub.close();
      await pumpEventQueue();
      return days;
    }

    expect(await look(), isNull);
    expect((await look())![_today]!.foodGrams, 6);
    await look();
    expect(calls, 2);
  });

  test('사료를 저장하면 보고 있는 달을 다시 받는다', () async {
    stub('p1', [_record(_today)]);
    final container = await open();
    final meal = Meal(petId: 'p1', date: _today, foodName: '펠릿', grams: 6);
    var days = <DateTime, DayRecord>{};
    when(() => calendar.fetchMonth(petId: 'p1', month: DateTime(2026, 12)))
        .thenAnswer((_) async => days);
    when(() => meals.save(meal)).thenAnswer((_) async {
      days = {_today: const DayRecord(foodGrams: 6)};
      return meal;
    });
    final month = container.listen(
      monthRecordsProvider((petId: 'p1', month: DateTime(2026, 12))),
      (_, _) {},
    );
    await pumpEventQueue();
    expect(month.read().requireValue, isEmpty);

    await container.read(mealAddViewModelProvider.notifier).save(meal);
    await pumpEventQueue();
    expect(month.read().requireValue[_today]!.foodGrams, 6);
  });
}
