import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'routes/chat_routes.dart';

/// 앵박사 대화를 연다. 대화를 닫으면 끝난다.
///
/// [birdIds]는 이야기할 새 한두 마리다. 등록한 새가 없을 때만 비운다.
/// [question]을 주면 새 대화를 열자마자 보낸다. 질문 횟수를 쓰므로 주소에 넣지 않는다.
/// 없으면 그 새들과 마지막으로 나눈 대화를, [startNew]면 새 대화를 연다. 기록은 서버가 읽으므로
/// 넘기지 않는다.
///
/// 자리: 사진 결과(#26)는 여기에 더한다.
Future<void> openChat(
  BuildContext context, {
  required List<String> birdIds,
  String? question,
  bool startNew = false,
}) {
  return context.pushNamed<void>(
    chatRouteName,
    queryParameters: {
      'bird': birdIds,
      if (startNew) 'new': '1',
    },
    extra: question,
  );
}

/// 지난 대화 하나를 연다.
Future<void> openConversation(BuildContext context, String id) =>
    context.pushNamed<void>(chatRouteName, queryParameters: {'conversation': id});

/// 지난 대화 목록을 연다.
Future<void> openPastChats(BuildContext context) =>
    context.pushNamed<void>(pastChatsRouteName);

/// 대화를 닫고 지난 대화 목록을 연다. 뒤로 가면 앵박사 첫 화면이다.
/// 위에 쌓으면 대화와 목록이 끝없이 겹친다.
void leaveChatForPastChats(BuildContext context) =>
    context.goNamed(pastChatsRouteName);
