import 'package:flutter/foundation.dart';

import '../services/api/token_service.dart';
import '../services/push/push_notification_service.dart';

/// 지금의 로그인이 이어지고 있는지.
abstract class SessionRepository {
  /// 로그아웃하지 않았는데 로그인이 풀렸다. 다시 로그인하면 꺼진다.
  ValueListenable<bool> get expired;

  /// 로그인한 사용자. 로그인이 풀렸으면 풀리기 전의 사용자다.
  String? get owner;

  /// 풀린 뒤에 앞 사람의 알림이 이 휴대폰에 더 오지 않게 한다.
  Future<void> stopNotifications();
}

class SessionRepositoryImpl implements SessionRepository {
  @override
  ValueListenable<bool> get expired => TokenService.instance.expired;

  @override
  String? get owner => TokenService.instance.ownerId;

  @override
  Future<void> stopNotifications() =>
      PushNotificationService.instance.unregister(tellServer: false);
}
