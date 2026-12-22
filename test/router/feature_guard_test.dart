import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:perch_care/src/models/app_feature.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/feature_switch_repository.dart';
import 'package:perch_care/src/router/feature_guard.dart';
import 'package:perch_care/src/router/route_paths.dart';

class _FakeRepository implements FeatureSwitchRepository {
  _FakeRepository(this.enabled);

  final Set<AppFeature> enabled;

  @override
  final Listenable userChanges = ValueNotifier<String?>('a');

  @override
  Future<Set<AppFeature>> lastKnown() async => enabled;

  @override
  Future<Set<AppFeature>> fetch() async => enabled;
}

void main() {
  Future<void> open(
    WidgetTester tester,
    String path,
    Set<AppFeature> enabled,
  ) async {
    final router = GoRouter(
      initialLocation: RoutePaths.home,
      routes: [
        GoRoute(path: RoutePaths.home, builder: (_, __) => const Text('홈')),
        GoRoute(
          path: '/shelter',
          redirect: featureGuard(AppFeature.shelter),
          builder: (_, __) => const Text('쉼터'),
          routes: [
            GoRoute(path: 'device', builder: (_, __) => const Text('기기')),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        featureSwitchRepositoryProvider
            .overrideWithValue(_FakeRepository(enabled)),
      ],
      child: MaterialApp.router(routerConfig: router),
    ));
    await tester.pumpAndSettle();
    router.go(path);
    await tester.pumpAndSettle();
  }

  testWidgets('꺼진 기능은 화면 주소로 열리지 않는다', (tester) async {
    for (final path in ['/shelter', '/shelter/device']) {
      await open(tester, path, {AppFeature.judgmentCard});
      expect(find.text('홈'), findsOneWidget, reason: path);
    }
  });

  testWidgets('켜진 기능은 열린다', (tester) async {
    await open(tester, '/shelter/device', {AppFeature.shelter});
    expect(find.text('기기'), findsOneWidget);
  });
}
