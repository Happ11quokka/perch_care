import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';

import '../models/hospital.dart';
import '../services/location/android_location.dart';

enum LocationProblem {
  /// 권한을 주지 않았다. 다시 물을 수 있다.
  denied,

  /// 휴대폰 설정에서만 바꿀 수 있다.
  blocked,

  /// 휴대폰의 위치 기능이 꺼져 있다.
  off,

  /// 시간 안에 찾지 못했다.
  notFound,
}

class LocationException implements Exception {
  const LocationException(this.problem);

  final LocationProblem problem;
}

class DevicePosition {
  const DevicePosition(this.point, {this.approximate = false});

  final GeoPoint point;

  /// 대략적인 위치만 허용했거나 신호가 약해 1km 넘게 틀릴 수 있다.
  final bool approximate;
}

/// 기기의 위치. 거리를 계산하고 병원 지도에 점을 그릴 때만 쓴다. 저장, 전송, 로그, 분석에
/// 쓰지 않는다. 다만 지도를 열면 지도 회사는 화면에 보이는 지역의 요청을 받는다.
abstract class LocationRepository {
  /// 이미 허용해서 묻지 않고 위치를 쓸 수 있다.
  Future<bool> isAllowed();

  /// 지금 위치. 필요하면 권한을 묻는다. 못 얻으면 [LocationException].
  Future<DevicePosition> current();

  /// [problem]을 고칠 수 있는 휴대폰 설정을 연다.
  Future<void> openSettings(LocationProblem problem);
}

class LocationRepositoryImpl implements LocationRepository {
  static const _timeLimit = Duration(seconds: 10);
  static const _lastKnownMaxAge = Duration(minutes: 10);

  GeolocatorPlatform get _geolocator => GeolocatorPlatform.instance;

  @override
  Future<bool> isAllowed() async {
    try {
      return await _geolocator.isLocationServiceEnabled() &&
          switch (await _geolocator.checkPermission()) {
            LocationPermission.whileInUse || LocationPermission.always => true,
            _ => false,
          };
    } catch (_) {
      return false;
    }
  }

  @override
  Future<DevicePosition> current() async {
    try {
      if (!await _geolocator.isLocationServiceEnabled()) {
        throw const LocationException(LocationProblem.off);
      }
      var permission = await _geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await _geolocator.requestPermission();
      }
      switch (permission) {
        case LocationPermission.deniedForever:
          throw const LocationException(LocationProblem.blocked);
        case LocationPermission.denied || LocationPermission.unableToDetermine:
          throw const LocationException(LocationProblem.denied);
        case LocationPermission.whileInUse || LocationPermission.always:
          return await _position();
      }
    } on LocationException {
      rethrow;
    } on LocationServiceDisabledException {
      throw const LocationException(LocationProblem.off);
    } on PermissionDeniedException {
      throw const LocationException(LocationProblem.denied);
    } catch (_) {
      // 예외에 위치가 섞일 수 있어 내용은 남기지 않는다.
      throw const LocationException(LocationProblem.notFound);
    }
  }

  /// 안드로이드는 휴대폰의 위치 기능만 쓴다. Google 서비스로 찾으면 "위치 정확도"를 켜라는
  /// Google 창이 뜨고, 거절하고 돌아올 때마다 다시 찾느라 창이 끝없이 떴다.
  bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  Future<DevicePosition> _position() async {
    try {
      if (_isAndroid) {
        final point = await AndroidLocation.current(_timeLimit)
            .timeout(_timeLimit + const Duration(seconds: 2));
        if (point == null) throw TimeoutException('location');
        return DevicePosition(point, approximate: true);
      }
      return _result(
        await _geolocator
            .getCurrentPosition(
              locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.medium,
                timeLimit: _timeLimit,
              ),
            )
            // 플러그인이 끝내 답하지 않아도 화면이 기다리지 않게 한다.
            .timeout(_timeLimit + const Duration(seconds: 2)),
      );
    } on TimeoutException {
      // 실내에서 느릴 때가 많다. 방금 전 위치가 있으면 그것으로 충분하다.
      final last = await _geolocator.getLastKnownPosition(
        forceLocationManager: true,
      );
      if (last == null ||
          DateTime.now().difference(last.timestamp) > _lastKnownMaxAge) {
        rethrow;
      }
      return _result(last);
    }
  }

  /// 안드로이드에서는 대략적인 위치 권한만 받는다.
  DevicePosition _result(Position p) => DevicePosition(
        GeoPoint(p.latitude, p.longitude),
        approximate: _isAndroid || p.accuracy > 1000,
      );

  @override
  Future<void> openSettings(LocationProblem problem) =>
      problem == LocationProblem.off
          ? _geolocator.openLocationSettings()
          : _geolocator.openAppSettings();
}
