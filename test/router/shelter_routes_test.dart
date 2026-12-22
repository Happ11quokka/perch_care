import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/models/app_feature.dart';
import 'package:perch_care/src/models/shelter.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/feature_switch_repository.dart';
import 'package:perch_care/src/repositories/shelter_repository.dart';
import 'package:perch_care/src/router/app_tab.dart';
import 'package:perch_care/src/router/route_helpers.dart';
import 'package:perch_care/src/router/routes/shelter_routes.dart';
import 'package:perch_care/src/screens/shelter/my_shelters_section.dart';
import 'package:perch_care/src/screens/shelter/shelter_intro_screen.dart';
import 'package:perch_care/src/services/shelter/shelter_link.dart';

class _Switches implements FeatureSwitchRepository {
  _Switches(this.enabled);

  final Set<AppFeature> enabled;

  @override
  final Listenable userChanges = ValueNotifier<String?>('a');
  @override
  Future<Set<AppFeature>> lastKnown() async => enabled;
  @override
  Future<Set<AppFeature>> fetch() async => enabled;
}

class _NoShelters implements ShelterRepository {
  @override
  Future<List<Shelter>> getMine() async => const [];
  @override
  Future<Shelter> register(NearbyShelter device) => throw UnimplementedError();
  @override
  Future<Shelter> setBirds(String shelterId, List<String> petIds) =>
      throw UnimplementedError();
}

void main() {
  Future<GoRouter> open(WidgetTester tester, Set<AppFeature> enabled) async {
    final router = GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: AppTab.profile.path,
      routes: [
        GoRoute(
          path: AppTab.start.path,
          builder: (_, _) => const Text('시작 탭'),
        ),
        GoRoute(
          path: AppTab.profile.path,
          builder: (_, _) => const Scaffold(body: MySheltersSection()),
          routes: shelterRoutes,
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          featureSwitchRepositoryProvider
              .overrideWithValue(_Switches(enabled)),
          shelterRepositoryProvider.overrideWithValue(_NoShelters()),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('ko'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('스위치가 꺼지면 프로필에 없고 쉼터의 모든 주소가 시작 탭으로 간다', (tester) async {
    final router = await open(tester, {});
    expect(find.text('내 기기'), findsNothing);
    expect(find.text('Lopi 쉼터 연결'), findsNothing);
    for (final path in ['', '/connect', '/device/s1']) {
      router.go('${AppTab.profile.path}/shelter$path');
      await tester.pumpAndSettle();
      expect(find.text('시작 탭'), findsOneWidget, reason: path);
    }
  });

  testWidgets('켜지면 프로필에서 소개를 거쳐 연결로 간다', (tester) async {
    await open(tester, {AppFeature.shelter});
    await tester.tap(find.text('Lopi 쉼터 연결'));
    await tester.pumpAndSettle();
    expect(find.byType(ShelterIntroScreen), findsOneWidget);
    await tester.tap(find.text('이미 있어요 · 연결하기'));
    // 허브 불이 계속 깜박여 멈출 때까지 기다릴 수 없다.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('불이 깜박여요'), findsOneWidget);
    expect(find.text('1/6'), findsOneWidget);
  });
}
