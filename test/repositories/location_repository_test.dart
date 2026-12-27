// 안드로이드의 위치는 휴대폰의 위치 기능으로만 찾는다. Google 서비스를 쓰면 "위치 정확도" 창이 끝없이 떴다.
// 대략적인 위치 권한만 받으므로 거리는 늘 어림으로 보여야 한다.
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';

import 'package:perch_care/src/repositories/location_repository.dart';
import 'package:perch_care/src/services/location/android_location.dart';

class _Phone extends GeolocatorPlatform {
  LocationSettings? asked;
  DateTime? lastSeen;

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
    return _at(37.5, DateTime(2026, 12, 27));
  }

  @override
  Future<Position?> getLastKnownPosition({
    bool forceLocationManager = false,
  }) async =>
      lastSeen == null ? null : _at(35.1, lastSeen!);
}

Position _at(double latitude, DateTime time) => Position(
      latitude: latitude,
      longitude: 127,
      timestamp: time,
      accuracy: 20,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Phone phone;

  setUp(() => GeolocatorPlatform.instance = phone = _Phone());
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  void android(List<double>? found) {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(AndroidLocation.channel, (call) async {
      expect(call.method, 'current');
      expect(call.arguments, 10000);
      return found;
    });
  }

  test('안드로이드는 Google 위치 서비스를 쓰지 않고, 거리는 어림이다', () async {
    android([37.4, 126.9]);
    final position = await LocationRepositoryImpl().current();
    expect(position.point.latitude, 37.4);
    expect(position.approximate, isTrue);
    expect(phone.asked, isNull);
  });

  test('안드로이드에서 못 찾으면 방금 전 위치를 쓴다', () async {
    android(null);
    phone.lastSeen = DateTime.now().subtract(const Duration(minutes: 3));
    final position = await LocationRepositoryImpl().current();
    expect(position.point.latitude, 35.1);
    expect(position.approximate, isTrue);
  });

  test('안드로이드에서 오래된 위치뿐이면 못 찾았다고 알린다', () async {
    android(null);
    phone.lastSeen = DateTime.now().subtract(const Duration(hours: 1));
    await expectLater(
      LocationRepositoryImpl().current(),
      throwsA(
        isA<LocationException>()
            .having((e) => e.problem, 'problem', LocationProblem.notFound),
      ),
    );
  });

  test('아이폰은 지금까지와 같다', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final position = await LocationRepositoryImpl().current();
    expect(position.approximate, isFalse);
    expect(phone.asked!.accuracy, LocationAccuracy.medium);
  });
}
