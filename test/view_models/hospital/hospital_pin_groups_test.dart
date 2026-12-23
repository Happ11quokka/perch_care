import 'package:flutter_test/flutter_test.dart';

import 'package:perch_care/src/view_models/hospital/hospital_pin_groups.dart';
import 'package:perch_care/src/view_models/hospital/hospital_search_view_model.dart';

HospitalPin _pin(String id, double latitude, double longitude) => (
      id: id,
      name: id,
      latitude: latitude,
      longitude: longitude,
      kind: HospitalPinKind.needsCheck,
    );

List<List<String>> _ids(List<HospitalPin> pins, double zoom) => [
      for (final group in groupPins(pins, zoom))
        [for (final pin in group.pins) pin.id],
    ];

void main() {
  // 역삼동의 두 곳은 약 300m, 분당은 약 14km, 부산은 약 320km 떨어져 있다.
  final gangnamA = _pin('강남A', 37.5000, 127.0360);
  final gangnamB = _pin('강남B', 37.5000, 127.0394);
  final bundang = _pin('분당', 37.3800, 127.1150);
  final busan = _pin('부산', 35.1600, 129.1600);
  final all = [gangnamA, busan, gangnamB, bundang];

  test('축소하면 가까운 병원끼리 묶이고, 확대하면 차례로 나뉜다', () {
    expect(_ids(all, 6), [
      ['강남A', '강남B', '분당'],
      ['부산'],
    ]);
    expect(_ids(all, 11), [
      ['강남A', '강남B'],
      ['부산'],
      ['분당'],
    ]);
    expect(_ids(all, 16), [
      ['강남A'],
      ['부산'],
      ['강남B'],
      ['분당'],
    ]);
  });

  test('어느 배율에서도 병원이 빠지거나 두 번 나오지 않는다', () {
    for (var zoom = 5.0; zoom <= 21; zoom += 0.5) {
      final ids = [for (final group in _ids(all, zoom)) ...group];
      expect(ids..sort(), ['강남A', '강남B', '부산', '분당'], reason: '$zoom');
    }
  });

  test('조금만 확대하면 묶음이 그대로다', () {
    expect(_ids(all, 11.9), _ids(all, 11));
  });

  test('묶음은 병원들의 가운데에, 혼자인 병원은 제자리에 둔다', () {
    final [group, alone, _] = groupPins(all, 11);
    expect(group.center.latitude, closeTo(37.5, 1e-9));
    expect(group.center.longitude, closeTo(127.0377, 1e-9));
    expect((alone.center.latitude, alone.center.longitude), (35.16, 129.16));
  });

  test('같은 건물의 병원은 끝까지 확대하면 따로 누를 수 있다', () {
    final same = [gangnamA, _pin('위층', 37.5000, 127.0360)];
    expect(_ids(same, 17), hasLength(1));
    // 18배율에서 화면의 1칸은 경도 360 / (512 × 2^18)도다.
    final [below, above] = groupPins(same, 18);
    expect((below.center.latitude, below.center.longitude), (37.5000, 127.0360));
    final apart = above.center.longitude - below.center.longitude;
    expect(apart / 360 * 512 * (1 << 18), closeTo(28, 0.01)); // 핀의 너비만큼
  });

  test('병원이 없으면 묶음도 없다', () => expect(groupPins([], 10), isEmpty));
}
