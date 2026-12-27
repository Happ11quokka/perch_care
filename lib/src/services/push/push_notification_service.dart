import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../api/api_client.dart';
import '../firebase/firebase_init.dart';
import '../google/google_services.dart';

/// 휴대폰의 알림 권한. 안드로이드는 물은 적이 없어도 [denied]로 알려 준다.
enum PushPermission { granted, denied, notAsked }

/// FCM 푸시 알림 서비스
class PushNotificationService {
  static PushNotificationService? _instance;
  static PushNotificationService get instance =>
      _instance ??= PushNotificationService._();

  PushNotificationService._();

  /// 앱 언어 코드 resolver (composition root에서 주입, main.dart 참고)
  /// null 반환 시 플랫폼 로케일로 폴백
  static String? Function()? languageCodeResolver;

  // Firebase 초기화 실패 환경에서 `.instance` 접근이 예외를 던지므로 지연 조회한다.
  FirebaseMessaging get _messaging => FirebaseMessaging.instance;
  // ApiClient.initialize()가 인스턴스를 새로 만들므로 매번 조회한다.
  ApiClient get _api => ApiClient.instance;

  // 스트림 구독 관리
  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _foregroundMessageSub;

  /// 푸시를 받을 수 있는 환경인지. Google 서비스가 없는 안드로이드는 FCM 토큰을 받지 못한다.
  bool get _isSupported =>
      FirebaseInit.isAvailable && GoogleServices.isAvailable;

  bool _isInitialized = false;

  /// 진행 중인 토큰 삭제. [unregister]가 기다리기를 그만둔 뒤에도 끝나지 않았을 수 있다.
  Future<void>? _deleting;

  final _openedNotificationIds = ValueNotifier<Set<String>>(const {});

  /// 앱을 켠 뒤 푸시로 연 앱 안 알림의 id. 알림함이 읽음으로 바꾼다.
  ValueListenable<Set<String>> get openedNotificationIds =>
      _openedNotificationIds;

  /// 알림이 허용돼 있으면 토큰을 등록하고 리스너를 단다. 권한은 묻지 않는다.
  ///
  /// 앱 시작과 로그인 때마다 부른다. 이미 초기화했으면 이 기기만 지금
  /// 로그인한 사용자로 다시 등록한다.
  Future<void> initialize() async {
    // 늦게 끝난 삭제가 새로 받은 토큰을 지우지 않게 한다.
    await _deleting;
    if (_isInitialized) {
      final token = await _messaging.getToken();
      if (token != null) await _registerToken(token);
      return;
    }
    if (!_isSupported) {
      if (kDebugMode) debugPrint('[Push] 푸시를 쓸 수 없는 환경 — 푸시 비활성화');
      return;
    }

    // 1. 권한 확인. 묻는 것은 이유를 설명한 화면이 requestPermission으로 한다.
    if (await permission() != PushPermission.granted) {
      if (kDebugMode) debugPrint('[Push] Notification permission not granted');
      return;
    }

    // 2. FCM 토큰 발급 & 서버 전송
    final token = await _messaging.getToken();
    if (token != null) {
      await _registerToken(token);
    }

    // 3. 토큰 갱신 리스너
    _tokenRefreshSub = _messaging.onTokenRefresh.listen(_registerToken);

    // 4. 포그라운드 메시지 핸들링
    _foregroundMessageSub = FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    _isInitialized = true;
    if (kDebugMode) debugPrint('[Push] PushNotificationService initialized');
  }

