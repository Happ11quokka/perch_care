import 'package:go_router/go_router.dart';

import '../../screens/hospital/hospital_detail_screen.dart';
import '../../screens/hospital/hospital_search_screen.dart';
import '../app_tab.dart';
import '../route_helpers.dart';

/// 병원 찾기의 전체 경로. 상세는 이 아래에 있다.
final String hospitalSearchPath = '${AppTab.angbaksa.path}/hospitals';

const String hospitalSearchRouteName = 'hospital-search';
const String hospitalDetailRouteName = 'hospital-detail';

/// 병원 찾기. 여는 쪽은 `hospital_navigation.dart`를 쓴다.
///
/// 고른 지역이나 위치는 경로에 넣지 않는다.
final List<RouteBase> hospitalRoutes = [
  GoRoute(
    path: 'hospitals',
    name: hospitalSearchRouteName,
    parentNavigatorKey: rootNavigatorKey,
    builder: (context, state) => HospitalSearchScreen(
      emergency: state.uri.queryParameters['emergency'] == 'true',
    ),
    routes: [
      GoRoute(
        path: ':hospitalId',
        name: hospitalDetailRouteName,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => HospitalDetailScreen(
          hospitalId: state.pathParameters['hospitalId']!,
        ),
      ),
    ],
  ),
];
