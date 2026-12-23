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
