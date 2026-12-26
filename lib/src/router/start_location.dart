import '../view_models/auth/start_destination.dart';
import 'app_tab.dart';
import 'notification_navigation.dart';
import 'route_paths.dart';
import 'routes/first_use_routes.dart';

/// 스플래시나 로그인이 끝난 뒤 열 위치.
///
/// 그 전에 알림을 눌렀으면 그 화면을 연다. 새를 등록하기 전이면 알림을 버리고 첫 사용
/// 흐름을 먼저 한다.
String startLocation(StartDestination destination) {
  String notifiedOr(String path) =>
      NotificationNavigation.takePendingLocation() ?? path;
  switch (destination) {
    case StartDestination.home:
      return notifiedOr(AppTab.start.path);
    case StartDestination.records:
      return notifiedOr(AppTab.records.path);
    case StartDestination.firstUse:
      NotificationNavigation.takePendingLocation();
      return firstUsePath;
    case StartDestination.reagree:
      // 누른 알림은 동의한 뒤에 연다.
      return firstUsePath;
    case StartDestination.login:
      return RoutePaths.login;
    case StartDestination.intro:
      return RoutePaths.onboarding;
  }
}
