import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/daily_record.dart';
import 'package:perch_care/src/models/day_progress.dart';
import 'package:perch_care/src/models/meal.dart';
import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/models/health_state.dart';
import 'package:perch_care/src/models/streak.dart';
import 'package:perch_care/src/models/weight_history.dart';
import 'package:perch_care/src/models/weight_record.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/providers/today_provider.dart';
import 'package:perch_care/src/repositories/daily_record_repository.dart';
import 'package:perch_care/src/repositories/health_state_repository.dart';
import 'package:perch_care/src/repositories/meal_repository.dart';
import 'package:perch_care/src/repositories/streak_repository.dart';
import 'package:perch_care/src/repositories/weight_repository.dart';
import 'package:perch_care/src/view_models/angbaksa/bird_today_view_model.dart';
import 'package:perch_care/src/view_models/daily_record/daily_note_view_model.dart';
import 'package:perch_care/src/view_models/food/meal_add_view_model.dart';
import 'package:perch_care/src/view_models/pet/active_pet_view_model.dart';
import 'package:perch_care/src/view_models/pet/pet_list_view_model.dart';
import 'package:perch_care/src/view_models/records/daily_flow.dart';
import 'package:perch_care/src/view_models/records/records_home_view_model.dart';
import 'package:perch_care/src/view_models/weight/weight_add_view_model.dart';

import '../../screens/support/record_screen_harness.dart';

class _MockWeightRepository extends Mock implements WeightRepository {}

class _MockMealRepository extends Mock implements MealRepository {}

class _MockDailyRecordRepository extends Mock
    implements DailyRecordRepository {}

class _PetList extends PetListViewModel {
  @override
  Future<List<Pet>> build() async => [for (final id in _birds) testPet(id)];
}

/// 서버가 센 연속 기록. null이면 받은 적이 없다.
class _Streaks extends Fake implements StreakRepository {
  Streak? streak;

  @override
  final Listenable changes = ChangeNotifier();

  @override
  Future<Streak?> local() async => streak;

  @override
  Future<Streak?> fetch() async => streak;
}

class _Arrivals extends Fake implements HealthStateRepository {
  @override
  Future<AlertLimits?> alertLimits(String petId) async => null;

  @override
  final ValueNotifier<int> recordsArrived = ValueNotifier(0);

  @override
  Future<HealthState> fetch(String petId) => throw Exception('offline');
}

const _birds = ['p0', 'p1', 'p2', 'p3'];

Meal _meal(String food, double grams, {int day = 21, int hour = 9}) => Meal(
      id: '$food-$day-$hour',
      petId: 'p1',
      date: DateTime(2026, 3, day),
      hour: hour,
      minute: 0,
      foodId: food,
      foodName: food,
      grams: grams,
    );

final _day = DateTime(2026, 3, 21);

