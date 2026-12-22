import 'dart:typed_data';

import 'package:go_router/go_router.dart';

import '../../models/ai_health_check.dart';
import '../../screens/health_check/health_check_analyzing_screen.dart';
import '../../screens/health_check/health_check_capture_screen.dart';
import '../../screens/health_check/health_check_history_screen.dart';
import '../../screens/health_check/health_check_main_screen.dart';
import '../../screens/health_check/health_check_result_screen.dart';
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
  GoRoute(
    path: 'health-check',
    name: RouteNames.healthCheck,
    builder: (context, state) => const HealthCheckMainScreen(),
    routes: [
      GoRoute(
        path: 'capture',
        name: RouteNames.healthCheckCapture,
        builder: (context, state) {
          final extra = state.extra;
          final map = extra is Map<String, dynamic> ? extra : null;
          if (map == null || map['mode'] is! VisionMode) {
            return const HealthCheckMainScreen();
          }
          return HealthCheckCaptureScreen(mode: map['mode'] as VisionMode);
        },
      ),
      GoRoute(
        path: 'analyzing',
        name: RouteNames.healthCheckAnalyzing,
        // capture → analyzing: 같은 태스크의 상태 진행이므로 페이드
        pageBuilder: (context, state) {
          final extra = state.extra;
          final map = extra is Map<String, dynamic> ? extra : null;
          if (map == null ||
              map['mode'] is! VisionMode ||
              map['imageBytes'] is! Uint8List ||
              map['fileName'] is! String) {
            return fadePage(context, state, const HealthCheckMainScreen());
          }
          return fadePage(
            context,
            state,
            HealthCheckAnalyzingScreen(
              mode: map['mode'] as VisionMode,
              part: map['part'] as BodyPart?,
              imageBytes: map['imageBytes'] as Uint8List,
              fileName: map['fileName'] as String,
              notes: map['notes'] as String?,
            ),
          );
        },
      ),
      GoRoute(
        path: 'result',
        name: RouteNames.healthCheckResult,
        // analyzing → result: 이 앱의 hero moment. fade + 미세 scale로 극적 reveal
        pageBuilder: (context, state) {
          final extra = state.extra;
          final map = extra is Map<String, dynamic> ? extra : null;
          if (map == null ||
              map['mode'] is! VisionMode ||
              map['result'] is! Map<String, dynamic>) {
            return fadePage(context, state, const HealthCheckMainScreen());
          }
          return fadePage(
            context,
            state,
            HealthCheckResultScreen(
              mode: map['mode'] as VisionMode,
              result: map['result'] as Map<String, dynamic>,
              imageBytes: map['imageBytes'] as Uint8List?,
              imageUrl: map['imageUrl'] as String?,
              isFromHistory: map['isFromHistory'] as bool? ?? false,
              serverId: map['serverId'] as String?,
              serverConfidence: map['serverConfidence'] as double?,
              serverStatus: map['serverStatus'] as String?,
              serverCheckedAt: map['serverCheckedAt'] as String?,
            ),
            withScale: true,
          );
        },
      ),
      GoRoute(
        path: 'history',
        name: RouteNames.healthCheckHistory,
        builder: (context, state) => const HealthCheckHistoryScreen(),
      ),
    ],
  ),
];
