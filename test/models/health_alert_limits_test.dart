import 'package:flutter_test/flutter_test.dart';
import 'package:perch_care/src/models/health_state.dart';
import 'package:perch_care/src/models/weight_history.dart';
import 'package:perch_care/src/models/weight_record.dart';

void main() {
  WeightHistory on(int day, double grams) => WeightHistory([
        WeightRecord(petId: 'a', date: DateTime(2026, 12, day), weight: grams),
      ]);
  final limits = AlertLimits(
    asOf: DateTime(2026, 12, 9),
    weight: 36,
    moods: const ['sick'],
  );

  test('기준에 닿은 체중만 알린다', () {
    final alert = limits.check('a', on(9, 36))!;
    expect((alert.message, alert.change),
        (HealthMessage.reweigh, HealthChange.weightLoss));
    expect(alert.includes(on(9, 36)), isTrue);
    expect(limits.check('a', on(9, 36.1)), isNull);
    expect(limits.check('a', on(12, 35)), isNotNull);
    // 기준을 정하기 전의 체중은 서버가 이미 보았다.
    expect(limits.check('a', on(8, 30)), isNull);
    expect(limits.check('a', const WeightHistory()), isNull);
  });

  group('줄어든 상태는 저절로 끝나지 않는다', () {
    // 서버의 규칙과 같은지는 docs/research/health-score-model/test_rules.py의
    // test_the_app_can_follow_the_same_drop이 같은 표로 본다. 한쪽을 고치면 함께 고친다.
    const none = null;
    const first = HealthNotice.bigDropFirst;
    const open = HealthNotice.bigDrop;
    const returning = HealthNotice.bigDropReturning;

    HealthNotice? after(AlertLimits limits, Map<int, double> days) => limits
        .check(
          'a',
          WeightHistory([
            WeightRecord(petId: 'a', date: DateTime(2026, 11, 1), weight: 100),
            for (final MapEntry(key: day, value: grams) in days.entries)
              WeightRecord(
                petId: 'a',
                date: DateTime(2026, 12, 8 + day),
                weight: grams,
              ),
          ]),
        )
        ?.notice;

    final usual = AlertLimits(
      asOf: DateTime(2026, 12, 9),
      weight: 90,
      recoveredWeight: 95,
      usualWeight: 100,
    );
    final low = AlertLimits(
      asOf: DateTime(2026, 12, 9),
      weight: 201,
      recoveredWeight: 95,
      usualWeight: 100,
      lowDays: 2,
    );

    for (final (days, said) in <(Map<int, double>, HealthNotice?)>[
      ({1: 91}, none),
      ({1: 90}, first),
      ({1: 88, 2: 96}, none),
      ({1: 88, 2: 93}, open),
      ({1: 88, 2: 88}, open),
      ({1: 88, 2: 88, 60: 88}, open),
      ({1: 88, 2: 88, 3: 96}, returning),
      ({1: 88, 2: 88, 3: 96, 4: 96, 5: 96, 6: 96}, returning),
      ({1: 88, 2: 88, 3: 96, 5: 96, 8: 96}, none),
      ({1: 88, 2: 88, 3: 96, 5: 90, 8: 96}, returning),
      ({1: 88, 2: 88, 3: 100, 5: 100, 8: 100, 9: 88}, first),
    ]) {
      test('평소였던 새 $days', () => expect(after(usual, days), said));
    }

    for (final (days, said) in <(Map<int, double>, HealthNotice?)>[
      ({}, open),
      ({1: 88}, open),
      ({1: 96}, returning),
      ({1: 96, 3: 96, 6: 96}, none),
      ({120: 88}, open),
    ]) {
      test('이미 줄어 있던 새 $days', () => expect(after(low, days), said));
    }

    test('오래전에 줄고 그대로인 새는 다시 줄 때만 급하게 알린다', () {
      final held = AlertLimits.fromJson(AlertLimits(
        asOf: DateTime(2026, 12, 9),
        weight: 201,
        recoveredWeight: 95,
        usualWeight: 100,
        lowDays: 2,
        heldWeight: 79.2,
        droppedOn: DateTime(2026, 3, 4),
      ).toJson());
      final said = held.check('a', on(9, 88))!;
      expect((said.message, said.notice),
          (HealthMessage.changed, HealthNotice.bigDropHeld));
      expect(said.changeFromUsual, closeTo(-0.12, 1e-9));
      expect(said.droppedOn, DateTime(2026, 3, 4));
      expect(after(held, {1: 79.3}), HealthNotice.bigDropHeld);
      expect(after(held, {1: 79.2}), open);
      expect(after(held, {1: 96}), returning);
    });

    test('기기에 두었다가 읽어도 줄어든 상태다', () {
      final again = AlertLimits.fromJson(low.toJson());
      expect(after(again, {}), open);
      expect(after(again, {1: 96, 3: 96, 6: 96}), none);
    });

    test('줄어든 값이 하나면 서버가 정한 선보다 무거울 때 끝난다', () {
      final once = AlertLimits(
        asOf: DateTime(2026, 12, 9),
        weight: 94,
        recoveredWeight: 95,
        usualWeight: 100,
        lowDays: 1,
      );
      expect(after(once, {}), first);
      expect(after(once, {1: 94}), open);
      expect(after(once, {1: 94.1}), none);
    });
  });

  test('모르는 말은 더 조심스럽게 읽는다', () {
    HealthState read(Map<String, dynamic> more) => HealthState.fromJson('a', {
          'message': 'stable',
          'status': 'stable',
          'records_needed': 0,
          'body_shape': {'unavailable': 'no_reference', 'weights_used': 0},
          ...more,
        });
    expect(read({'message': 'later'}).message, HealthMessage.changed);
    final full = read({
      'compared_months': 12,
      'change_from_months_ago': -0.12,
      'dropped_on': '2026-03-04',
      'check_weight': {'date': '2026-12-03', 'weight': 950},
      'care': {'state': 'laying', 'since': '2026-09-01', 'ask_ended': true},
      'vet_visits': ['2026-11-02'],
      'ended_care': [
        {'state': 'planned_loss', 'since': '2026-11-20', 'until': '2026-12-01'},
        {'state': 'later', 'since': '2026-11-20', 'until': '2026-12-01'},
      ],
      'visit_resets_usual': true,
    });
    expect((full.comparedMonths, full.droppedOn, full.checkWeight?.weight),
        (12, DateTime(2026, 3, 4), 950));
    expect((full.asksIfCareEnded, full.vetVisits.single, full.visitResetsUsual),
        (true, DateTime(2026, 11, 2), true));
    expect(full.endedCare.single, (
      state: CareState.plannedLoss,
      since: DateTime(2026, 11, 20),
      until: DateTime(2026, 12, 1),
    ));
    expect(read({}).endedCare, isEmpty);
    expect(read({}).vetVisits, isEmpty);
    expect(read({'message': 'later'}).message.needsAttention, isTrue);
    expect(read({'notice': 'later'}).notice, HealthNotice.unknown);
    expect(read({}).notice, isNull); // 앞선 서버에는 없다
    expect(read({'care': {'state': 'later', 'since': '2026-12-01'}}).care, isNull);
    expect(
      read({'care': {'state': 'laying', 'since': '2026-12-01'}}).care,
      (state: CareState.laying, since: DateTime(2026, 12, 1)),
    );
  });

  test('서쪽으로 이동해 날짜가 하루 앞서도 기준을 받은 뒤에 적은 체중이면 알린다', () {
    final received = DateTime.utc(2026, 12, 9, 1);
    final limits = AlertLimits.fromJson({
      'as_of': '2026-12-09',
      'received_at': received.toIso8601String(),
      'weight': 36,
      'moods': <String>[],
    });
    WeightHistory written(int day, Duration after) => WeightHistory([
          WeightRecord(
            petId: 'a',
            date: DateTime(2026, 12, day),
            weight: 30,
            createdAt: received.add(after),
          ),
        ]);
    const hour = Duration(hours: 1);
    expect(limits.check('a', written(8, hour))?.change, HealthChange.weightLoss);
    expect(limits.check('a', written(8, -hour)), isNull);
    expect(limits.check('a', written(7, hour)), isNull);
    final again = AlertLimits.fromJson(limits.toJson());
    expect(again.check('a', written(8, hour)), isNotNull);
  });

  test('기운이 없으면 체중과 관계없이 알린다', () {
    final alert =
        limits.check('a', const WeightHistory(), todayMood: 'sick')!;
    expect((alert.message, alert.change),
        (HealthMessage.changed, HealthChange.noEnergy));
    expect(limits.check('a', on(9, 40), todayMood: 'bad'), isNull);
  });

  test('서버의 답이 지금 기록의 것이면 그것을 따른다', () {
    HealthState received(double weight) => HealthState(
          petId: 'a',
          message: HealthMessage.stable,
          lastWeight: weight,
          lastWeightDate: DateTime(2026, 12, 9),
        );
    HealthState? now(HealthState? state) =>
        healthNow('a', on(9, 35), received: state, limits: limits);
    expect(now(received(35))!.message, HealthMessage.stable);
    expect(now(received(40))!.message, HealthMessage.reweigh);
    expect(now(null)!.message, HealthMessage.reweigh);
  });

  test('기기에 두었다가 다시 읽어도 같다', () {
    final again = AlertLimits.fromJson(limits.toJson());
    expect((again.asOf, again.weight), (limits.asOf, limits.weight));
    expect(again.moods, limits.moods);
  });
}
