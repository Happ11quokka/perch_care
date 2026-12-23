// 앵박사 첫 화면: 새 고르기, 먼저 건네는 말, 빠른 질문, 남은 질문 수.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:perch_care/src/models/ai_quota.dart';
import 'package:perch_care/src/models/app_feature.dart';
import 'package:perch_care/src/models/daily_record.dart';
import 'package:perch_care/src/models/day_progress.dart';
import 'package:perch_care/src/models/health_state.dart';
import 'package:perch_care/src/models/meal.dart';
import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/models/weight_record.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/providers/today_provider.dart';
import 'package:perch_care/src/repositories/ai_quota_repository.dart';
import 'package:perch_care/src/repositories/daily_record_repository.dart';
import 'package:perch_care/src/repositories/health_state_repository.dart';
import 'package:perch_care/src/repositories/meal_repository.dart';
import 'package:perch_care/src/repositories/weight_repository.dart';
import 'package:perch_care/src/view_models/angbaksa/ai_quota_view_model.dart';
import 'package:perch_care/src/view_models/angbaksa/consult_birds_view_model.dart';
import 'package:perch_care/src/view_models/angbaksa/greeting.dart';
import 'package:perch_care/src/view_models/feature_switch/feature_switch_view_model.dart';
import 'package:perch_care/src/view_models/pet/active_pet_view_model.dart';
import 'package:perch_care/src/view_models/pet/pet_list_view_model.dart';

import '../../screens/support/record_screen_harness.dart';

class _Weights extends Mock implements WeightRepository {}

class _Daily extends Mock implements DailyRecordRepository {}

class _Meals extends Fake implements MealRepository {
  List<Meal> meals = [];
  bool offline = false;

  @override
  Future<List<Meal>> fetchLocal({required String petId}) async =>
      [...meals.where((m) => m.petId == petId)];

  @override
  Future<List<Meal>> fetchRecent({required String petId}) =>
      offline ? throw Exception('offline') : fetchLocal(petId: petId);
}

class _Health implements HealthStateRepository {
  @override
  Future<void> setCare(String petId, CareState? state, DateTime since) async {}

  @override
  Future<void> forgetCare(String petId, {DateTime? since}) async {}

  @override
  Future<void> forgetVetVisit(String petId, DateTime day) async {}

  @override
  Future<void> markVetVisit(String petId, DateTime day) async {}

  AlertLimits? limits;

  @override
  Future<AlertLimits?> alertLimits(String petId) async => limits;

  final answers = <String, Map<String, dynamic>>{};

  @override
  final ValueNotifier<int> recordsArrived = ValueNotifier(0);

  @override
  Future<HealthState> fetch(String petId) async =>
      HealthState.fromJson(petId, answers[petId] ?? (throw Exception('offline')));
}

class _Quota implements AiQuotaRepository {
  AiQuota? answer;
  int calls = 0;

  @override
  Future<AiQuota> fetch() async {
    calls++;
    return answer ?? (throw Exception('offline'));
  }
}

class _Pets extends PetListViewModel {
  _Pets(this.pets);

  final List<Pet>? pets;

  @override
  Future<List<Pet>> build() async => pets ?? (throw Exception('offline'));

  void setPets(List<Pet> pets) => state = AsyncData(pets);
}

/// 2026-12-09를 오늘로 둔다.
WeightRecord _weight(int day, double grams) =>
    WeightRecord(petId: 'x', date: DateTime(2026, 12, day), weight: grams);

/// 서버 응답. [weights]의 마지막 기록까지 넣고 계산한 것이다.
Map<String, dynamic> _state(
  String message,
  List<WeightRecord> weights, {
  bool noEnergy = false,
  String? mood,
  double loss = 0.2,
  double gain = 0.2,
  double foodOrMood = 0.2,
  int recordsNeeded = 0,
}) =>
    {
      'message': message,
      'status': message == 'reweigh' ? 'changed' : message,
      'no_energy': noEnergy,
      'big_weight_drop': false,
      'body_shape': {'unavailable': 'no_reference', 'weights_used': 0},
      'recent_mood': mood,
      'probabilities': {
        'weight_loss': loss,
        'weight_gain': gain,
        'food_or_mood': foodOrMood,
      },
      'records_needed': recordsNeeded,
      'last_weight': weights.lastOrNull?.weight,
      'last_weight_date':
          weights.lastOrNull?.date.toIso8601String().substring(0, 10),
    };

