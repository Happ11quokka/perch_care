// 안드로이드의 위치는 휴대폰의 위치 기능으로만 찾는다. Google 서비스를 쓰면 "위치 정확도" 창이 끝없이 떴다.
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator_android/geolocator_android.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';

import 'package:perch_care/src/repositories/location_repository.dart';

class _Phone extends GeolocatorPlatform {
  LocationSettings? asked;

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    asked = locationSettings;
    return Position(
      latitude: 37.5,
      longitude: 127,
      timestamp: DateTime(2026, 12, 27),
      accuracy: 20,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }
}

void main() {
  late _Phone phone;

  setUp(() => GeolocatorPlatform.instance = phone = _Phone());
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('안드로이드는 Google 위치 서비스를 쓰지 않는다', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final position = await LocationRepositoryImpl().current();
    expect(position.point.latitude, 37.5);
    expect(
      phone.asked,
      isA<AndroidSettings>()
          .having((s) => s.forceLocationManager, 'forceLocationManager', isTrue)
          // 보통 정확도로는 "위치 정확도"를 꺼 둔 휴대폰에서 GPS를 켜지 않아 끝내 못 찾는다.
          .having((s) => s.accuracy, 'accuracy', LocationAccuracy.high)
          .having((s) => s.timeLimit, 'timeLimit', isNotNull),
    );
  });

  test('아이폰은 지금까지와 같다', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await LocationRepositoryImpl().current();
    expect(phone.asked, isNot(isA<AndroidSettings>()));
    expect(phone.asked!.accuracy, LocationAccuracy.medium);
  });
}
