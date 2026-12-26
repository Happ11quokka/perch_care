// 로그인 답을 기다리는 동안 화면을 나갈 수 없다.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/models/first_use.dart';
import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/auth_repository.dart';
import 'package:perch_care/src/repositories/pet_repository.dart';
import 'package:perch_care/src/router/routes/first_use_routes.dart';
import 'package:perch_care/src/screens/login/email_password_screen.dart';

class _Auth extends Mock implements AuthRepository {}

class _Pets extends Mock implements PetRepository {}

void main() {
  testWidgets('뒤로 가기를 눌러도 로그인이 끝나면 다음 화면으로 간다', (tester) async {
    final l10n = lookupAppLocalizations(const Locale('ko'));
    final auth = _Auth();
    final pets = _Pets();
    when(() => pets.getActivePet(forceRefresh: any(named: 'forceRefresh')))
        .thenAnswer((_) async => null);
    when(() => pets.getMyPets(forceRefresh: any(named: 'forceRefresh')))
        .thenAnswer((_) async => const <Pet>[]);
    final answer = Completer<LoginAuthenticated>();
    when(() => auth.signInWithEmail(
          email: any(named: 'email'),
          password: any(named: 'password'),
        )).thenAnswer((_) => answer.future);

    final router = GoRouter(
      initialLocation: '/login/email',
      routes: [
        GoRoute(
          path: '/login',
          builder: (_, _) => const Text('로그인 첫 화면'),
          routes: [
            GoRoute(
              path: 'email',
              builder: (_, _) => const EmailPasswordScreen(email: 'a@b.c'),
            ),
          ],
        ),
        GoRoute(path: firstUsePath, builder: (_, _) => const Text('첫 사용')),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          petRepositoryProvider.overrideWithValue(pets),
        ],
        child: MaterialApp.router(
          locale: const Locale('ko'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'password1');
    await tester.tap(find.text(l10n.login_button));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.tap(find.byTooltip(l10n.a11y_goBack));
    await tester.pumpAndSettle();
    expect(find.byType(EmailPasswordScreen), findsOneWidget);

    answer.complete(LoginAuthenticated(FirstUseStep.nickname));
    await tester.pumpAndSettle();
    expect(find.text('첫 사용'), findsOneWidget);
  });
}
