import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/durations.dart';
import 'app_tab.dart';

/// 앱 전체 Navigator. 라우트의 `parentNavigatorKey`로 주면 하단 탭바까지 덮는다.
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);

/// 탭의 첫 화면. 탭 전환은 [AppShell]이 그리므로 페이지 전환은 없다.
GoRoute tabRootRoute(
  AppTab tab,
  Widget screen, {
  required List<RouteBase> routes,
}) {
  return GoRoute(
    path: tab.path,
    name: tab.routeName,
    pageBuilder: (context, state) => NoTransitionPage(name: state.name, child: screen),
    routes: routes,
  );
}

/// 페이드(+선택적 미세 스케일) 화면 전환 페이지.
/// reduced-motion 설정 시 전환 시간 자체를 0으로 만들어 즉시 표시한다
/// (transitionsBuilder에서 child만 즉시 반환하면 duration 동안 프레임이 얼어붙음).
CustomTransitionPage<void> fadePage(
  BuildContext context,
  GoRouterState state,
  Widget child, {
  bool withScale = false,
}) {
  final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
  return CustomTransitionPage<void>(
    key: state.pageKey,
    name: state.name,
    transitionDuration: reduce ? Duration.zero : AppDurations.pageFade,
    reverseTransitionDuration: reduce
        ? Duration.zero
        : AppDurations.pageFadeExit,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (reduce) {
        return child;
      }
      final curved = CurvedAnimation(
        parent: animation,
        curve: AppCurves.enter,
        reverseCurve: AppCurves.exit,
      );
      if (!withScale) {
        return FadeTransition(opacity: curved, child: child);
      }
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}
