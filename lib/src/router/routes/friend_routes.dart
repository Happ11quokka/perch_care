import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../../screens/friends/friend_detail_screen.dart';
import '../../screens/friends/friend_search_screen.dart';
import '../app_tab.dart';
import '../route_helpers.dart';

abstract final class FriendRouteNames {
  static const String find = 'friend-find';
  static const String detail = 'friend-detail';
}

/// 친구 상세의 주소. [friendId]는 친구의 사용자 ID이고 알림의 `actor_id`와 같다.
String friendPath(String friendId) =>
    '${AppTab.profile.path}/friends/${Uri.encodeComponent(friendId)}';

/// 친구. 목록과 받은 요청은 프로필 탭에 있다.
final List<RouteBase> friendRoutes = [
  GoRoute(
    path: 'friends/find',
    name: FriendRouteNames.find,
    parentNavigatorKey: rootNavigatorKey,
    builder: (context, state) => const FriendSearchScreen(),
  ),
  GoRoute(
    path: 'friends/:friendId',
    name: FriendRouteNames.detail,
    parentNavigatorKey: rootNavigatorKey,
    // 상세에서 다른 친구의 알림을 열면 그 친구로 새로 연다.
    builder: (context, state) => FriendDetailScreen(
      key: ValueKey(state.pathParameters['friendId']),
      friendId: state.pathParameters['friendId']!,
    ),
  ),
];
