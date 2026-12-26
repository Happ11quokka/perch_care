// 어느 새인지 묻는 까닭. 사실일 때만 말한다.
import 'package:flutter_test/flutter_test.dart';

import 'package:perch_care/src/models/shelter_reading.dart';

void main() {
  ShelterQuestion ask(double weight, Map<String, double?> usual) =>
      ShelterQuestion(
        shelterId: 's',
        date: DateTime(2026, 12, 9),
        readings: [
          ShelterReading(
            id: 'r',
            shelterId: 's',
            date: DateTime(2026, 12, 9),
            hour: 9,
            minute: 0,
            weight: weight,
          ),
        ],
        birds: [
          for (final MapEntry(key: id, value: weight) in usual.entries)
            (petId: id, recentWeight: weight),
        ],
      );

  test('잰 값에 가까운 새와 그 새와 비슷한 새들만, 화면의 순서로 준다', () {
    expect(
      ask(40, {'far': 90, 'b': 43, 'unknown': null, 'a': 40}).alike,
      ['b', 'a'],
    );
    // 잰 값과는 조금 멀어도 가까운 새와 비슷하면 서버가 가리지 못한다.
    expect(ask(37, {'a': 40, 'b': 43}).alike, ['a', 'b']);
    expect(ask(40, {'a': 39, 'b': 40, 'c': 41}).alike, ['a', 'b', 'c']);
  });

  test('비슷한 새가 하나뿐이거나 잰 값이 모두와 다르면 비어 있다', () {
    expect(ask(40, {'a': 40, 'b': 47}).alike, isEmpty);
    expect(ask(60, {'a': 40, 'b': 41}).alike, isEmpty);
    // 둘 다 잰 값과는 가깝지만 서로는 비슷하지 않다.
    expect(ask(40, {'a': 36.5, 'b': 44}).alike, isEmpty);
    expect(ask(40, {'a': 40, 'b': null}).alike, isEmpty);
  });
}
