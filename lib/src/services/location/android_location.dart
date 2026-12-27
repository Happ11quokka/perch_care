import 'package:flutter/services.dart';

import '../../models/hospital.dart';

/// 안드로이드에서 대략적인 위치를 한 번 찾는다. 받는 곳은 MainActivity.kt.
///
/// 대략적인 위치 권한만 있으면 안드로이드가 요청을 절전으로 바꿔 GPS를 켜지 않는다. 그러면
/// "위치 정확도"를 껐거나 Google 서비스가 없는 휴대폰에서는 끝내 못 찾는다. 그래서 통신망과
/// GPS에 함께 묻고 먼저 온 답을 쓴다.
class AndroidLocation {
  AndroidLocation._();

  static const channel = MethodChannel('com.perch.perch_care/location');

  /// [limit] 안에 못 찾으면 null.
  static Future<GeoPoint?> current(Duration limit) async {
    final found = await channel.invokeListMethod<double>(
      'current',
      limit.inMilliseconds,
    );
    return found == null ? null : GeoPoint(found[0], found[1]);
  }
}
