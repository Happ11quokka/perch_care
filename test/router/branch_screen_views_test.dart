import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:perch_care/src/router/branch_screen_views.dart';
import 'package:perch_care/src/services/analytics/analytics_service.dart';

void main() {
  final screens = <Object?>[];

  setUp(() {
    screens.clear();
    AnalyticsService.instance.debugOnEvent = (name, parameters) {
      if (name == 'screen_view') screens.add(parameters['screen']);
    };
  });
  tearDown(() => AnalyticsService.instance.debugOnEvent = null);

  Future<GoRouter> pumpTabs(WidgetTester tester) async {
    final observers = [for (var i = 0; i < 3; i++) BranchScreenObserver()];
    final router = GoRouter(
      initialLocation: '/a',
      routes: [
        StatefulShellRoute(
          builder: (_, _, shell) => Scaffold(
            body: shell,
            bottomNavigationBar: Row(children: [
              for (var i = 0; i < 3; i++)
                TextButton(
                  onPressed: () => shell.goBranch(i,
                      initialLocation: i == shell.currentIndex),
                  child: Text('tab$i'),
                ),
            ]),
          ),
          navigatorContainerBuilder: (_, shell, children) => BranchScreenViews(
            currentIndex: shell.currentIndex,
            observers: observers,
            child: IndexedStack(index: shell.currentIndex, children: children),
          ),
          branches: [
            for (final (i, name) in ['a', 'b', 'c'].indexed)
              StatefulShellBranch(observers: [
                observers[i],
              ], routes: [
                GoRoute(
                  path: '/$name',
                  name: name,
                  pageBuilder: (_, state) => NoTransitionPage(
                      name: state.name, child: Text('screen $name')),
                  routes: [
                    GoRoute(
                      path: 'detail',
                      name: '${name}_detail',
                      builder: (_, _) => Text('detail $name'),
                    ),
                  ],
                ),
              ]),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    return router;
  }

  Future<void> tab(WidgetTester tester, int index) async {
    await tester.tap(find.text('tab$index'));
    await tester.pumpAndSettle();
  }

  testWidgets('탭을 처음 열 때도 다시 열 때도 한 번씩 남긴다', (tester) async {
    await pumpTabs(tester);
    expect(screens, ['a']);

    await tab(tester, 1);
    await tab(tester, 2);
    expect(screens, ['a', 'b', 'c']);

    await tab(tester, 0);
    await tab(tester, 1);
    expect(screens, ['a', 'b', 'c', 'a', 'b']);
  });

  testWidgets('지금 탭을 다시 누르면 남기지 않는다', (tester) async {
    await pumpTabs(tester);
    await tab(tester, 0);
    expect(screens, ['a']);
  });

  testWidgets('탭 안의 화면을 열고 닫으면 보이는 화면을 남긴다', (tester) async {
    final router = await pumpTabs(tester);
    router.pushNamed('a_detail');
    await tester.pumpAndSettle();
    router.pop();
    await tester.pumpAndSettle();
    expect(screens, ['a', 'a_detail', 'a']);
  });

  testWidgets('상세가 열려 있는 탭으로 돌아오면 상세를 남긴다', (tester) async {
    final router = await pumpTabs(tester);
    router.pushNamed('a_detail');
    await tester.pumpAndSettle();
    await tab(tester, 1);
    await tab(tester, 0);
    expect(screens, ['a', 'a_detail', 'b', 'a_detail']);
  });

  testWidgets('이미 연 다른 탭의 상세로 바로 가면 탭 화면을 또 남기지 않는다',
      (tester) async {
    final router = await pumpTabs(tester);
    await tab(tester, 1);
    await tab(tester, 0);
    screens.clear();
    router.goNamed('b_detail');
    await tester.pumpAndSettle();
    expect(screens, ['b_detail']);
  });
}
