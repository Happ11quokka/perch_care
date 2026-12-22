import 'package:go_router/go_router.dart';

import '../../models/bhi_result.dart';
import '../../screens/bhi/bhi_detail_screen.dart';
import '../../screens/wci/wci_index_screen.dart';
import '../route_names.dart';

/// 건강 상태.
final List<RouteBase> healthRoutes = [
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
