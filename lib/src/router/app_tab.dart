import 'route_names.dart';
import 'route_paths.dart';

/// 하단 탭. 순서가 탭바와 셸 브랜치의 순서다.
enum AppTab {
  angbaksa(RouteNames.angbaksa, RoutePaths.angbaksa),
  records(RouteNames.records, RoutePaths.records),
  profile(RouteNames.profile, RoutePaths.profile);

  const AppTab(this.routeName, this.path);

  final String routeName;
  final String path;

  /// 앱을 열거나 로그인하면 처음 보이는 탭.
  static const AppTab start = angbaksa;
}
