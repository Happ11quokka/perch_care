// 옛 앱이 새를 등록할 때 보낸 0g은 잰 체중이 아니다.
import 'package:flutter_test/flutter_test.dart';
import 'package:perch_care/src/models/weight_history.dart';
import 'package:perch_care/src/models/weight_record.dart';

void main() {
  test('0 이하의 값은 견주거나 그래프에 그리지 않고, 그날에는 보인다', () {
    WeightRecord record(int day, double weight) =>
        WeightRecord(petId: 'p', date: DateTime(2026, 12, day), weight: weight);
    final today = DateTime(2026, 12, 9);

    final onlyZero = WeightHistory([record(3, 0)]);
    expect(onlyZero.byDay, isEmpty);
    expect(onlyZero.latest, isNull);
    expect(onlyZero.startFor(today).basis, WeightStartBasis.none);
    expect(onlyZero.on(DateTime(2026, 12, 3))!.weight, 0);

    final mixed = WeightHistory([record(1, 40.4), record(3, 0), record(3, 41)]);
    expect(mixed.byDay.values, [40.4, 41]);
    expect(mixed.on(DateTime(2026, 12, 3))!.weight, 41);
    expect(mixed.before(today)!.weight, 41);
  });
}
