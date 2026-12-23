// 쓰던 중에 로그인이 풀려도 급할 때 병원을 찾을 수 있다. 실제 라우터로 본다.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/models/hospital.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/hospital_repository.dart';
import 'package:perch_care/src/repositories/location_repository.dart';
import 'package:perch_care/src/repositories/session_repository.dart';
import 'package:perch_care/src/router/app_router.dart';
import 'package:perch_care/src/router/session_watcher.dart';
import 'package:perch_care/src/screens/login/login_screen.dart';
import 'package:perch_care/src/services/api/token_service.dart';

class _Session implements SessionRepository {
  @override
  final ValueNotifier<bool> expired = ValueNotifier(true);
  @override
  String? owner = 'a';
  @override
  Future<void> stopNotifications() async {}
}

class _Hospitals extends Mock implements HospitalRepository {}

class _Location extends Mock implements LocationRepository {}

void main() {
  final l10n = lookupAppLocalizations(const Locale('ko'));
  late _Hospitals hospitals;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    await TokenService.instance.init();
    hospitals = _Hospitals();
    when(() => hospitals.fetchAll()).thenThrow(Exception('login needed'));
    when(() => hospitals.prepareForOffline()).thenAnswer((_) async {});
  });

  Future<void> open(WidgetTester tester, HospitalDirectory? saved) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 1400);
    addTearDown(tester.view.reset);
    when(() => hospitals.lastKnown()).thenAnswer((_) async => saved);
    final location = _Location();
    when(location.isAllowed).thenAnswer((_) async => false);
    final router = AppRouter.router..go('/angbaksa/hospitals?emergency=true');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          hospitalRepositoryProvider.overrideWithValue(hospitals),
          locationRepositoryProvider.overrideWithValue(location),
          sessionRepositoryProvider.overrideWithValue(_Session()),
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
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
  }

  testWidgets('저장된 목록과 상세를 받은 때와 함께 보이고, 신고할 때만 로그인을 요구한다', (tester) async {
    final receivedAt = DateTime.now().subtract(const Duration(days: 2));
    await open(
      tester,
      HospitalDirectory(
        hospitals: const [
          Hospital(
            id: 'phone',
            name: '24시 새 병원',
            region: HospitalRegion.seoul,
            phone: '02-000-0000',
          ),
        ],
        receivedAt: receivedAt,
      ),
    );
    expect(find.text('24시 새 병원'), findsOneWidget);
    expect(find.textContaining('${receivedAt.day}'), findsWidgets);

    await tester.tap(find.text('24시 새 병원'));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(find.text(l10n.hospital_callAction), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);

    await tester.tap(find.text(l10n.hospital_report));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(LoginScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('저장된 목록이 없으면 로그인을 안내한다', (tester) async {
    await open(tester, null);
    expect(find.text(l10n.login_sessionExpired), findsOneWidget);
    await tester.tap(find.text(l10n.login_button));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(LoginScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}
