import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/auth_repository.dart';
import 'package:perch_care/src/router/route_names.dart';
import 'package:perch_care/src/screens/profile_setup/profile_setup_screen.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

/// ProfileSetupScreen을 여는 최소 라우터.
GoRouter _router() {
  return GoRouter(
    initialLocation: '/host',
    routes: [
      GoRoute(
        path: '/host',
        builder: (context, state) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => context.pushNamed(RouteNames.profileSetup),
              child: const Text('OPEN_SETUP'),
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/setup',
        name: RouteNames.profileSetup,
        builder: (context, state) => const ProfileSetupScreen(),
      ),
    ],
  );
}

Widget _app(GoRouter router, AuthRepository repo) {
  return ProviderScope(
    overrides: [authRepositoryProvider.overrideWithValue(repo)],
    child: MaterialApp.router(
      routerConfig: router,
      locale: const Locale('ko'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ko'), Locale('en'), Locale('zh')],
    ),
  );
}

void main() {
  late MockAuthRepository repo;

  setUpAll(() {
    registerFallbackValue('');
  });

  setUp(() {
    repo = MockAuthRepository();
    when(() => repo.getProfile())
        .thenAnswer((_) async => <String, dynamic>{'nickname': 'old'});
    when(() => repo.updateProfile(
          nickname: any(named: 'nickname'),
          avatarUrl: any(named: 'avatarUrl'),
        )).thenAnswer((_) async {});
  });

  group('프로필 수정 네비게이션 (기존 버그 회귀 방지)', () {
    testWidgets('입력완료 → 닉네임 저장 후 프로필로 복귀',
        (tester) async {
      await tester.pumpWidget(_app(_router(), repo));
      await tester.pumpAndSettle();

      await tester.tap(find.text('OPEN_SETUP'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileSetupScreen), findsOneWidget);

      await tester.tap(find.text('입력완료'));
      await tester.pumpAndSettle();

      // 저장은 호출되고
      verify(() => repo.updateProfile(
            nickname: any(named: 'nickname'),
            avatarUrl: any(named: 'avatarUrl'),
          )).called(1);
      expect(find.byType(ProfileSetupScreen), findsNothing);
      expect(find.text('OPEN_SETUP'), findsOneWidget);
    });

    testWidgets('나중에 하기 → 저장 없이 프로필로 복귀', (tester) async {
      await tester.pumpWidget(_app(_router(), repo));
      await tester.pumpAndSettle();

      await tester.tap(find.text('OPEN_SETUP'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('나중에 하기'));
      await tester.pumpAndSettle();

      verifyNever(() => repo.updateProfile(
            nickname: any(named: 'nickname'),
            avatarUrl: any(named: 'avatarUrl'),
          ));
      expect(find.byType(ProfileSetupScreen), findsNothing);
      expect(find.text('OPEN_SETUP'), findsOneWidget);
    });
  });
}
