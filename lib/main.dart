import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'l10n/app_localizations.dart';
import 'src/router/app_router.dart';
import 'src/router/notification_navigation.dart';
import 'src/router/session_watcher.dart';
import 'src/widgets/reduced_motion.dart';
import 'src/theme/app_theme.dart';
import 'src/providers/locale_provider.dart';
import 'src/services/api/api_client.dart';
import 'src/services/firebase/firebase_init.dart';
import 'src/services/push/push_notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 릴리즈 빌드에서 debugPrint 완전 차단 — kDebugMode 가드 없는 호출(서비스 레이어
  // 다수)이 릴리즈에서 문자열 보간 + syslog 출력을 하지 않도록 전역 no-op 처리.
  if (kReleaseMode) {
    debugPrint = (String? message, {int? wrapWidth}) {};
  }

  // iOS에서 앱 재시작 시 secure storage 초기화 문제 방지
  await Future.delayed(const Duration(milliseconds: 50));

  // 독립 초기화 병렬화: dotenv, Firebase, Locale
  // dotenv를 main()에서 먼저 로드 → SplashScreen 진입 시점에 이미 사용 가능
  // dotenv 실패해도 앱은 계속 실행 (환경변수 참조 시점에 StateError)
  Future<void> loadEnv() async {
    try {
      await dotenv.load(fileName: '.env');
    } catch (e) {
      debugPrint('[main] dotenv load error: $e');
    }
  }

  await Future.wait([
    loadEnv(),
    FirebaseInit.ensureInitialized(),
    LocaleProvider.instance.initialize(),
  ]);

  // 서비스 레이어에 언어 코드 resolver 주입 (MVVM: 서비스→provider 역참조 제거)
  // static 필드이므로 ApiClient.initialize() 등 인스턴스 재생성과 무관하게 유지됨
  // 서버가 만드는 글과 알림도 화면에 보이는 언어로 받는다.
  String language() => LocaleProvider.instance.displayedLanguageCode;
  ApiClient.languageCodeResolver = language;
  PushNotificationService.languageCodeResolver = language;

  // FCM 백그라운드 메시지 핸들러 등록 (Firebase 의존)
  // 초기화가 실패한 환경에서는 등록 자체가 예외를 던지므로 건너뛴다.
  if (FirebaseInit.isAvailable) {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }
  unawaited(PushNotificationService.instance.listenForOpenedNotifications(
    (data) => NotificationNavigation.open(AppRouter.router, data),
  ));

  // 나머지 I/O 작업은 SplashScreen에서 수행 (UI 블로킹 최소화)
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeNotifierProvider);

    return MaterialApp.router(
      title: 'Perch Care',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.light,
      routerConfig: AppRouter.router,
      // 어두운 촬영 화면을 지난 뒤에도 시계와 배터리가 보이게, 바탕을 정해 둔다.
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: AppTheme.darkStatusBar,
        child: ReducedMotion(
          child: SessionWatcher(router: AppRouter.router, child: child!),
        ),
      ),
      // Localization
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('ko'), // 한국어 (기본)
        Locale('en'), // 영어
        Locale('zh'), // 중국어
      ],
      // null이면 기기 설정 따름, 아니면 사용자 선택 적용
      locale: locale,
      // zh_Hans, zh_CN 등 변형 로캘을 zh에 매칭 (중국어 사용자 첫 실행 시 한국어 표시 방지)
      localeResolutionCallback: (deviceLocale, supportedLocales) {
        if (locale != null) return locale;
        if (deviceLocale != null) {
          for (final supported in supportedLocales) {
            if (supported.languageCode == deviceLocale.languageCode) {
              return supported;
            }
          }
        }
        return const Locale('ko');
      },
    );
  }
}
