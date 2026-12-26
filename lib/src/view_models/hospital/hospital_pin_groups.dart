import 'dart:math' as math;

import '../../models/hospital.dart';
import 'hospital_search_view_model.dart';

/// 지도에 하나로 그릴 핀들. 한 곳이면 그 병원의 핀, 여럿이면 몇 곳인지 적은 묶음이다.
typedef HospitalPinGroup = ({List<HospitalPin> pins, GeoPoint center});

/// 이보다 가까운 핀은 서로 가려서 누르기 어렵다(화면 크기 단위).
const _tooClose = 48.0;

/// 이만큼 확대하면 같은 건물 안의 병원만 겹치므로 더 묶지 않고, 따로 누를 수 있게 옆으로 벌린다.
const _streetLevel = 18;
const _pinWidth = 28.0;

/// 지도 배율이 [zoom]일 때 겹치는 핀을 묶는다.
///
/// 배율은 소수점을 버리고 본다. 조금 확대할 때마다 묶음이 바뀌면 어지럽다.
/// 지도 패키지의 묶음 기능은 iOS에서 핀이 하나도 나오지 않아서 쓰지 않는다(flutter_naver_map 1.4.4).
List<HospitalPinGroup> groupPins(List<HospitalPin> pins, double zoom) {
  final level = zoom.floor();
  final worldWidth = 512 * math.pow(2, level).toDouble();
  if (level >= _streetLevel) return _sideBySide(pins, worldWidth);
  final groups = <({math.Point<double> at, List<HospitalPin> pins})>[];
  for (final pin in pins) {
    final at = _onScreen(pin, worldWidth);
    final near = groups.where((g) => g.at.distanceTo(at) < _tooClose).firstOrNull;
    near == null ? groups.add((at: at, pins: [pin])) : near.pins.add(pin);
  }
  return [for (final group in groups) (pins: group.pins, center: _center(group.pins))];
}

List<HospitalPinGroup> _sideBySide(List<HospitalPin> pins, double worldWidth) {
  final taken = <math.Point<double>>[];
  final groups = <HospitalPinGroup>[];
  for (final pin in pins) {
    var at = _onScreen(pin, worldWidth);
    var moved = 0.0;
    while (taken.any((other) => other.distanceTo(at) < _pinWidth)) {
      at += const math.Point(_pinWidth, 0);
      moved += _pinWidth;
    }
    taken.add(at);
    final longitude = pin.longitude + moved / worldWidth * 360;
    groups.add((pins: [pin], center: GeoPoint(pin.latitude, longitude)));
  }
  return groups;
}

/// 메르카토르 도법: 세계 전체의 너비가 [worldWidth]인 지도에서의 자리.
math.Point<double> _onScreen(HospitalPin pin, double worldWidth) {
  final sin = math.sin(pin.latitude * math.pi / 180);
  return math.Point(
    (pin.longitude + 180) / 360 * worldWidth,
    (0.5 - math.log((1 + sin) / (1 - sin)) / (4 * math.pi)) * worldWidth,
  );
}

GeoPoint _center(List<HospitalPin> pins) => GeoPoint(
      pins.fold(0.0, (sum, pin) => sum + pin.latitude) / pins.length,
      pins.fold(0.0, (sum, pin) => sum + pin.longitude) / pins.length,
    );
