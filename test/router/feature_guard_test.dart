import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/models/app_feature.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/feature_switch_repository.dart';
import 'package:perch_care/src/router/app_shell.dart';
import 'package:perch_care/src/router/app_tab.dart';
import 'package:perch_care/src/router/feature_guard.dart';
import 'package:perch_care/src/router/route_helpers.dart';
import 'package:perch_care/src/widgets/perch/perch_tab_bar.dart';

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

/// 실제 탭 뼈대. 프로필 탭 안에 스위치로 막는 화면이 있다.
GoRouter _router() => GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: AppTab.profile.path,
  routes: [
    StatefulShellRoute(
      builder: (_, __, shell) => AppShell(navigationShell: shell),
      navigatorContainerBuilder: (_, shell, children) =>
          AnimatedBranchContainer(
            currentIndex: shell.currentIndex,
            children: children,
          ),
      branches: [
        for (final tab in AppTab.values)
          StatefulShellBranch(
            routes: [
              tabRootRoute(
                tab,
                Text('${tab.name} 첫 화면'),
                routes: [
                  if (tab == AppTab.profile)
                    GoRoute(
                      path: 'shelter',
                      parentNavigatorKey: rootNavigatorKey,
                      redirect: featureGuard(AppFeature.shelter),
                      builder: (_, __) => const Text('쉼터'),
                      routes: [
                        GoRoute(
                          path: 'device',
                          parentNavigatorKey: rootNavigatorKey,
                          builder: (_, __) => const Text('기기'),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
      ],
    ),
  ],
);

void main() {
  /// 프로필 탭을 보던 사용자가 [path]를 연다.
  Future<void> open(
    WidgetTester tester,
    String path,
    Set<AppFeature> enabled, {
    bool push = false,
  }) async {
    final router = _router();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          featureSwitchRepositoryProvider.overrideWithValue(
            _FakeRepository(enabled),
          ),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(_currentTab(tester), AppTab.profile);
    if (push) {
      router.push(path);
    } else {
      router.go(path);
    }
    await tester.pumpAndSettle();
  }

  for (final push in [false, true]) {
    for (final path in ['/profile/shelter', '/profile/shelter/device']) {
      testWidgets('꺼진 기능은 시작 탭으로 돌아간다: $path (push: $push)', (tester) async {
        await open(tester, path, {AppFeature.judgmentCard}, push: push);
        expect(find.text('쉼터'), findsNothing);
        expect(find.text('기기'), findsNothing);
        expect(_currentTab(tester), AppTab.start);
        expect(find.text('${AppTab.start.name} 첫 화면').hitTestable(),
            findsOneWidget);
      });
    }
  }

  testWidgets('켜진 기능은 열린다', (tester) async {
    await open(tester, '/profile/shelter/device', {AppFeature.shelter});
    expect(find.text('기기'), findsOneWidget);
  });
}

AppTab _currentTab(WidgetTester tester) =>
    tester.widget<PerchTabBar>(find.byType(PerchTabBar)).current;
