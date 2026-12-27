import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// 이 휴대폰에서 Google Play 서비스를 쓸 수 있는지.
///
/// 중국 본토의 안드로이드에는 대부분 없다. 그러면 Google 로그인과 FCM 푸시가 동작하지 않으므로
/// 로그인 버튼을 숨기고 푸시를 등록하지 않는다. 안드로이드가 아니면 늘 쓸 수 있다.
class GoogleServices {
  GoogleServices._();

  static const _channel = MethodChannel('com.perch.perch_care/google_services');

  static bool _isAvailable = true;

  static bool get isAvailable => _isAvailable;

  /// 앱을 켤 때 한 번 부른다. 알 수 없으면 쓸 수 있는 것으로 둔다.
  static Future<void> check() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      _isAvailable =
          await _channel.invokeMethod<bool>('isAvailable') ?? true;
    } catch (e) {
      debugPrint('[GoogleServices] $e');
    }
  }

  @visibleForTesting
  static void setAvailableForTest({required bool value}) {
    _isAvailable = value;
  }
}