WeightRecord _record(
  double weight, {
  String petId = 'p1',
  DateTime? date,
  int? hour,
  String source = 'manual',
  int savedAt = 0,
}) =>
    WeightRecord(
      id: '$petId-$weight-$hour-$savedAt',
      petId: petId,
      date: date ?? _day,
      weight: weight,
      recordedHour: hour,
      recordedMinute: hour == null ? null : 0,
      source: source,
      createdAt: DateTime(2026, 3, 21, 12, savedAt),
    );

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  late _MockWeightRepository repo;
  late _MockMealRepository meals;
  late _MockDailyRecordRepository daily;
  late _Streaks streaks;
  late _Arrivals arrivals;
  late DateTime now;
  late ControllableActivePet activePet;

  setUpAll(() {
    registerFallbackValue(_record(1));
    registerFallbackValue(_meal('a', 1));
    registerFallbackValue(_day);
    registerFallbackValue(RecordStep.food);
    registerFallbackValue(
        DailyNote(petId: 'p1', date: _day, editedAt: _day));
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repo = _MockWeightRepository();
    meals = _MockMealRepository();
    daily = _MockDailyRecordRepository();
    streaks = _Streaks();
    arrivals = _Arrivals();
    now = DateTime(2026, 3, 21, 20);
    when(() => daily.fetchLocal(any(), any()))
        .thenAnswer((_) async => const DayProgress());
    when(() => daily.getByDate(any(), any())).thenAnswer((_) async => null);
    when(() => meals.fetchLocal(petId: any(named: 'petId')))
        .thenAnswer((_) async => []);
    when(() => meals.fetchRecent(petId: any(named: 'petId')))
        .thenAnswer((_) async => []);
  });

  void stub(
    String petId, {
    List<WeightRecord> local = const [],
    Future<List<WeightRecord>> Function()? server,
  }) {
    when(() => repo.fetchLocal(petId: petId)).thenAnswer((_) async => local);
    when(() => repo.fetchAll(petId: petId))
        .thenAnswer((_) => server?.call() ?? Future.value(local));
  }

  ProviderContainer open({String? breedId}) {
    activePet = ControllableActivePet(initial: testPet('p1', breedId: breedId));
    final container = ProviderContainer(overrides: [
      weightRepositoryProvider.overrideWithValue(repo),
      mealRepositoryProvider.overrideWithValue(meals),
      dailyRecordRepositoryProvider.overrideWithValue(daily),
      streakRepositoryProvider.overrideWithValue(streaks),
      healthStateRepositoryProvider.overrideWithValue(arrivals),
      petListViewModelProvider.overrideWith(_PetList.new),
      clockProvider.overrideWithValue(() => now),
      activePetViewModelProvider.overrideWith(() => activePet),
    ]);
    addTearDown(container.dispose);
    container.listen(recordsHomeViewModelProvider, (_, __) {});
    return container;
  }

  Future<RecordsHomeState> load(ProviderContainer c) =>
      c.read(recordsHomeViewModelProvider.future);

  RecordsHomeState shown(ProviderContainer c) =>
      c.read(recordsHomeViewModelProvider).requireValue;

  group('다이얼 시작값', () {
    test('같은 날 잰 값, 없으면 앞선 날의 대표값에서 시작한다', () async {
      stub('p1', local: [
        _record(38.2, date: DateTime(2026, 3, 18), hour: 9),
        _record(38.9, date: DateTime(2026, 3, 20), hour: 9),
        _record(38.6, hour: 9),
      ]);
      final state = await load(open());

      expect(state.startFor(_day),
          (weight: 38.6, basis: WeightStartBasis.sameDay));
      expect(state.startFor(DateTime(2026, 3, 19)),
          (weight: 38.2, basis: WeightStartBasis.dayBefore));
      expect(state.startFor(DateTime(2026, 3, 30)),
          (weight: 38.6, basis: WeightStartBasis.earlier));
    });

    test('첫 기록이면 품종의 알맞은 체중에서 시작한다', () async {
      stub('p1');
      when(() => repo.breedStartWeight('b1')).thenAnswer((_) async => 95);
      final state = await load(open(breedId: 'b1'));

      expect(state.startFor(_day), (weight: 95.0, basis: WeightStartBasis.none));
    });

    test('기기에 기록이 없어도 서버에 있으면 첫 기록으로 보지 않는다', () async {
      stub('p1', server: () async => [_record(38.9, hour: 9)]);
      final state = await load(open(breedId: 'b1'));

      expect(state.startFor(_day).weight, 38.9);
      verifyNever(() => repo.breedStartWeight(any()));
    });
  });

  group('하루 대표값', () {
    Future<double?> of(List<WeightRecord> day) async {
      stub('p1', local: day);
      return (await load(open())).weights.on(_day)?.weight;
    }

    test('저장한 순서와 상관없이 가장 늦은 시각의 값이다', () async {
      expect(
        await of([
          _record(39.1, hour: 20, savedAt: 1),
          _record(38.6, hour: 9, savedAt: 2),
        ]),
        39.1,
      );
    });

    test('직접 잰 값이 있으면 쉼터 값은 쓰지 않는다', () async {
      expect(
        await of([
          _record(38.6, hour: 9),
          _record(37.0, hour: 21, source: 'shelter'),
        ]),
        38.6,
      );
    });

    test('쉼터 값뿐이면 첫 값이다', () async {
      expect(
        await of([
          _record(37.4, hour: 21, source: 'shelter'),
          _record(37.0, hour: 7, source: 'shelter'),
        ]),
        37.0,
      );
    });

    test('시각 모름은 마지막에 저장했을 때만 쓴다', () async {
      expect(
        await of([_record(36.0, savedAt: 1), _record(38.6, hour: 9, savedAt: 2)]),
        38.6,
      );
      expect(
        await of([_record(36.0, savedAt: 3), _record(38.6, hour: 9, savedAt: 2)]),
        36.0,
      );
    });
  });

  /// 앵박사가 말하는 오늘 상태를 그 뒤로 몇 번 새로 만들었는지.
  Future<int> Function() todayReads(ProviderContainer c) {
    var builds = 0;
    c.listen(birdTodayViewModelProvider('p1'), (_, next) {
      if (next.isLoading) builds++;
    });
    return () async {
      await pumpEventQueue();
      return builds;
    };
  }

  test('기기 기록을 바로 보여 주고 서버 기록으로 바꾼다', () async {
    final server = Completer<List<WeightRecord>>();
    stub('p1', local: [_record(38.6, hour: 9)], server: () => server.future);
    final container = open();

    expect((await load(container)).weights.on(_day)!.weight, 38.6);

    await pumpEventQueue();
    server.complete([_record(39.1, hour: 20)]);
    await pumpEventQueue();
    expect(shown(container).weights.on(_day)!.weight, 39.1);
  });

  test('서버 기록을 못 받으면 보던 기록을 그대로 둔다', () async {
    stub('p1',
        local: [_record(38.6, hour: 9)],
        server: () => Future.error(Exception('offline')));
    final container = open();
    await load(container);
    await pumpEventQueue();

    expect(shown(container).weights.on(_day)!.weight, 38.6);
  });

  test('쌓아 둔 기록이 서버에 도착하면 다시 받는다', () async {
    var server = [_record(38.6, hour: 9)];
    stub('p1', local: server, server: () async => server);
    final container = open();
    await load(container);
    await pumpEventQueue();

    server = [_record(39.1, hour: 9)];
    arrivals.recordsArrived.value++;
    await pumpEventQueue();
    expect(shown(container).weights.on(_day)!.weight, 39.1);
  });

  test('새를 바꾼 뒤 늦게 온 앞 새의 기록은 버린다', () async {
    final late = Completer<List<WeightRecord>>();
    stub('p1', local: [_record(38.6, hour: 9)], server: () => late.future);
    stub('p2', local: [_record(90, petId: 'p2', hour: 9)]);
    final container = open();
    await load(container);
    await pumpEventQueue();

    activePet.setPet(testPet('p2'));
    await load(container);
    late.complete([_record(12, hour: 20)]);
    await pumpEventQueue();

    expect(shown(container).pet!.id, 'p2');
    expect(shown(container).weights.on(_day)!.weight, 90);
  });

  test('체중을 저장하면 바로 다시 읽는다', () async {
    var local = [_record(38.6, hour: 9)];
    when(() => repo.fetchLocal(petId: 'p1')).thenAnswer((_) async => local);
    when(() => repo.fetchAll(petId: 'p1')).thenAnswer((_) async => local);
    when(() => repo.saveRecord(any())).thenAnswer((i) async {
      final saved = i.positionalArguments.single as WeightRecord;
      local = [...local, saved];
      return saved;
    });
    final container = open();
    await load(container);
    await container.read(weightAddViewModelProvider.future);

    await container
        .read(weightAddViewModelProvider.notifier)
        .saveRecord(_record(39.4, hour: 21));
    final state = await load(container);

    expect(state.weights.on(_day)!.weight, 39.4);
    expect(state.weights.records, hasLength(2));
  });

  group('사료', () {
    test('사료마다 그날까지의 마지막 기록을 찾는다', () async {
      stub('p1', local: [_record(38.6, hour: 9)]);
      final recorded = [
        _meal('펠릿', 6, day: 20, hour: 21),
        _meal('펠릿', 5, day: 20, hour: 8),
        _meal('간식', 1, day: 19),
        _meal('펠릿', 9, day: 25),
        // 출시된 앱이 적은 항목은 등록한 사료가 아니다.
        Meal(petId: 'p1', date: _day, foodName: '씨앗', grams: 12),
      ];
      when(() => meals.fetchLocal(petId: 'p1'))
          .thenAnswer((_) async => recorded);
      final history = (await load(open())).meals;

      expect(history.last(_day)!.grams, 6);
      expect(history.last(_day, foodId: '간식')!.grams, 1);
      expect(history.last(_day, foodId: '이유식'), isNull);
    });

    test('체중과 사료 중 하나를 못 받아도 다른 하나는 보여 준다', () async {
      stub('p1',
          local: [_record(38.6, hour: 9)],
          server: () => Future.error(Exception('offline')));
      when(() => meals.fetchRecent(petId: 'p1'))
          .thenAnswer((_) async => [_meal('펠릿', 6)]);
      final container = open();
      await load(container);
      await pumpEventQueue();

      expect(shown(container).weights.on(_day)!.weight, 38.6);
      expect(shown(container).meals.last(_day)!.grams, 6);
    });

    test('저장하면 바로 다시 읽는다', () async {
      stub('p1', local: [_record(38.6, hour: 9)]);
      var recorded = <Meal>[];
      when(() => meals.fetchLocal(petId: 'p1'))
          .thenAnswer((_) async => recorded);
      when(() => meals.fetchRecent(petId: 'p1'))
          .thenAnswer((_) async => recorded);
      when(() => meals.save(any())).thenAnswer((i) async {
        recorded = [i.positionalArguments.single as Meal];
        return recorded.single;
      });
      final container = open();
      await load(container);
      final reads = todayReads(container);
      await container
          .read(mealAddViewModelProvider.notifier)
          .save(_meal('펠릿', 7));
      expect(await reads(), 1);

      expect((await load(container)).meals.last(_day)!.grams, 7);
    });
  });

  group('오늘 할 일', () {
    DailyRecord note({String? mood, String? notes, int? activity}) =>
        DailyRecord(
          petId: 'p1',
          recordedDate: _day,
          mood: mood,
          notes: notes,
          activityLevel: activity,
        );

    test('체중, 사료, 메모 차례로 남은 첫 단계다', () {
      RecordStep? next({
        bool weight = true,
        List<Meal> meals = const [],
        DayProgress progress = const DayProgress(),
      }) =>
          RecordsHomeState(
            today: _day,
            weights: WeightHistory([if (weight) _record(38.9)]),
            meals: MealHistory(meals),
            progress: progress,
          ).nextStep;

      const foodSkipped = {RecordStep.food};
      expect(next(weight: false, meals: [_meal('a', 6)]), RecordStep.weight);
      expect(next(meals: [_meal('a', 6, day: 20)]), RecordStep.food);
      expect(next(meals: [_meal('a', 0)]), RecordStep.memo);
      expect(next(progress: const DayProgress(skipped: foodSkipped)),
          RecordStep.memo);
      // 출시된 앱이 활동량만 적은 날은 아직 메모를 남길 수 있다.
      expect(
        next(progress: DayProgress(note: note(activity: 3), skipped: foodSkipped)),
        RecordStep.memo,
      );
      expect(
        next(progress: DayProgress(note: note(notes: '메모'), skipped: foodSkipped)),
        isNull,
      );
      expect(
        next(progress: const DayProgress(skipped: {...foodSkipped, RecordStep.memo})),
        isNull,
      );
    });

    test('건너뛰거나 메모를 저장하면 바로 다음으로 넘어간다', () async {
      stub('p1', local: [_record(38.9)]);
      when(() => daily.skipStep(any(), any(), any())).thenAnswer((_) async {});
      when(() => daily.saveNote(any())).thenAnswer((_) async {});
      final c = open();
      expect((await load(c)).nextStep, RecordStep.food);
      final reads = todayReads(c);

      when(() => daily.fetchLocal('p1', _day)).thenAnswer(
          (_) async => const DayProgress(skipped: {RecordStep.food}));
      await c
          .read(recordsHomeViewModelProvider.notifier)
          .skip('p1', _day, RecordStep.food);
      expect((await load(c)).nextStep, RecordStep.memo);
      verify(() => daily.skipStep('p1', _day, RecordStep.food)).called(1);
      expect(await reads(), 1);

      when(() => daily.fetchLocal('p1', _day)).thenAnswer((_) async =>
          DayProgress(note: note(mood: 'good'), skipped: {RecordStep.food}));
      await c.read(dailyNoteViewModelProvider.notifier).save(DailyNote(
          petId: 'p1', date: _day, editedAt: now, mood: Mood.good));
      expect((await load(c)).nextStep, isNull);
    });

    test('다른 기기에서 적은 메모를 받아 온다', () async {
      stub('p1', local: [_record(38.9)]);
      when(() => meals.fetchLocal(petId: 'p1'))
          .thenAnswer((_) async => [_meal('a', 6)]);
      when(() => meals.fetchRecent(petId: 'p1'))
          .thenAnswer((_) async => [_meal('a', 6)]);
      when(() => daily.getByDate('p1', _day)).thenAnswer((_) async {
        when(() => daily.fetchLocal('p1', _day))
            .thenAnswer((_) async => DayProgress(note: note(mood: 'bad')));
        return null;
      });
      final c = open();
      expect((await load(c)).nextStep, RecordStep.memo);
      await pumpEventQueue();
      expect(shown(c).nextStep, isNull);
    });

    test('날짜가 바뀌면 다시 체중부터다', () async {
      stub('p1', local: [_record(38.9)]);
      final c = open();
      expect((await load(c)).nextStep, RecordStep.food);
      now = DateTime(2026, 3, 22);
      c.read(todayProvider.notifier).refresh();
      expect((await load(c)).nextStep, RecordStep.weight);
    });

    group('다음 새는 칩 순서대로 오늘 체중이 없는 새이고, 끝에서 처음으로 돌아간다', () {
      Future<DailyFlow> flow({Streak? streak}) async {
        streaks.streak = streak;
        final c = open();
        c.listen(dailyFlowProvider, (_, __) {});
        await load(c);
        await pumpEventQueue();
        return c.read(dailyFlowProvider)!;
      }

      test('다른 기기에서 잰 새도 안다', () async {
        stub('p1', local: [_record(38)]);
        final result = await flow(
          streak: Streak.fromJson({
            'best': 1,
            'has_uncounted_history': false,
            'last_run': null,
            'recent_days': <String>[],
            'last_weighed': {'p2': '2026-03-21', 'p3': '2026-03-20'},
          }),
        );
        expect(result.weighed, {'p1', 'p2'});
        expect(result.nextBird!.id, 'p3');
      });

      test('연속 기록을 받은 적이 없으면 기기의 기록으로 안다', () async {
        stub('p0');
        for (final id in ['p1', 'p2', 'p3']) {
          stub(id, local: [_record(38, petId: id)]);
        }
        expect((await flow()).nextBird!.id, 'p0');

        stub('p0', local: [_record(38, petId: 'p0')]);
        final done = await flow();
        expect((done.weighed.length, done.nextBird), (4, null));
      });
    });
  });
}
