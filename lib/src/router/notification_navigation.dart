import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../services/api/token_service.dart';
import '../widgets/perch/perch_bottom_sheet.dart' show openKeptSheets;
import 'app_tab.dart';
import 'route_paths.dart';
import 'routes/auth_routes.dart';
import 'routes/chat_routes.dart';
import 'routes/friend_routes.dart';
import 'routes/graph_routes.dart';
import 'routes/shelter_routes.dart';

/// 알림의 `data`로 열 위치를 정한다. 푸시와 알림함이 함께 쓴다.
///
/// 새 종류는 여기에 한 줄을 더한다. 필요한 값이 `data`에 없으면 null을 돌려준다.
/// 알림을 만든 뒤 대상이 지워졌을 수 있으므로, 여는 화면은 대상이 없을 때를 다룬다.
///
/// 모르는 종류면 null이고, 앱은 보던 화면(꺼져 있었으면 시작 탭)에 머문다.
String? notificationLocation(Map<String, dynamic> data) =>
    switch (data['type']) {
      // 'reminder'와 'insight'는 data가 저장되기 전 알림의 종류다.
      'daily_reminder' || 'reminder' => AppTab.records.path,
      'weekly_insight' || 'insight' => birdGraphPath(
          switch (data['pet_id']) {
            final String id when id.isNotEmpty => id,
            _ => null,
          },
        ),
      // 받은 요청은 프로필의 친구 묶음에 있다.
      'friend_request' => AppTab.profile.path,
      'friend_accepted' ||
      'friend_poke' ||
      'friend_cheer' ||
      'together_request' ||
      'together_started' when data['actor_id'] is String =>
        friendPath(data['actor_id'] as String),
      'answer_arrived' when data['conversation_id'] is String =>
        conversationPath(data['conversation_id'] as String),
      // 꺼진 기능이면 라우터가 시작 탭으로 돌려보낸다.
      'shelter_question' => _shelter(data, shelterReadingsPath),
      'shelter_battery' => _shelter(data, shelterDevicePath),
      _ => null,
    };

String? _shelter(Map<String, dynamic> data, String Function(String) path) =>
    switch (data['shelter_id']) {
      final String id when id.isNotEmpty => path(id),
      _ => null,
    };

/// 푸시나 알림함의 알림을 눌렀을 때 화면을 연다.
class NotificationNavigation {
  NotificationNavigation._();

  static String? _pendingLocation;
  static String? _pendingFor;
  static VoidCallback? _afterSheet;

  /// 로그인한 뒤에 열 알림이 있다.
  static bool get hasPending => _pendingLocation != null;

  /// 스플래시가 끝나기 전이거나 로그인 전이면 위치만 기억한다. 스플래시나 로그인이
  /// 끝날 때 [takePendingLocation]으로 가져가 연다.
  static void open(GoRouter router, Map<String, dynamic> data) {
    final location = notificationLocation(data);
    if (location == null) return;

    final current = router.routerDelegate.currentConfiguration;
    final starting = current.isEmpty || current.uri.path == RoutePaths.splash;
    if (!starting && TokenService.instance.isLoggedIn) {
      // 시트와 창은 탭 위에 남아 새 화면을 덮는다. 적던 시트는 사용자가 닫을 때까지 둔다.
      // 탭을 덮는 화면 위의 시트는 그 화면과 함께 사라지므로 닫은 뒤에 옮긴다.
      if (openKeptSheets.value > 0 &&
          current.matches.last is! ShellRouteMatch) {
        _openAfterSheet(router, data);
        return;
      }
      if (openKeptSheets.value == 0) {
        router.routerDelegate.navigatorKey.currentState
            ?.popUntil((route) => route is! PopupRoute);
      }
      router.go(location);
      return;
    }
    _pendingLocation = location;
    _pendingFor = TokenService.instance.ownerId;
    // 쓰던 중에 로그인이 풀렸으면 라우터가 로그인 화면으로 보낸다. 이미 로그인·가입
    // 화면이면 입력하던 것을 잃지 않게 그대로 둔다.
    // `current.uri`는 위에 덮인 화면을 세지 않는다.
    if (!starting && !isPublicPath(current.last.matchedLocation)) {
      router.go(location);
    }
  }

  /// 여러 번 누르면 마지막 것만 연다.
  static void _openAfterSheet(GoRouter router, Map<String, dynamic> data) {
    if (_afterSheet case final earlier?) openKeptSheets.removeListener(earlier);
    void whenClosed() {
      if (openKeptSheets.value > 0) return;
      openKeptSheets.removeListener(whenClosed);
      _afterSheet = null;
      open(router, data);
    }

    _afterSheet = whenClosed;
    openKeptSheets.addListener(whenClosed);
  }

  /// 앞 사람의 알림이면 열지 않는다.
  static String? takePendingLocation() {
    final location = _pendingLocation;
    final theirs =
        _pendingFor != null && _pendingFor != TokenService.instance.userId;
    _pendingLocation = null;
    _pendingFor = null;
    return theirs ? null : location;
  }
}
