import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:perch_care/src/models/body_shape.dart';
import 'package:perch_care/src/models/health_state.dart';
import 'package:perch_care/src/models/weight_history.dart';
import 'package:perch_care/src/models/weight_record.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/health_state_repository.dart';
import 'package:perch_care/src/view_models/health_state/health_state_view_model.dart';
import 'package:perch_care/src/view_models/pet/active_pet_view_model.dart';

import '../../screens/support/record_screen_harness.dart';

class _Repository implements HealthStateRepository {
  @override
  Future<void> setCare(String petId, CareState? state, DateTime since) async {}

  @override
  Future<void> forgetCare(String petId, {DateTime? since}) async {}

  @override
  Future<void> forgetVetVisit(String petId, DateTime day) async {}

  @override
  Future<void> markVetVisit(String petId, DateTime day) async {}

  @override
  Future<AlertLimits?> alertLimits(String petId) async => null;

  @override
  final ValueNotifier<int> recordsArrived = ValueNotifier(0);

  /// 받은 요청. 테스트가 원하는 순서로 답한다.
  final requests = <({String petId, Completer<HealthState> answer})>[];

  @override
  Future<HealthState> fetch(String petId) {
    final answer = Completer<HealthState>();
    requests.add((petId: petId, answer: answer));
    return answer.future;
  }

  void answer(int index, HealthMessage message) =>
      requests[index].answer.complete(
            HealthState(petId: requests[index].petId, message: message),
          );
}

void main() {
  late _Repository repo;
  late ControllableActivePet activePet;
  late ProviderContainer container;

  setUp(() {
    repo = _Repository();
    activePet = ControllableActivePet(initial: testPet('p1'));
    container = ProviderContainer(overrides: [
      healthStateRepositoryProvider.overrideWithValue(repo),
      activePetViewModelProvider.overrideWith(() => activePet),
    ]);
    addTearDown(container.dispose);
    container.listen(healthStateViewModelProvider, (_, _) {});
  });

  HealthState? shown() =>
      container.read(healthStateViewModelProvider).valueOrNull;

  test('기록이 서버에 도착하면 다시 받는다', () async {
    repo.answer(0, HealthMessage.stable);
    await pumpEventQueue();
    expect(shown()!.message, HealthMessage.stable);

    repo.recordsArrived.value++;
    await pumpEventQueue();
    repo.answer(1, HealthMessage.changed);
    await pumpEventQueue();
    expect(shown()!.message, HealthMessage.changed);
  });

  test('처음 받는 중에 기록이 도착해도 새 기록으로 계산한 답이 남는다', () async {
    repo.recordsArrived.value++;
    await pumpEventQueue();
    repo.answer(0, HealthMessage.stable);
    await pumpEventQueue();
    repo.answer(1, HealthMessage.changed);
    await pumpEventQueue();
    expect(shown()!.message, HealthMessage.changed);
  });

  test('못 받으면 보던 상태를 두고, 처음부터 못 받으면 비워 둔다', () async {
    repo.requests[0].answer.completeError(Exception('offline'));
    await pumpEventQueue();
    expect(container.read(healthStateViewModelProvider).hasError, isFalse);
    expect(shown(), isNull);

    repo.recordsArrived.value++;
    await pumpEventQueue();
    repo.answer(1, HealthMessage.stable);
    await pumpEventQueue();
    repo.recordsArrived.value++;
    await pumpEventQueue();
    repo.requests[2].answer.completeError(Exception('offline'));
    await pumpEventQueue();
    expect(shown()!.message, HealthMessage.stable);
  });

  test('새를 바꾼 뒤 늦게 온 앞 새의 상태는 버린다', () async {
    repo.answer(0, HealthMessage.stable);
    await pumpEventQueue();
    repo.recordsArrived.value++;
    await pumpEventQueue();

    activePet.setPet(testPet('p2'));
    await pumpEventQueue();
    repo.answer(2, HealthMessage.tracking);
    repo.answer(1, HealthMessage.changed);
    await pumpEventQueue();
    expect((shown()!.petId, shown()!.message), ('p2', HealthMessage.tracking));
  });

  test('서버 응답을 읽고, 화면의 마지막 체중까지 넣은 상태인지 안다', () {
    final state = HealthState.fromJson('p1', {
      'message': 'need_records',
      'records_needed': 3,
      'last_weight': 38.6,
      'last_weight_date': '2026-12-09',
      'body_shape': {
        'step': 2,
        'unavailable': null,
        'weight': 39,
        'weights_used': 5,
        'reference': {'min': 35, 'ideal_min': 42, 'ideal_max': 58, 'max': 65},
      },
    });
    WeightHistory history(int day, double weight) => WeightHistory([
          WeightRecord(petId: 'p1', date: DateTime(2026, 12, 8), weight: 40),
          WeightRecord(petId: 'p1', date: DateTime(2026, 12, day), weight: weight),
        ]);

    expect((state.message, state.recordsNeeded), (HealthMessage.needRecords, 3));
    expect(state.bodyShape.step, BodyStep.slightlyLight);
    expect((state.bodyShape.weight, state.bodyShape.reference?.idealMin), (39.0, 42.0));
    expect(state.includes(history(9, 38.6)), isTrue);
    expect(state.includes(history(9, 30)), isFalse);
    expect(state.includes(history(10, 38.6)), isFalse);
    expect(state.includes(const WeightHistory()), isFalse);
  });

  test('단계가 없으면 까닭을 안다', () {
    final state = HealthState.fromJson('p1', {
      'message': 'tracking',
      'records_needed': 4,
      'last_weight': null,
      'last_weight_date': null,
      'body_shape': {
        'step': null,
        'unavailable': 'growing',
        'weight': null,
        'weights_used': 0,
        'reference': null,
      },
    });
    expect(state.bodyShape.step, isNull);
    expect(state.bodyShape.unavailable, BodyShapeUnavailable.growing);
  });
}
