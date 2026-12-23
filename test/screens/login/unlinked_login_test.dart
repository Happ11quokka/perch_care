// 계정에서 지워진 소셜 로그인으로 들어오면 이메일 로그인을 안내한다.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/auth_repository.dart';
import 'package:perch_care/src/router/route_names.dart';
import 'package:perch_care/src/screens/login/login_screen.dart';

class _Auth extends Mock implements AuthRepository {}

void main() {
  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('이메일 입력 화면으로 이어진다 ($locale)', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final l10n = lookupAppLocalizations(locale);
      final auth = _Auth();
      when(auth.loginWithGoogle).thenAnswer(
        (_) async => LoginAccountExists(email: '', methods: const []),
      );
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const LoginScreen()),
          GoRoute(
            path: '/email',
            name: RouteNames.emailLogin,
            builder: (_, _) => const Text('이메일 입력'),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(auth)],
          child: MaterialApp.router(
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text(l10n.login_google));
      await tester.tap(find.text(l10n.login_google));
      await tester.pumpAndSettle();
      expect(find.text(l10n.account_unlinked), findsOneWidget);
      expect(find.text(l10n.account_createPassword), findsNothing);

      await tester.tap(find.text(l10n.login_continueEmail).last);
      await tester.pumpAndSettle();
      expect(find.text('이메일 입력'), findsOneWidget);
    });
  }
}
