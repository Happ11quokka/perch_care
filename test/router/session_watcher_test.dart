// 쓰던 중에 로그인이 풀렸을 때 가는 곳.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/models/first_use.dart';
import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/repositories/auth_repository.dart';
import 'package:perch_care/src/repositories/first_use_repository.dart';
import 'package:perch_care/src/repositories/pet_repository.dart';
import 'package:perch_care/src/repositories/session_repository.dart';
import 'package:perch_care/src/router/app_router.dart';
import 'package:perch_care/src/router/app_shell.dart';
import 'package:perch_care/src/router/app_tab.dart';
import 'package:perch_care/src/router/route_paths.dart';
import 'package:perch_care/src/router/routes/auth_routes.dart';
import 'package:perch_care/src/router/session_watcher.dart';
import 'package:perch_care/src/screens/login/login_screen.dart';
import 'package:perch_care/src/widgets/perch/perch.dart';

class _Session implements SessionRepository {
  @override
  final ValueNotifier<bool> expired = ValueNotifier(false);
  @override
  String? owner = 'a';
  @override
  Future<void> stopNotifications() async {}
}

class _Pets extends Mock implements PetRepository {
  @override
  Future<Pet?> getActivePet({bool forceRefresh = false}) async => null;
  @override
  Future<List<Pet>> getMyPets({bool forceRefresh = false}) async => const [];
}

class _FirstUse extends Mock implements FirstUseRepository {
  @override
  Future<void> remember(FirstUseStep? step) async {}
}

/// 이메일이 곧 사용자다.
class _Auth extends Mock implements AuthRepository {
  _Auth(this.session);
  final _Session session;

  @override
  Future<bool> isEmailRegistered(String email) async => true;
  @override
  Future<LoginAuthenticated> signInWithEmail({
    required String email,
    required String password,
  }) async {
    session
      ..owner = email
      ..expired.value = false;
    return LoginAuthenticated(null);
  }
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

  group('적던 화면을 덮었다가', () {
    final l10n = lookupAppLocalizations(const Locale('ko'));

    Future<void> start(WidgetTester tester) async {
      session = _Session()..owner = 'mina@example.com';
      final root = GlobalKey<NavigatorState>();
      StatefulShellBranch tab(AppTab tab) => StatefulShellBranch(
            routes: [
              GoRoute(
                path: tab.path,
                builder: (_, _) => TextField(key: Key(tab.name)),
              ),
            ],
          );
      router = GoRouter(
        navigatorKey: root,
        observers: [OpenPopups()],
        initialLocation: AppTab.start.path,
        routes: [
          ...authRoutes,
          StatefulShellRoute(
            builder: (_, _, shell) => AppShell(navigationShell: shell),
            navigatorContainerBuilder: (_, shell, children) =>
                AnimatedBranchContainer(
              currentIndex: shell.currentIndex,
              children: children,
            ),
            branches: AppTab.values.map(tab).toList(),
          ),
          GoRoute(
            path: '/form',
            builder: (_, _) =>
                const Scaffold(body: TextField(key: Key('form'))),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionRepositoryProvider.overrideWithValue(session),
            authRepositoryProvider.overrideWithValue(_Auth(session)),
            petRepositoryProvider.overrideWithValue(_Pets()),
            firstUseRepositoryProvider.overrideWithValue(_FirstUse()),
          ],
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

    /// 시작 탭에 글을 적고, 탭바를 덮는 화면에도 적은 뒤에 로그인이 풀린다.
    Future<void> expireWhileWriting(WidgetTester tester) async {
      await start(tester);
      await tester.enterText(find.byKey(Key(AppTab.start.name)), '재채기를 해요');
      router.push('/form');
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('form')), '콩이');
      session.expired.value = true;
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('콩이'), findsNothing);
      await tester.pump(const Duration(seconds: 5));
    }

    Future<void> signIn(WidgetTester tester, String email) async {
      await tester.tap(find.text(l10n.login_continueEmail));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), email);
      await tester.tap(find.text(l10n.email_continue));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'password1');
      await tester.tap(find.text(l10n.login_button));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsNothing);
    }

    testWidgets('같은 사람이 로그인하면 적던 그대로 돌아온다', (tester) async {
      await expireWhileWriting(tester);
      await signIn(tester, 'mina@example.com');
      expect(find.text('콩이'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('재채기를 해요'), findsOneWidget);
    });

    testWidgets('다른 사람이 로그인하면 적던 것이 없다', (tester) async {
      await expireWhileWriting(tester);
      await signIn(tester, 'juno@example.com');
      expect(find.byKey(Key(AppTab.start.name)), findsOneWidget);
      expect(find.text('콩이', skipOffstage: false), findsNothing);
      expect(find.text('재채기를 해요', skipOffstage: false), findsNothing);
    });

    testWidgets('로그인하기 전에는 뒤로 가도 보이지 않는다', (tester) async {
      await expireWhileWriting(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('콩이'), findsNothing);
    });

    /// 탭 위에 적던 시트, 그 위에 다른 시트와 확인 창을 연 채 로그인 화면으로 간다.
    Future<void> leaveWithPopups(WidgetTester tester) async {
      await start(tester);
      final context = tester.element(find.byKey(Key(AppTab.start.name)));
      Widget sheet(String text) => PerchBottomSheet(child: Text(text));
      showPerchBottomSheet<void>(context,
          keep: true, builder: (_) => sheet('적던 시트'));
      showPerchBottomSheet<void>(context, builder: (_) => sheet('보던 시트'));
      showPerchConfirmDialog(context, title: '콩이를 지울까요?', confirmLabel: '지우기');
      await tester.pumpAndSettle();
      expect(find.text('콩이를 지울까요?'), findsOneWidget);
      session.expired.value = true;
      router.push(RoutePaths.login);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
    }

    testWidgets('다른 사람이 로그인하면 열려 있던 시트와 창이 모두 없다', (tester) async {
      await leaveWithPopups(tester);
      await signIn(tester, 'juno@example.com');
      for (final text in ['적던 시트', '보던 시트', '콩이를 지울까요?']) {
        expect(find.text(text, skipOffstage: false), findsNothing);
      }
      expect(openKeptSheets.value, 0);
      expect(find.byKey(Key(AppTab.start.name)), findsOneWidget);
    });

    test('앱의 라우터가 열린 시트와 창을 안다', () {
      expect(AppRouter.router.routerDelegate.builder.observers,
          contains(isA<OpenPopups>()));
    });

    testWidgets('같은 사람이 로그인하면 적던 시트만 남는다', (tester) async {
      await leaveWithPopups(tester);
      await signIn(tester, 'mina@example.com');
      expect(find.text('적던 시트'), findsOneWidget);
      for (final text in ['보던 시트', '콩이를 지울까요?']) {
        expect(find.text(text, skipOffstage: false), findsNothing);
      }
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(openKeptSheets.value, 0);
    });
  });
}
