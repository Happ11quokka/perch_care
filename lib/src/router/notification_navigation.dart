import 'package:go_router/go_router.dart';

import 'app_tab.dart';
import 'route_paths.dart';
import 'routes/health_routes.dart';

/// 푸시 알림의 `data`로 열 위치를 정한다. `data['type']`은 서버가 정한 값이다.
///
/// 모르는 종류면 null이고, 앱은 보던 화면(꺼져 있었으면 시작 탭)을 연다.
String? notificationLocation(Map<String, dynamic> data) =>
    switch (data['type']) {
      'daily_reminder' => AppTab.records.path,
      'weekly_insight' => healthSummaryPath,
      _ => null,
    };

/// 알림을 눌렀을 때 화면을 연다.
class NotificationNavigation {
  NotificationNavigation._();

  static String? _pendingLocation;

  /// 스플래시가 끝나기 전이면 위치만 기억하고, 스플래시가 [takePendingLocation]으로
  /// 가져가 연다.
  static void open(GoRouter router, Map<String, dynamic> data) {
    final location = notificationLocation(data);
    if (location == null) return;

    final current = router.routerDelegate.currentConfiguration;
    if (current.isEmpty || current.uri.path == RoutePaths.splash) {
      _pendingLocation = location;
    } else {
      router.go(location);
    }
  }

  static String? takePendingLocation() {
    final location = _pendingLocation;
    _pendingLocation = null;
    return location;
  }
}
