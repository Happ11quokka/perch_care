// Google 서비스가 없는 안드로이드(중국 본토): 안 되는 로그인과 푸시를 권하지 않는다.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/screens/login/login_screen.dart';
import 'package:perch_care/src/services/firebase/firebase_init.dart';
import 'package:perch_care/src/services/google/google_client_ids.dart';
import 'package:perch_care/src/services/google/google_services.dart';
import 'package:perch_care/src/services/push/push_notification_service.dart';
import 'package:perch_care/src/utils/platform_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.perch.perch_care/google_services');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  void phoneAnswers(Future<Object?> Function() answer) =>
      messenger.setMockMethodCallHandler(channel, (_) => answer());

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    GoogleServices.setAvailableForTest(value: true);
    FirebaseInit.setAvailableForTest(value: false);
    debugDefaultTargetPlatformOverride = null;
  });

  test('안드로이드에서만 묻고, 모르면 쓸 수 있는 것으로 본다', () async {
    phoneAnswers(() async => false);
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await GoogleServices.check();
    expect(canStartGoogleSignIn, isTrue);

    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await GoogleServices.check();
    expect(canStartGoogleSignIn, isFalse);

    GoogleServices.setAvailableForTest(value: true);
    phoneAnswers(() async => throw PlatformException(code: 'x'));
    await GoogleServices.check();
    expect(canStartGoogleSignIn, isTrue);
  });

  test('안드로이드만 웹 종류의 ID로 토큰을 받고, iOS는 출시된 앱과 같다', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(GoogleClientIds.server, startsWith('351000470573-gn7n7j'));
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(GoogleClientIds.server, startsWith('351000470573-ivirja'));
  });

  test('푸시를 등록하거나 권한을 묻지 않는다', () async {
    // Firebase는 초기화된다. FCM에 손대면 테스트 환경에서는 예외가 난다.
    FirebaseInit.setAvailableForTest(value: true);
    GoogleServices.setAvailableForTest(value: false);
    final push = PushNotificationService.instance;
    await push.initialize();
    expect(await push.requestPermission(), PushPermission.granted);
    await push.unregister();
  });

  for (final available in [true, false]) {
    testWidgets('안드로이드 로그인 화면, Google 서비스 $available', (tester) async {
      final l10n = lookupAppLocalizations(const Locale('zh'));
      GoogleServices.setAvailableForTest(value: available);
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            locale: Locale('zh'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: LoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(l10n.login_google),
        available ? findsOneWidget : findsNothing,
      );
      expect(find.text(l10n.login_continueEmail), findsOneWidget);
      expect(
        find.text(
          available
              ? l10n.login_appleElsewhere
              : l10n.login_appleElsewhereEmail,
        ),
        findsOneWidget,
      );
      debugDefaultTargetPlatformOverride = null;
    });
  }
}
