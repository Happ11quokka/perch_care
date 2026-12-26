import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../screens/debug/component_gallery_screen.dart';
import '../screens/splash/splash_screen.dart';
import '../services/analytics/analytics_service.dart';
import '../services/api/token_service.dart';
import 'app_shell.dart';
import 'app_tab.dart';
import 'branch_screen_views.dart';
import 'route_helpers.dart';
import 'route_names.dart';
import 'route_paths.dart';
import 'routes/angbaksa_tab.dart';
import 'routes/auth_routes.dart';
import 'routes/first_use_routes.dart';
import 'routes/profile_tab.dart';
import 'routes/records_tab.dart';
import 'session_watcher.dart';

/// 앱의 라우터 설정
class AppRouter {
  AppRouter._();

  /// 브랜치 순서는 [AppTab]과 같다.
  static final _branchObservers = [
    for (final _ in AppTab.values) BranchScreenObserver(),
  ];

  static final GoRouter router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: RoutePaths.splash,
    debugLogDiagnostics: kDebugMode,
    observers: [
      OpenPopups(),
      ...AnalyticsService.instance.navigatorObservers,
    ],
    redirect: (context, state) {
      final currentPath = state.uri.path;
      final isPublicRoute = isPublicPath(currentPath);

      // 스플래시는 항상 접근 가능 (초기 진입점)
      if (currentPath == RoutePaths.splash) return null;

      // 부품 견본은 로그인·초기화 없이 연다
      if (kDebugMode && currentPath == RoutePaths.componentGallery) return null;

      // TokenService가 초기화되지 않았으면 스플래시로 리다이렉트
      if (!TokenService.instance.isInitialized) {
        return RoutePaths.splash;
      }

      final isLoggedIn = TokenService.instance.isLoggedIn;

      // 비로그인 사용자가 보호된 라우트에 접근 시 로그인으로 리다이렉트
      if (!isLoggedIn && !isPublicRoute) {
        return RoutePaths.login;
      }

      // 로그인된 사용자가 인증 화면에 접근 시 시작 탭으로 리다이렉트
      if (isLoggedIn && (currentPath == RoutePaths.login ||
          currentPath == RoutePaths.signup ||
          currentPath == RoutePaths.emailLogin ||
          currentPath == RoutePaths.emailPassword ||
          currentPath == RoutePaths.onboarding)) {
        return AppTab.start.path;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: RoutePaths.splash,
        name: RouteNames.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      ...authRoutes,
      ...firstUseRoutes,
      // 브랜치 순서는 AppTab과 같다. 화면은 routes/의 분야별 파일에 더한다.
      StatefulShellRoute(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        navigatorContainerBuilder: (context, navigationShell, children) =>
            BranchScreenViews(
          currentIndex: navigationShell.currentIndex,
          observers: _branchObservers,
          child: AnimatedBranchContainer(
            currentIndex: navigationShell.currentIndex,
            children: children,
          ),
        ),
        branches: [
          StatefulShellBranch(
            observers: [_branchObservers[0]],
            routes: [angbaksaTabRoute],
          ),
          StatefulShellBranch(
            observers: [_branchObservers[1]],
            routes: [recordsTabRoute],
          ),
          StatefulShellBranch(
            observers: [_branchObservers[2]],
            routes: [profileTabRoute],
          ),
        ],
      ),
      if (kDebugMode)
        GoRoute(
          path: RoutePaths.componentGallery,
          name: RouteNames.componentGallery,
          builder: (context, state) => const ComponentGalleryScreen(),
        ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text('Page not found: ${state.uri.path}'),
      ),
    ),
  );
}
