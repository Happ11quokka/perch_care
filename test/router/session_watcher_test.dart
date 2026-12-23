// 쓰던 중에 로그인이 풀렸을 때 가는 곳.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/session_repository.dart';
import 'package:perch_care/src/router/route_paths.dart';
import 'package:perch_care/src/router/session_watcher.dart';
import 'package:perch_care/src/screens/login/login_screen.dart';
import 'package:perch_care/src/widgets/perch/perch.dart';

class _Session implements SessionRepository {
  @override
  final ValueNotifier<bool> expired = ValueNotifier(false);
  @override
  Future<void> stopNotifications() async {}
}

void main() {
  const notice = '다시 로그인해 주세요.';
  late _Session session;
  late GoRouter router;

  Future<void> open(WidgetTester tester, String location) async {
    session = _Session();
    router = GoRouter(
      initialLocation: location,
      routes: [
        for (final path in ['/records', RoutePaths.emailLogin])
          GoRoute(
            path: path,
            builder: (context, _) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => showPerchBottomSheet<void>(
                    context,
                    keep: true,
                    builder: (_) => const PerchBottomSheet(child: TextField()),
                  ),
                  child: const Text('적기'),
                ),
              ),
            ),
          ),
        GoRoute(
          path: RoutePaths.login,
          builder: (_, _) => const LoginScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sessionRepositoryProvider.overrideWithValue(session)],
        child: MaterialApp.router(
          locale: const Locale('ko'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
          builder: (_, child) => SessionWatcher(router: router, child: child!),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('로그인 화면으로 가서 다시 로그인해 달라고 한다', (tester) async {
    await open(tester, '/records');
    session.expired.value = true;
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text(notice), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('적던 시트가 있으면 닫은 뒤에 간다', (tester) async {
    await open(tester, '/records');
    await tester.tap(find.text('적기'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '재채기');
    session.expired.value = true;
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('재채기'), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    await tester.pump(SessionWatcher.afterSheet);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(LoginScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('로그인 전 화면이면 그대로 둔다', (tester) async {
    await open(tester, RoutePaths.emailLogin);
    session.expired.value = true;
    await tester.pumpAndSettle();
    expect(find.text('적기'), findsOneWidget);
  });
}
