import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/app_feature.dart';
import 'package:perch_care/src/models/shelter.dart';
import 'package:perch_care/src/models/shelter_reading.dart';
import 'package:perch_care/src/models/weight_record.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/feature_switch_repository.dart';
import 'package:perch_care/src/repositories/shelter_repository.dart';
import 'package:perch_care/src/repositories/weight_repository.dart';
import 'package:perch_care/src/view_models/pet/active_pet_view_model.dart';
import 'package:perch_care/src/view_models/records/records_home_view_model.dart';
import 'package:perch_care/src/view_models/shelter/shelter_readings_view_model.dart';
import 'package:perch_care/src/view_models/shelter/shelters_view_model.dart';

import '../../screens/support/record_screen_harness.dart';

class _MockShelters extends Mock implements ShelterRepository {}

class _MockWeights extends Mock implements WeightRepository {}

class _Switches implements FeatureSwitchRepository {
  _Switches(this.enabled);

  Set<AppFeature> enabled;

  @override
  final ValueNotifier<String?> userChanges = ValueNotifier('a');
  @override
  Future<Set<AppFeature>> lastKnown() async => enabled;
  @override
  Future<Set<AppFeature>> fetch() async => enabled;
}

WeightRecord _record(double weight, int hour, {String source = 'shelter'}) {
  final now = DateTime.now();
  return WeightRecord(
    id: '$weight',
    petId: 'p1',
    date: DateTime(now.year, now.month, now.day),
    weight: weight,
    recordedHour: hour,
    recordedMinute: 0,
    source: source,
    createdAt: now,
  );
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  late _MockShelters shelters;
  late _MockWeights weights;
  late _Switches switches;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    shelters = _MockShelters();
    weights = _MockWeights();
    switches = _Switches({AppFeature.shelter});
  });

  Future<ProviderContainer> open({
    List<Shelter>? mine = const [], // null이면 서버가 답하지 않는다
    List<WeightRecord> today = const [],
    List<ShelterQuestion> questions = const [],
  }) async {
    when(() => shelters.getQuestions()).thenAnswer((_) async => questions);
    when(() => shelters.getMine()).thenAnswer((_) async => mine ?? (throw Exception('offline')));
    when(() => weights.fetchLocal(petId: 'p1')).thenAnswer((_) async => today);
    when(() => weights.fetchAll(petId: 'p1')).thenAnswer((_) async => today);
    final container = ProviderContainer(overrides: [
      shelterRepositoryProvider.overrideWithValue(shelters),
      weightRepositoryProvider.overrideWithValue(weights),
      featureSwitchRepositoryProvider.overrideWithValue(switches),
      activePetViewModelProvider
          .overrideWith(() => ControllableActivePet(initial: testPet('p1'))),
    ]);
    addTearDown(container.dispose);
    container.listen(shelterHintProvider(true), (_, _) {});
    container.listen(shelterHintProvider(false), (_, _) {});
    await container.read(recordsHomeViewModelProvider.future);
    await container
        .read(sheltersViewModelProvider.future)
        .catchError((_) => const <Shelter>[]);
    await pumpEventQueue();
    return container;
  }

  Shelter used([List<String> by = const ['p1']]) =>
      Shelter(id: 's1', serial: 'LV7K2Q', petIds: by);

  test('스위치가 꺼지면 서버에 묻지 않고 안내도 없다', () async {
    switches = _Switches({});
    final c = await open(mine: [used()], today: [_record(38.6, 7)]);
    verifyNever(() => shelters.getMine());
    verifyNever(() => shelters.getQuestions());
    expect(c.read(shelterHintProvider(true)), isNull);
    expect(c.read(shelterHintProvider(false)), isNull);
  });

  test('쉼터가 없으면 손으로 체중을 저장한 뒤에만 소개한다', () async {
    final c = await open();
    expect(c.read(shelterHintProvider(false)), isNull);
    expect(c.read(shelterHintProvider(true)), isA<ShelterIntroHint>());
  });

  test('오늘 쉼터가 먼저 잰 값을 보여 준다. 손으로 잰 값은 섞지 않는다', () async {
    final c = await open(
      mine: [used()],
      today: [
        _record(40.0, 6, source: 'manual'),
        _record(38.6, 7),
        _record(39.4, 18),
      ],
    );
    final hint = c.read(shelterHintProvider(false)) as ShelterMeasuredHint;
    expect(hint.record.weight, 38.6);
  });

  test('쉼터를 쓰는 새만 아직 재지 않았다고 알린다', () async {
    var c = await open(mine: [used()]);
    expect(c.read(shelterHintProvider(true)), isA<ShelterNotYetHint>());
    c = await open(mine: [used(['p2'])]);
    expect(c.read(shelterHintProvider(true)), isNull);
  });

  test('할 일이 있으면 측정보다 먼저 알린다: 물어보기, 끊김, 배터리', () async {
    Shelter shelter({bool connected = true, bool low = false}) => Shelter(
          id: 's1',
          serial: 'LV7K2Q',
          petIds: const ['p1'],
          connected: connected,
          batteryPercent: low ? 15 : 80,
          lowBattery: low,
        );
    ShelterQuestion question(String shelterId) => ShelterQuestion(
          shelterId: shelterId,
          date: DateTime.now(),
          readings: const [],
          birds: const [],
        );
    final today = [_record(38.6, 7)];

    var c = await open(
      mine: [shelter(connected: false)],
      today: today,
      questions: [question('s1')],
    );
    expect(c.read(shelterHintProvider(false)), isA<ShelterQuestionHint>());
    c = await open(
      mine: [shelter(connected: false, low: true)],
      today: today,
      questions: [question('다른 새의 쉼터')],
    );
    expect(c.read(shelterHintProvider(false)), isA<ShelterDisconnectedHint>());
    c = await open(mine: [shelter(low: true)], today: today);
    expect(c.read(shelterHintProvider(false)), isA<ShelterLowBatteryHint>());
    c = await open(mine: [shelter()], today: today);
    expect(c.read(shelterHintProvider(false)), isA<ShelterMeasuredHint>());
  });

  test('옮기면 두 새의 체중과 질문을 모두 다시 받는다', () async {
    final c = await open(mine: [used()], today: [_record(38.6, 7)]);
    when(() => weights.fetchAll(petId: 'p2'))
        .thenAnswer((_) async => throw Exception('끊김'));
    when(
      () => shelters.setReadingBird(['a'], from: 'p1', to: 'p2'),
    ).thenAnswer((_) async => false);
    clearInteractions(weights);
    clearInteractions(shelters);
    // 바뀐 뒤에 다시 읽지 못한 것은 실패가 아니다. 이미 정리된 측정이었다는 답은 전한다.
    expect(
      await c
          .read(shelterReadingsViewModelProvider.notifier)
          .move('a', from: 'p1', to: 'p2'),
      isFalse,
    );
    await pumpEventQueue();
    verify(() => weights.fetchAll(petId: 'p1')).called(greaterThan(0));
    verify(() => weights.fetchAll(petId: 'p2')).called(1);
    verify(() => shelters.getMine()).called(1);
    verify(() => shelters.getQuestions()).called(1);
  });

  test('쉼터를 못 읽으면 없는 사람처럼 소개하지 않는다', () async {
    final c = await open(mine: null);
    expect(c.read(sheltersViewModelProvider).hasError, isTrue);
    expect(c.read(shelterHintProvider(true)), isNull);
  });

  test('다른 사용자로 바뀌면 다시 받는다', () async {
    final c = await open(mine: [used()]);
    clearInteractions(shelters);
    when(() => shelters.getMine()).thenAnswer((_) async => const []);
    switches.userChanges.value = 'b';
    await pumpEventQueue();
    verify(() => shelters.getMine()).called(greaterThan(0));
    expect(c.read(sheltersViewModelProvider).valueOrNull, isEmpty);
  });
}
