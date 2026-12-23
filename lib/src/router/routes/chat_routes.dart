import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../../models/consultation.dart';
import '../../screens/angbaksa/conversation_screen.dart';
import '../../screens/angbaksa/past_conversations_screen.dart';
import '../app_tab.dart';
import '../route_helpers.dart';

/// 앵박사 대화. 여는 쪽은 `openChat`을 쓴다 (`chat_navigation.dart`).
const String chatRouteName = 'angbaksa-chat';
const String pastChatsRouteName = 'angbaksa-past-chats';

/// 대화를 열 때 주소에 넣지 않는 것.
typedef ChatStart = ({
  String? question,
  bool suggested,
  AttachedPhoto? photo,
  DateTime? day,
});

/// 대화 하나의 주소. 알림의 `conversation_id`로 연다.
String conversationPath(String id) =>
    '${AppTab.angbaksa.path}/chat?conversation=${Uri.encodeQueryComponent(id)}';

/// 앵박사 대화와 지난 대화.
final List<RouteBase> chatRoutes = [
  GoRoute(
    path: 'chat',
    name: chatRouteName,
    parentNavigatorKey: rootNavigatorKey,
    builder: (context, state) {
      final birdIds = state.uri.queryParametersAll['bird'] ?? const [];
      final start = state.extra as ChatStart?;
      final id = state.uri.queryParameters['conversation'];
      return ConversationScreen(
        key: ValueKey(id ?? birdIds.join('+')),
        conversationId: id,
        birdIds: birdIds,
        question: start?.question,
        suggested: start?.suggested ?? false,
        photo: start?.photo,
        day: start?.day,
        startNew: state.uri.queryParameters.containsKey('new'),
      );
    },
  ),
  GoRoute(
    path: 'chats',
    name: pastChatsRouteName,
    parentNavigatorKey: rootNavigatorKey,
    builder: (_, _) => const PastConversationsScreen(),
  ),
];
