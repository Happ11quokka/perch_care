import 'dart:async';

import 'package:app_settings/app_settings.dart';
import 'package:flutter/foundation.dart';

import '../models/notification_settings.dart';
import '../services/api/api_client.dart';
import '../services/api/token_service.dart';
import '../services/push/push_notification_service.dart';
import '../utils/device_timezone.dart';

export '../services/push/push_notification_service.dart' show PushPermission;

/// 알림 설정, 서버가 쓰는 시간대·언어, 휴대폰의 알림 권한.
abstract class NotificationSettingsRepository {
  /// 로그인한 사용자. 바뀌면 알린다.
  ValueListenable<String?> get currentUserId;

  Future<NotificationSettings> fetch();

  /// 바꾼 항목만 보내고 저장된 전체 설정을 돌려받는다.
  Future<NotificationSettings> update(NotificationSettingsChange change);

  Future<String> deviceTimezone();

  Future<void> saveLocale({required String timezone, required String language});

  /// 휴대폰의 알림 권한을 확인한다. 켜져 있으면 이 기기를 푸시 대상으로 등록한다.
  Future<PushPermission> permission();

  /// 휴대폰의 권한 창을 띄운다. 이미 거절했으면 창 없이 끝난다.
  Future<PushPermission> requestPermission();

  Future<void> openPhoneSettings();
}

class NotificationSettingsRepositoryImpl
    implements NotificationSettingsRepository {
  static const _path = '/users/me/notification-settings';

  // 스플래시가 ApiClient를 다시 만들기 때문에 호출할 때 가져온다.
  ApiClient get _api => ApiClient.instance;
  PushNotificationService get _push => PushNotificationService.instance;

  @override
  ValueListenable<String?> get currentUserId =>
      TokenService.instance.currentUserId;

  @override
  Future<NotificationSettings> fetch() async =>
      NotificationSettings.fromJson(await _api.get(_path));

  @override
  Future<NotificationSettings> update(NotificationSettingsChange change) async =>
      NotificationSettings.fromJson(
        await _api.put(_path, body: change.toJson()),
      );

  @override
  Future<String> deviceTimezone() => currentDeviceTimezone();

  @override
  Future<void> saveLocale({
    required String timezone,
    required String language,
  }) =>
      _api.put(_path, body: {'timezone': timezone, 'language': language});

  @override
  Future<PushPermission> permission() async {
    final permission = await _push.permission();
    // 휴대폰 설정에서 방금 켰을 수 있다. 이미 등록했으면 아무 일도 하지 않는다.
    if (permission == PushPermission.granted) unawaited(_push.initialize());
    return permission;
  }

  @override
  Future<PushPermission> requestPermission() async {
    await _push.initialize();
    return _push.permission();
  }

  @override
  Future<void> openPhoneSettings() =>
      AppSettings.openAppSettings(type: AppSettingsType.notification);
}
