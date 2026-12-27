import 'package:flutter/foundation.dart';

/// Google 로그인에 쓰는 ID. 공개되는 값이다.
class GoogleClientIds {
  GoogleClientIds._();

  /// iOS 앱. 안드로이드는 이 값을 쓰지 않고 패키지 이름과 서명으로 앱을 알아본다.
  static const ios =
      '351000470573-9cu20o306ho5jepgee2b474jnd0ah08b.apps.googleusercontent.com';

  /// 서버가 확인하는 토큰의 받는 곳. 안드로이드는 "웹 애플리케이션" 종류의 ID만 받는다.
  /// iOS는 출시된 앱과 같은 값을 쓴다. 서버는 둘 다 받는다(`google_audiences`).
  static String get server => defaultTargetPlatform == TargetPlatform.android
      ? '351000470573-gn7n7jmqnaqvfvvqqtb0arj4h5n5r9bp.apps.googleusercontent.com'
      : '351000470573-ivirja6bvfpqk0rsg1shd048erdk1tv4.apps.googleusercontent.com';
}
