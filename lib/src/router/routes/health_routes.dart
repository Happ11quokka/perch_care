import 'package:go_router/go_router.dart';

import '../../models/bhi_result.dart';
import '../../screens/bhi/bhi_detail_screen.dart';
import '../../screens/home/home_screen.dart';
import '../../screens/wci/wci_index_screen.dart';
import '../route_names.dart';

/// 개편 전 홈. 건강 점수, 변화 요약, 주간 인사이트가 여기에만 있다. #44가 정리한다.
const String healthSummaryRoute = 'healthSummary';
const String healthSummaryPath = '/records/summary';

/// 건강 상태.
final List<RouteBase> healthRoutes = [
  GoRoute(
    path: 'summary',
    name: healthSummaryRoute,
    builder: (context, state) => const HomeScreen(),
  ),
  GoRoute(
    path: 'wci/index',
    name: RouteNames.wciIndex,
    builder: (context, state) => const WciIndexScreen(),
  ),
  GoRoute(
    path: 'bhi/detail',
    name: RouteNames.bhiDetail,
    builder: (context, state) {
      final extra = state.extra;
      final bhiResult = extra is BhiResult ? extra : null;
      return BhiDetailScreen(bhiResult: bhiResult);
    },
  ),
];
