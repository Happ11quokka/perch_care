// 알림을 눌렀을 때 열려 있던 시트와 친구 상세.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:perch_care/src/router/notification_navigation.dart';
import 'package:perch_care/src/services/api/token_service.dart';
import 'package:perch_care/src/widgets/perch/perch.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    await TokenService.instance.init();
    await TokenService.instance.saveTokens(accessToken: 'a', refreshToken: 'r');
  });
  tearDown(() => TokenService.instance.clearTokens());

  /// [covering]이면 탭바를 덮는 화면에서 시트를 연다.
  Future<GoRouter> open(
    WidgetTester tester, {
    required bool keep,
    bool covering = false,
  }) async {
    Widget page(BuildContext context) => Scaffold(
          body: TextButton(
            onPressed: () => showPerchBottomSheet<void>(
              context,
              keep: keep,
              builder: (_) => const PerchBottomSheet(child: Text('시트')),
            ),
            child: const Text('열기'),
          ),
        );
    final router = GoRouter(
      initialLocation: covering ? '/hospital' : '/records',
      routes: [
        ShellRoute(
          builder: (_, _, child) => child,
          routes: [
            GoRoute(path: '/records', builder: (context, _) => page(context)),
            GoRoute(path: '/profile', builder: (_, _) => const Text('프로필')),
          ],
        ),
        GoRoute(path: '/hospital', builder: (context, _) => page(context)),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
    expect(find.text('시트'), findsOneWidget);
    return router;
  }

  testWidgets('시트가 열려 있으면 닫고 알림의 화면을 연다', (tester) async {
    final router = await open(tester, keep: false);
    NotificationNavigation.open(router, {'type': 'friend_request'});
    await tester.pumpAndSettle();
    expect(find.text('시트'), findsNothing);
    expect(find.text('프로필'), findsOneWidget);
  });

  testWidgets('적던 시트는 사용자가 닫을 때까지 남는다', (tester) async {
    final router = await open(tester, keep: true);
    NotificationNavigation.open(router, {'type': 'friend_request'});
    await tester.pumpAndSettle();
    expect(find.text('시트'), findsOneWidget);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('프로필'), findsOneWidget);
  });

  testWidgets('탭을 덮는 화면의 적던 시트는 닫은 뒤에 알림의 화면을 연다', (tester) async {
    final router = await open(tester, keep: true, covering: true);
    NotificationNavigation.open(router, {'type': 'daily_reminder'});
    NotificationNavigation.open(router, {'type': 'friend_request'});
    await tester.pumpAndSettle();
    expect(find.text('시트'), findsOneWidget);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('시트'), findsNothing);
    expect(find.text('프로필'), findsOneWidget);
  });

  test('로그인하기 전에 누른 알림은 받은 사람이 로그인했을 때만 연다', () async {
    String tokenOf(String user) => 'h.${base64Url.encode(utf8.encode(
          jsonEncode({'sub': user, 'exp': 4102444800}),
        ))}.s';
    Future<void> signIn(String user) => TokenService.instance
        .saveTokens(accessToken: tokenOf(user), refreshToken: 'r');
    final router = GoRouter(
      routes: [GoRoute(path: '/', builder: (_, _) => const SizedBox())],
    );
    addTearDown(router.dispose);

    for (final (next, location) in [('mina', '/profile'), ('juno', null)]) {
      await signIn('mina');
      await TokenService.instance.expire();
      NotificationNavigation.open(router, {'type': 'friend_request'});
      await signIn(next);
      expect(NotificationNavigation.takePendingLocation(), location);
    }
  });
}
