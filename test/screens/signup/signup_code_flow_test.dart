import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/auth_repository.dart';
import 'package:perch_care/src/repositories/notification_repository.dart';
import 'package:perch_care/src/repositories/pet_repository.dart';
import 'package:perch_care/src/router/route_names.dart';
import 'package:perch_care/src/router/route_paths.dart';
import 'package:perch_care/src/router/routes/auth_routes.dart';
import 'package:perch_care/src/services/api/api_client.dart';

class _AuthMock extends Mock implements AuthRepository {}

class _PetMock extends Mock implements PetRepository {}

class _NotificationMock extends Mock implements NotificationRepository {}

/// 비밀번호·약관 → 메일 코드 → 가입 → 첫 설정. 코드가 맞기 전에는 가입되지 않는다.
void main() {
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
    Future<void> signUp(String code) => auth.signUpWithEmail(
          email: 'new@example.com',
          password: 'password1',
          code: code,
        );
    when(() => signUp('000000'))
        .thenThrow(ApiException(statusCode: 400, message: 'invalid'));
    when(() => signUp('123456')).thenAnswer((_) async {});

    final router = GoRouter(
      initialLocation: RoutePaths.signup,
      initialExtra: 'new@example.com',
      routes: [
        ...authRoutes,
        GoRoute(
          path: '/setup-placeholder',
          name: RouteNames.profileSetup,
          builder: (_, __) => const Scaffold(body: Text('setup')),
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
    for (final item in [l10n.terms_requiredTerms, l10n.terms_requiredPrivacy]) {
      await tester.ensureVisible(find.text(item));
      await tester.tap(find.text(item));
      await tester.pumpAndSettle();
    }
    await submit();

    verify(() => auth.sendSignupCode('new@example.com', language: 'ko'))
        .called(1);
    expect(find.text(l10n.signup_confirmEmail), findsOneWidget);
    verifyNever(() => signUp('123456'));

    await tester.enterText(find.byType(TextField).last, '000000');
    await submit();
    expect(find.text(l10n.error_invalidCode), findsOneWidget);
    expect(find.text('setup'), findsNothing);

    await tester.enterText(find.byType(TextField).last, '123456');
    await submit();
    expect(find.text('setup'), findsOneWidget);
  });
}
