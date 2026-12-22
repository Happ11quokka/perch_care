import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'routes/chat_routes.dart';

/// 앵박사 대화를 연다. 대화를 닫으면 끝난다.
///
/// [birdIds]는 이야기할 새 한두 마리다. 등록한 새가 없을 때만 비운다.
/// [question]을 주면 새 대화를 열자마자 보낸다. 질문 횟수를 쓰므로 주소에 넣지 않는다.
/// 없으면 그 새들과 마지막으로 나눈 대화를 연다. 기록은 서버가 읽으므로 넘기지 않는다.
///
/// 자리: 사진 결과(#26)는 여기에 더한다.
Future<void> openChat(
  BuildContext context, {
  required List<String> birdIds,
  String? question,
}) {
  return context.pushNamed<void>(
    chatRouteName,
    queryParameters: {'bird': birdIds},
    extra: question,
  );
}