  /// 눌러서 연 알림의 `data`를 [onOpened]로 넘긴다. 앱이 꺼져 있던 경우도 포함한다.
  ///
  /// 권한·토큰 처리와 무관하게 알림을 받을 수 있도록 [initialize]와 따로, 앱 시작 시
  /// 한 번 부른다.
  Future<void> listenForOpenedNotifications(
    void Function(Map<String, dynamic> data) onOpened,
  ) async {
    if (!FirebaseInit.isAvailable) return;
    void open(RemoteMessage message) {
      final id = message.data['notification_id'];
      if (id is String) {
        _openedNotificationIds.value = {..._openedNotificationIds.value, id};
      }
      onOpened(message.data);
    }

    FirebaseMessaging.onMessageOpenedApp.listen(open);
    try {
      final launchMessage = await _messaging.getInitialMessage();
      if (launchMessage != null) open(launchMessage);
    } catch (e) {
      if (kDebugMode) debugPrint('[Push] Failed to read launch notification: $e');
    }
  }

  /// 이 휴대폰의 알림 권한. 묻지 않고 확인만 한다.
  Future<PushPermission> permission() async {
    // 푸시를 쓸 수 없는 환경에서는 안내해도 켤 수 없으므로 켜진 것으로 본다.
    if (!_isSupported) return PushPermission.granted;
    final settings = await _messaging.getNotificationSettings();
    return switch (settings.authorizationStatus) {
      AuthorizationStatus.denied => PushPermission.denied,
      AuthorizationStatus.notDetermined => PushPermission.notAsked,
      _ => PushPermission.granted,
    };
  }

  /// 휴대폰의 권한 창을 띄우고, 허용하면 이 기기를 등록한다. 이미 거절했으면 창 없이 끝난다.
  Future<PushPermission> requestPermission() async {
    if (_isSupported) {
      await _messaging.requestPermission(alert: true, badge: true, sound: true);
      unawaited(initialize());
    }
    return permission();
  }

  /// 이 휴대폰으로 지금 계정의 알림이 더 오지 않게 한다. 로그인 토큰을 지우기 전에 부른다.
  ///
  /// 서버에 말하지 못해도 휴대폰의 토큰을 버리면 알림이 오지 않는다. 다음 로그인 때 새로 받는다.
  /// 탈퇴처럼 서버가 이미 지웠으면 [tellServer]를 끈다.
  Future<void> unregister({bool tellServer = true}) async {
    await _tokenRefreshSub?.cancel();
    await _foregroundMessageSub?.cancel();
    _isInitialized = false;
    if (!_isSupported) return;
    try {
      final token = tellServer
          ? await _messaging.getToken().timeout(_unregisterTimeout)
          : null;
      if (token != null) {
        await _api.delete('/users/me/device-token', body: {'token': token});
      }
    } catch (e) {
      if (kDebugMode) debugPrint('[Push] Failed to unregister: $e');
    }
    try {
      final deleting = _messaging.deleteToken();
      _deleting = deleting.then((_) {}, onError: (_) {});
      await deleting.timeout(_unregisterTimeout);
    } catch (e) {
      if (kDebugMode) debugPrint('[Push] Failed to delete token: $e');
    }
  }

  static const _unregisterTimeout = Duration(seconds: 5);

  /// 서버에 FCM 토큰 등록
  Future<void> _registerToken(String token) async {
    try {
      final platform = Platform.isIOS ? 'ios' : 'android';
      final lang = languageCodeResolver?.call()
          ?? WidgetsBinding.instance.platformDispatcher.locale.languageCode;
      // Normalize to supported languages
      final language = const ['ko', 'en', 'zh'].contains(lang) ? lang : 'ko';
      await _api.post('/users/me/device-token', body: {
        'token': token,
        'platform': platform,
        'language': language,
      });
      if (kDebugMode) debugPrint('[Push] Token registered');
    } catch (e) {
      if (kDebugMode) debugPrint('[Push] Failed to register token: $e');
    }
  }

  /// 포그라운드 메시지 수신
  void _handleForegroundMessage(RemoteMessage message) {
    if (kDebugMode) debugPrint('[Push] Foreground message: ${message.notification?.title}');
    // 인앱 알림은 기존 NotificationService polling으로 처리되므로
    // 여기서는 별도 UI 표시 불필요
  }
}

/// 백그라운드 메시지 핸들러 (top-level function 필수)
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (kDebugMode) debugPrint('[Push] Background message: ${message.messageId}');
}