void main() {
  late _Weights weights;
  late _Health health;
  late _Daily daily;
  late _Quota quota;
  late _Meals meals;
  late DateTime now;

  setUpAll(() => registerFallbackValue(DateTime(2026)));

  setUp(() {
    weights = _Weights();
    health = _Health();
    daily = _Daily();
    when(() => daily.fetchLocal(any(), any()))
        .thenAnswer((_) async => const DayProgress());
    quota = _Quota();
    meals = _Meals();
    now = DateTime(2026, 12, 9, 20);
  });

  void records(
    String petId, {
    required List<WeightRecord> local,
    List<WeightRecord>? server,
  }) {
    when(() => weights.fetchLocal(petId: petId)).thenAnswer((_) async => local);
    when(() => weights.fetchAll(petId: petId))
        .thenAnswer((_) async => server ?? local);
  }

  ProviderContainer open({
    String? active = 'a',
    List<String>? pets,
    bool shelterOn = false,
  }) {
    final container = ProviderContainer(overrides: [
      weightRepositoryProvider.overrideWithValue(weights),
      healthStateRepositoryProvider.overrideWithValue(health),
      dailyRecordRepositoryProvider.overrideWithValue(daily),
      aiQuotaRepositoryProvider.overrideWithValue(quota),
      mealRepositoryProvider.overrideWithValue(meals),
      featureEnabledProvider(AppFeature.shelter).overrideWithValue(shelterOn),
      clockProvider.overrideWithValue(() => now),
      activePetViewModelProvider.overrideWith(
        () => ControllableActivePet(
          initial: active == null ? null : testPet(active),
        ),
      ),
      petListViewModelProvider.overrideWith(
        () => _Pets(pets?.map(testPet).toList()),
      ),
    ]);
    addTearDown(container.dispose);
    return container;
  }

  /// 새 'a'의 기록이 [local]이고 상태가 [state]일 때 건네는 말.
  Future<Greeting> greet(
    List<WeightRecord> local, [
    Map<String, dynamic>? state,
    bool shelterOn = false,
  ]) async {
    records('a', local: local);
    if (state != null) health.answers['a'] = state;
    final container = open(pets: ['a'], shelterOn: shelterOn);
    container.listen(greetingProvider, (_, _) {});
    await pumpEventQueue();
    return container.read(greetingProvider)!;
  }

  group('먼저 건네는 말', () {
    test('오늘 안 쟀으면 재러 가고, 재면 평소와 비교한 말로 바뀐다', () async {
      final before = [_weight(8, 38.6)];
      final greeting = await greet(before, _state('stable', before));
      expect(greeting.weighedToday, isFalse);
      expect(greeting.topic, GreetingTopic.usual);
      expect(greeting.action, GreetingAction.recordWeight);

      final after = [...before, _weight(9, 38.7)];
      final done = await greet(after, _state('stable', after));
      expect((done.weighedToday, done.weight), (true, 38.7));
      expect(done.topic, GreetingTopic.usual);
      expect(done.action, GreetingAction.viewRecords);
    });

    test('달라졌으면 본 증감을 말하고 같이 보자고 한다', () async {
      final w = [_weight(2, 40), _weight(5, 39.2), _weight(9, 38.6)];
      final greeting = await greet(w, _state('changed', w, loss: 0.9));
      expect(greeting.topic, GreetingTopic.weightLoss);
      expect(greeting.trend, (days: 7, grams: -1.4));
      expect(greeting.action, GreetingAction.ask);
      expect(
        quickQuestionsFor(greeting).first,
        QuickQuestion.weightLess,
      );
    });

    test('판정한 방향과 최근 증감이 다르면 숫자를 말하지 않는다', () async {
      final w = [_weight(3, 38), _weight(9, 38.6)];
      final greeting = await greet(w, _state('changed', w, loss: 0.9));
      expect(greeting.topic, GreetingTopic.weightLoss);
      expect(greeting.trend, isNull);
    });

    test('다시 재 볼 값이면 오늘 쟀어도 다시 재자고 한다', () async {
      final w = [_weight(8, 40), _weight(9, 30)];
      final greeting = await greet(w, _state('reweigh', w, loss: 0.9));
      expect(greeting.topic, GreetingTopic.reweigh);
      expect(greeting.action, GreetingAction.recordWeight);
    });

    test('기록이 적거나 자라는 중이면 평소와 같다고 하지 않는다', () async {
      final w = [_weight(9, 38)];
      final few = await greet(w, _state('need_records', w, recordsNeeded: 3));
      expect((few.topic, few.recordsNeeded), (GreetingTopic.fewRecords, 3));
      expect(few.topic.isComparison, isFalse);

      final growing = await greet(w, _state('tracking', w));
      expect(growing.topic, GreetingTopic.growing);
      expect(growing.topic.isComparison, isFalse);
    });

    test('기운이 없다고 남겼으면 체중보다 먼저 말한다', () async {
      final w = [_weight(8, 38), _weight(9, 38)];
      final greeting =
          await greet(w, _state('changed', w, noEnergy: true, loss: 0.9));
      expect(greeting.topic, GreetingTopic.noEnergy);
      expect(greeting.action, GreetingAction.ask); // 재자고 하지 않는다
      expect(quickQuestionsFor(greeting).first, QuickQuestion.noEnergy);
    });

    test('까닭을 알려 준 상태는 확률보다 그것을 따르고, 모르는 말은 살펴볼 것으로 본다', () async {
      final w = [_weight(8, 38), _weight(9, 38)];
      final slow = await greet(
        w,
        {..._state('changed', w, foodOrMood: 0.9), 'notice': 'slowly_losing'},
      );
      expect(slow.topic, GreetingTopic.weightLoss);
      expect(slow.health!.notice, HealthNotice.slowlyLosing);

      final later = await greet(
        w,
        {..._state('changed', w, loss: 0.9), 'message': 'later', 'notice': 'later'},
      );
      expect(later.topic, GreetingTopic.otherChange);
      expect(later.health!.notice, HealthNotice.unknown);
    });

    test('정한 감량 중이면 비슷하다고도 달라졌다고도 하지 않는다', () async {
      final w = [_weight(8, 38), _weight(9, 38)];
      final greeting = await greet(
        w,
        {..._state('planned_loss', w), 'status': 'stable', 'notice': 'planned_loss'},
      );
      expect(greeting.topic, GreetingTopic.unknown);
      expect(greeting.health, isNull);
    });

    test('체중이 하나도 없으면 첫 체중을 재자고 한다', () async {
      final greeting = await greet([], _state('need_records', []));
      expect(greeting.topic, GreetingTopic.noWeight);
      expect(greeting.action, GreetingAction.recordWeight);
      expect(
        quickQuestionsFor(greeting),
        isNot(contains(QuickQuestion.weightNormal)),
      );
    });

    test('상태가 오늘 체중보다 앞선 것이면 쟀다는 말만 한다', () async {
      final before = [_weight(8, 38)];
      final greeting = await greet(
        [...before, _weight(9, 38.5)],
        _state('changed', before, loss: 0.9),
      );
      expect(greeting.topic, GreetingTopic.unknown);
      expect(greeting.weight, 38.5);
    });

    test('오늘 적은 기운이 아직 서버에 없으면 평소와 비슷하다고 하지 않는다', () async {
      when(() => daily.fetchLocal(any(), any())).thenAnswer(
        (_) async => DayProgress(
          note: DailyRecord(
            petId: 'a',
            recordedDate: DateTime(2026, 12, 9),
            mood: 'sick',
          ),
        ),
      );
      final w = [_weight(8, 38), _weight(9, 38)];
      final before = await greet(w, _state('stable', w));
      expect(before.topic, GreetingTopic.unknown);

      final after = await greet(
        w,
        _state('changed', w, noEnergy: true, mood: 'sick'),
      );
      expect(after.topic, GreetingTopic.noEnergy);
    });

    test('기운이 없다고 적었으면 연결이 없어도 먼저 말한다', () async {
      health.limits =
          AlertLimits(asOf: DateTime(2026, 12, 8), moods: const ['sick']);
      when(() => daily.fetchLocal('a', any())).thenAnswer(
        (_) async => DayProgress(
          note: DailyRecord(
            petId: 'a',
            recordedDate: DateTime(2026, 12, 9),
            mood: 'sick',
          ),
        ),
      );
      final said = await greet([_weight(9, 38)], null);
      expect(said.topic, GreetingTopic.noEnergy);
    });

    test('다른 기기에서 쟀을 수 있어 서버를 보기 전에는 안 쟀다고 하지 않는다', () async {
      final w = [_weight(9, 38)];
      records('a', local: [], server: w);
      health.answers['a'] = _state('stable', w);
      final container = open(pets: ['a']);
      final said = <Greeting?>[];
      container.listen(
        greetingProvider,
        (_, next) => said.add(next),
        fireImmediately: true,
      );
      await pumpEventQueue();
      expect(said.whereType<Greeting>().every((g) => g.weighedToday), isTrue);
      expect(said.last!.topic, GreetingTopic.usual);
    });

    test('서버에 닿지 못하면 기기 기록으로 말한다', () async {
      when(() => weights.fetchLocal(petId: 'a')).thenAnswer((_) async => []);
      when(() => weights.fetchAll(petId: 'a')).thenThrow(Exception('offline'));
      final container = open(pets: ['a']);
      container.listen(greetingProvider, (_, _) {});
      await pumpEventQueue();
      expect(container.read(greetingProvider)!.topic, GreetingTopic.noWeight);
    });

    test('새가 없으면 등록하자고 하고, 모를 때는 아무 말도 하지 않는다', () async {
      final none = open(active: null, pets: []);
      none.listen(greetingProvider, (_, _) {});
      await pumpEventQueue();
      expect(none.read(greetingProvider)!.action, GreetingAction.register);

      final unknown = open(active: null);
      unknown.listen(greetingProvider, (_, _) {});
      await pumpEventQueue();
      expect(unknown.read(greetingProvider), isNull);
    });

    test('두 마리면 살펴볼 새, 안 잰 새, 둘 다 쟀다는 말 순서다', () async {
      final measured = [_weight(9, 38)];
      final container = open(pets: ['a', 'b']);
      container.read(consultBirdsViewModelProvider);
      await pumpEventQueue();
      container.read(consultBirdsViewModelProvider.notifier).toggle('b');
      container.listen(greetingProvider, (_, _) {});

      Future<Greeting> say() async {
        health.recordsArrived.value++;
        await pumpEventQueue();
        return container.read(greetingProvider)!;
      }

      String names(Greeting g) => g.birds.map((b) => b.id).join('+');

      records('a', local: []);
      records('b', local: measured);
      health.answers['a'] = _state('need_records', []);
      health.answers['b'] = _state('changed', measured, loss: 0.9);
      var g = await say();
      expect((names(g), g.topic), ('b', GreetingTopic.weightLoss));

      health.answers['b'] = _state('stable', measured);
      g = await say();
      expect((names(g), g.topic), ('a', GreetingTopic.noWeight));

      records('a', local: measured);
      health.answers['a'] = _state('tracking', measured);
      g = await say();
      expect(names(g), 'a+b');
      expect((g.topic, g.weighedToday), (GreetingTopic.unknown, true));

      health.answers['a'] = _state('stable', measured);
      expect((await say()).topic, GreetingTopic.usual);
    });
  });

  group('쉼터가 잰 날', () {
    WeightRecord shelter(double grams) => WeightRecord(
          petId: 'a',
          date: DateTime(2026, 12, 9),
          weight: grams,
          recordedHour: 7,
          recordedMinute: 42,
          source: 'shelter',
        );
    Meal meal() => Meal(
          petId: 'a',
          date: DateTime(2026, 12, 9),
          foodName: '펠렛',
          grams: 5,
        );

    test('쉼터가 잰 체중과 시각을 말하고 남은 기록을 이어서 하게 한다', () async {
      final w = [_weight(8, 38.7), shelter(38.6)];
      final greeting = await greet(w, _state('stable', w), true);
      expect(greeting.topic, GreetingTopic.shelterWeighed);
      expect(greeting.action, GreetingAction.continueRecord);
      final record = greeting.shelterRecord!;
      expect(
        (record.weight, record.recordedHour, record.recordedMinute),
        (38.6, 7, 42),
      );
    });

    test('스위치가 꺼져 있으면 다른 날과 같은 말을 한다', () async {
      final w = [_weight(8, 38.7), shelter(38.6)];
      final greeting = await greet(w, _state('stable', w));
      expect(greeting.topic, GreetingTopic.usual);
      expect(greeting.action, GreetingAction.viewRecords);
      expect(greeting.shelterRecord, isNull);
    });

    test('사료를 적었거나 건너뛰었으면 나오지 않는다', () async {
      final w = [_weight(8, 38.7), shelter(38.6)];
      meals.meals = [meal()];
      expect((await greet(w, _state('stable', w), true)).topic,
          GreetingTopic.usual);
      meals.offline = true;
      expect((await greet(w, _state('stable', w), true)).topic,
          GreetingTopic.usual);

      meals
        ..meals = []
        ..offline = false;
      when(() => daily.fetchLocal(any(), any())).thenAnswer(
        (_) async => const DayProgress(skipped: {RecordStep.food}),
      );
      expect((await greet(w, _state('stable', w), true)).topic,
          GreetingTopic.usual);
    });

    test('직접도 쟀거나 살펴볼 것이 있으면 그 말이 먼저다', () async {
      final both = [
        shelter(38.6),
        WeightRecord(
          petId: 'a',
          date: DateTime(2026, 12, 9),
          weight: 38.9,
          recordedHour: 9,
          recordedMinute: 0,
        ),
      ];
      expect((await greet(both, _state('stable', [both.last]), true)).topic,
          GreetingTopic.usual);

      final less = [_weight(2, 40), shelter(38.6)];
      expect((await greet(less, _state('changed', less, loss: 0.9), true)).topic,
          GreetingTopic.weightLoss);
    });
  });

  group('새 고르기', () {
    late ProviderContainer container;

    List<String> ids() =>
        container.read(consultBirdsViewModelProvider).selectedIds;
    bool toggle(String id) =>
        container.read(consultBirdsViewModelProvider.notifier).toggle(id);

    setUp(() async {
      container = open(active: 'b', pets: ['a', 'b', 'c']);
      container.listen(consultBirdsViewModelProvider, (_, _) {});
      await pumpEventQueue();
    });

    test('활성 새로 시작해 두 마리까지 고르고 한 마리는 남는다', () {
      expect(ids(), ['b']);
      expect(toggle('a'), isTrue);
      expect(ids(), ['a', 'b']);
      expect(toggle('c'), isFalse);
      expect(ids(), ['a', 'b']);
      toggle('b');
      toggle('a');
      expect(ids(), ['a']);
      expect(
        container.read(activePetViewModelProvider).value!.id,
        'b',
        reason: '여기서 골라도 활성 새는 그대로다',
      );
    });

    test('다른 탭에서 새를 바꾸면 따라가되 이미 고른 새면 그대로 둔다', () async {
      final active = container.read(activePetViewModelProvider.notifier)
          as ControllableActivePet;
      toggle('a');
      active.setPet(testPet('a'));
      await pumpEventQueue();
      expect(ids(), ['a', 'b']);
      active.setPet(testPet('c'));
      await pumpEventQueue();
      expect(ids(), ['c']);
    });

    test('지운 새는 빠진다', () async {
      toggle('a');
      (container.read(petListViewModelProvider.notifier) as _Pets)
          .setPets([testPet('b'), testPet('c')]);
      await pumpEventQueue();
      expect(ids(), ['b']);
      expect(toggle('c'), isTrue);
    });
  });

  group('남은 질문 수', () {
    AiQuota left(int remaining, DateTime resetsAt) => AiQuota(
          questions: MonthlyLimit(limit: 30, remaining: remaining),
          photos: const MonthlyLimit(limit: 10, remaining: 10),
          resetsAt: resetsAt,
        );

    test('한도와 다시 시작하는 때를 서버에서 읽는다', () {
      final read = AiQuota.fromJson({
        'ai_encyclopedia': {
          'monthly_limit': 40,
          'monthly_used': 3,
          'remaining': 37,
        },
        'vision': {'monthly_limit': 12, 'monthly_used': 0, 'remaining': 12},
        'resets_at': '2026-12-31T15:00:00Z',
      });
      expect((read.questions.limit, read.questions.remaining), (40, 37));
      expect(read.photos.limit, 12);
      expect(read.resetsAt.isUtc, isFalse);
      expect(read.resetsAt.toUtc(), DateTime.utc(2026, 12, 31, 15));
    });

    test('다시 시작할 때가 지나면 다 썼다고 막지 않고 새로 받는다', () async {
      quota.answer = left(0, DateTime(2027));
      final container = open(pets: ['a']);
      container.listen(currentQuotaProvider, (_, _) {});
      await pumpEventQueue();
      expect(container.read(currentQuotaProvider)!.questions.remaining, 0);

      quota.answer = null; // 새해 0시, 아직 서버에 닿지 않는다.
      now = DateTime(2027);
      container.read(todayProvider.notifier).refresh();
      await pumpEventQueue();
      expect(quota.calls, 2);
      expect(container.read(currentQuotaProvider), isNull);

      quota.answer = left(30, DateTime(2027, 2));
      await container.read(aiQuotaViewModelProvider.notifier).refresh();
      await pumpEventQueue();
      expect(container.read(currentQuotaProvider)!.questions.remaining, 30);
    });

    test('못 받으면 모르는 채로 두고, 받은 뒤에는 보던 수를 지킨다', () async {
      final container = open(pets: ['a']);
      container.listen(currentQuotaProvider, (_, _) {});
      await pumpEventQueue();
      expect(container.read(currentQuotaProvider), isNull);

      quota.answer = left(27, DateTime(2027));
      await container.read(aiQuotaViewModelProvider.notifier).refresh();
      quota.answer = null;
      await container.read(aiQuotaViewModelProvider.notifier).refresh();
      expect(container.read(currentQuotaProvider)!.questions.remaining, 27);
    });
  });
}
