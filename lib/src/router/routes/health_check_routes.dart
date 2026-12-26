import 'package:go_router/go_router.dart';

import '../../screens/health_check/photo_check_screen.dart';
import '../../screens/visit_summary/visit_summary_screen.dart';
import '../route_helpers.dart';
import '../route_names.dart';
import '../route_paths.dart';

/// 사진 확인. 여는 쪽은 `openPhotoCheck`를 쓴다 (`photo_check_navigation.dart`).
const String photoCheckRouteName = 'photo-check';

/// 사진 확인과 병원 방문 요약.
final List<RouteBase> healthCheckRoutes = [
  GoRoute(
    path: 'photo-check',
    name: photoCheckRouteName,
    parentNavigatorKey: rootNavigatorKey,
    redirect: (context, state) =>
        (state.uri.queryParameters['petId'] ?? '').isEmpty
            ? RoutePaths.records
            : null,
    builder: (context, state) =>
        PhotoCheckScreen(petId: state.uri.queryParameters['petId']!),
  ),
  // 여는 쪽은 `openVisitSummary`를 쓴다 (`visit_summary_navigation.dart`).
  GoRoute(
    path: 'vet-summary',
    name: RouteNames.vetSummary,
    parentNavigatorKey: rootNavigatorKey,
    builder: (context, state) =>
        VisitSummaryScreen(petId: state.uri.queryParameters['petId']),
  ),
];
