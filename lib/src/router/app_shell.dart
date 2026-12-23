import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/durations.dart';
import '../widgets/perch/perch_tab_bar.dart';
import '../widgets/today_watcher.dart';
import 'app_tab.dart';
import 'session_watcher.dart';

/// 하단 탭바와 탭 화면을 담는 틀.
///
/// 시스템 뒤로 가기: 탭 안의 화면을 먼저 닫고, 다른 탭의 첫 화면이면 시작 탭으로
/// 가고, 시작 탭의 첫 화면이면 앱을 나간다.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final leavesApp =
        navigationShell.currentIndex == AppTab.start.index &&
        !_hasPageAboveTabRoot(context);

    return PopScope(
      canPop: leavesApp,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) navigationShell.goBranch(AppTab.start.index);
      },
      // 탭 안의 Navigator는 닫을 화면이 없으면 "뒤로 가기를 처리하지 않음"을
      // 안드로이드에 알린다. 그대로 두면 다른 탭에서 뒤로 갈 때 시작 탭으로 가지
      // 않고 앱이 닫히므로, 셸이 처리한다고 바꿔 알린다.
      child: NotificationListener<NavigationNotification>(
        onNotification: (notification) {
          if (leavesApp || notification.canHandlePop) return false;
          const NavigationNotification(canHandlePop: true).dispatch(context);
          return true;
        },
        child: Scaffold(
          body: TodayWatcher(child: NewForEachPerson(child: navigationShell)),
          bottomNavigationBar: PerchTabBar(
            current: AppTab.values[navigationShell.currentIndex],
            onSelected: (tab) => navigationShell.goBranch(
              tab.index,
              initialLocation: tab.index == navigationShell.currentIndex,
            ),
          ),
        ),
      ),
    );
  }

  bool _hasPageAboveTabRoot(BuildContext context) {
    final matches = GoRouter.of(
      context,
    ).routerDelegate.currentConfiguration.matches;
    return matches.whereType<ShellRouteMatch>().any(
      (m) => m.matches.length > 1,
    );
  }
}

/// StatefulShellRoute의 브랜치(탭) 컨테이너.
///
/// IndexedStack처럼 모든 브랜치의 상태를 유지하되, 탭 전환 시 0ms 하드컷 대신
/// [AnimatedOpacity] 크로스페이드로 전환한다. 비활성 브랜치는 [IgnorePointer]로
/// 입력을 막고 [TickerMode]로 애니메이션을 멈춰 IndexedStack과 동일하게 동작한다.
/// reduced-motion 설정 시 전환 시간이 0이 되어 즉시 교체된다.
class AnimatedBranchContainer extends StatelessWidget {
  const AnimatedBranchContainer({
    super.key,
    required this.currentIndex,
    required this.children,
  });

  final int currentIndex;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        for (int i = 0; i < children.length; i++)
          _branch(context, i, children[i]),
      ],
    );
  }

  Widget _branch(BuildContext context, int index, Widget navigator) {
    final bool active = index == currentIndex;
    return AnimatedOpacity(
      opacity: active ? 1 : 0,
      duration: AppDurations.of(context, AppDurations.branchCrossfade),
      curve: AppCurves.enter,
      child: IgnorePointer(
        ignoring: !active,
        child: TickerMode(enabled: active, child: navigator),
      ),
    );
  }
}
