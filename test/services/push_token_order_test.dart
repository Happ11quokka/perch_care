// 로그인이 풀리고 바로 다시 로그인해도 새로 받은 푸시 토큰이 남는다.
// ignore_for_file: depend_on_referenced_packages
import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:firebase_messaging_platform_interface/firebase_messaging_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:perch_care/src/services/firebase/firebase_init.dart';
import 'package:perch_care/src/services/push/push_notification_service.dart';

class _Messaging extends FirebaseMessagingPlatform {
  final calls = <String>[];
  final deleted = Completer<void>();

  @override
  FirebaseMessagingPlatform delegateFor({required FirebaseApp app}) => this;

  @override
  FirebaseMessagingPlatform setInitialValues({bool? isAutoInitEnabled}) => this;

  @override
  Future<NotificationSettings> getNotificationSettings() async =>
      const NotificationSettings(
        alert: AppleNotificationSetting.enabled,
        announcement: AppleNotificationSetting.notSupported,
        authorizationStatus: AuthorizationStatus.authorized,
        badge: AppleNotificationSetting.enabled,
        carPlay: AppleNotificationSetting.notSupported,
        lockScreen: AppleNotificationSetting.enabled,
        notificationCenter: AppleNotificationSetting.enabled,
        showPreviews: AppleShowPreviewSetting.always,
        timeSensitive: AppleNotificationSetting.notSupported,
        criticalAlert: AppleNotificationSetting.notSupported,
        sound: AppleNotificationSetting.enabled,
        providesAppNotificationSettings:
            AppleNotificationSetting.notSupported,
      );

  @override
  Future<String?> getToken({String? vapidKey}) async {
    calls.add('get');
    return null;
  }

  @override
  Stream<String> get onTokenRefresh => const Stream.empty();

  @override
  Future<void> deleteToken() async {
    calls.add('delete');
    await deleted.future;
    calls.add('deleted');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('토큰을 지우는 중에 로그인하면 다 지운 뒤에 새로 받는다', () async {
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
    FirebaseInit.setAvailableForTest(value: true);
    addTearDown(() => FirebaseInit.setAvailableForTest(value: false));
    final messaging = _Messaging();
    FirebaseMessagingPlatform.instance = messaging;
    final push = PushNotificationService.instance;

    final leaving = push.unregister(tellServer: false);
    await pumpEventQueue();
    final joining = push.initialize();
    await pumpEventQueue();
    expect(messaging.calls, ['delete']);

    messaging.deleted.complete();
    await Future.wait([leaving, joining]);
    expect(messaging.calls, ['delete', 'deleted', 'get']);
  });
}
