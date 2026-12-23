import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/models/first_use.dart';
import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/auth_repository.dart';
import 'package:perch_care/src/repositories/notification_repository.dart';
import 'package:perch_care/src/repositories/pet_repository.dart';
import 'package:perch_care/src/router/route_paths.dart';
import 'package:perch_care/src/router/routes/auth_routes.dart';
import 'package:perch_care/src/router/routes/first_use_routes.dart';

class _AuthMock extends Mock implements AuthRepository {}

class _PetMock extends Mock implements PetRepository {}

class _NotificationMock extends Mock implements NotificationRepository {}

/// 비밀번호 → 약관 → 메일 코드 → 가입 → 이름. 필수 약관에 동의하지 않으면 코드를 보내지 않고, 코드가 맞기 전에는 가입되지 않는다.
void main() {
  setUpAll(() => registerFallbackValue(const TermsConsent(marketing: false)));

  testWidgets('메일로 받은 코드가 맞아야 가입된다', (tester) async {
    final auth = _AuthMock();
    final pets = _PetMock();
    when(() => pets.getActivePet(forceRefresh: any(named: 'forceRefresh')))
        .thenAnswer((_) async => null);
    when(() => pets.getMyPets(forceRefresh: any(named: 'forceRefresh')))
        .thenAnswer((_) async => const <Pet>[]);
    final notifications = _NotificationMock();
    when(() => notifications.fetch()).thenAnswer((_) async => []);
    when(() => notifications.subscribe())
        .thenAnswer((_) => const Stream.empty());
    when(() => auth.sendSignupCode(any(), language: any(named: 'language')))
        .thenAnswer((_) async {});
    final signedUp = Completer<LoginAuthenticated>();
    Future<LoginAuthenticated> signUp(String code) => auth.signUpWithEmail(
          email: 'new@example.com',
          password: 'password1',
          code: code,
          consent: any(named: 'consent'),
        );
    when(() => signUp('000000'))
        .thenThrow(WrongCode());
    when(() => signUp('123456'))
        .thenAnswer((_) => signedUp.future);

    final router = GoRouter(
      initialLocation: RoutePaths.signup,
      initialExtra: 'new@example.com',
      routes: [
        ...authRoutes,
        GoRoute(
          path: firstUsePath,
          builder: (_, __) => const Scaffold(body: Text('first-use')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        petRepositoryProvider.overrideWithValue(pets),
        notificationRepositoryProvider.overrideWithValue(notifications),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        locale: const Locale('ko'),
        supportedLocales: const [Locale('ko'), Locale('en'), Locale('zh')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
      ),
    ));
    await tester.pumpAndSettle();

    Future<void> submit() async {
      await tester.ensureVisible(find.text('가입하기').last);
      await tester.tap(find.text('가입하기').last);
      await tester.pumpAndSettle();
    }

    await tester.enterText(find.byType(TextField).at(0), 'password1');
    await tester.enterText(find.byType(TextField).at(1), 'password1');
    final l10n = await AppLocalizations.delegate.load(const Locale('ko'));
    await submit();
    expect(find.text(l10n.terms_consentTitle), findsOneWidget);

    // 필수 가운데 하나라도 빠지면 넘어가지 못한다. 글을 읽고 와도 고른 것은 남는다.
    await tester.tap(find.text(l10n.terms_requiredTerms));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.terms_agreeAndContinue));
    await tester.pumpAndSettle();
    expect(find.text(l10n.terms_consentTitle), findsOneWidget);
    await tester.tap(find.text(l10n.common_view).at(1));
    await tester.pumpAndSettle();
    expect(find.text(l10n.terms_consentTitle), findsNothing);
    router.pop();
    await tester.pumpAndSettle();
    verifyNever(() => auth.sendSignupCode(any(), language: any(named: 'language')));

    await tester.tap(find.text(l10n.terms_requiredPrivacy));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.terms_agreeAndContinue));
    await tester.pumpAndSettle();
    verifyNever(() => auth.sendSignupCode(any(), language: any(named: 'language')));

    await tester.tap(find.text('[필수] 만 14세 이상이에요'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.terms_agreeAndContinue));
    await tester.pumpAndSettle();

    verify(() => auth.sendSignupCode('new@example.com', language: 'ko'))
        .called(1);
    expect(find.text(l10n.signup_confirmEmail), findsOneWidget);
    verifyNever(() => signUp('123456'));

    await tester.enterText(find.byType(TextField).last, '000000');
    await submit();
    expect(find.text(l10n.error_invalidCode), findsOneWidget);
    expect(find.text('first-use'), findsNothing);

    await tester.enterText(find.byType(TextField).last, '123456');
    await submit();
    // 답을 기다리는 동안 나가면 가입된 줄 모르고 로그인 화면에 남는다.
    await tester.binding.handlePopRoute();
    await tester.tap(find.byTooltip(l10n.a11y_goBack));
    await tester.pumpAndSettle();
    expect(find.text(l10n.signup_confirmEmail), findsOneWidget);
    signedUp.complete(LoginAuthenticated(FirstUseStep.nickname));
    await tester.pumpAndSettle();
    expect(find.text('first-use'), findsOneWidget);
    final consent = verify(() => auth.signUpWithEmail(
          email: any(named: 'email'),
          password: any(named: 'password'),
          code: '123456',
          consent: captureAny(named: 'consent'),
        )).captured.single as TermsConsent;
    expect(consent.marketing, isFalse);
  });
}
