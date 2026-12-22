import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../../screens/ai_encyclopedia/ai_encyclopedia_screen.dart';
import '../route_helpers.dart';

/// 앵박사 대화. 여는 쪽은 `openChat`을 쓴다 (`chat_navigation.dart`).
const String chatRouteName = 'angbaksa-chat';

/// 앵박사 대화와 지난 대화.
final List<RouteBase> chatRoutes = [
  GoRoute(
    path: 'chat',
    name: chatRouteName,
    parentNavigatorKey: rootNavigatorKey,
    // 자리: 두 마리와 기록 기반 답변 화면(#23)이 이 화면을 대신한다.
    builder: (context, state) {
      final birdIds = state.uri.queryParametersAll['bird'] ?? const [];
      return AIEncyclopediaScreen(
        key: ValueKey(birdIds.join('+')),
        birdIds: birdIds,
        question: state.extra as String?,
      );
    },
  ),
  // 자리: 지난 대화(#24)
];
