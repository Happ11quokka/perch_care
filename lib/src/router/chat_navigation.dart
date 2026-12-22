import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../models/consultation.dart';
import '../services/storage/health_check_storage_service.dart';
import '../theme/durations.dart';
import '../widgets/perch/perch.dart';
import 'routes/chat_routes.dart';

/// 앵박사 대화를 연다. 대화를 닫으면 끝난다.
///
/// [birdIds]는 이야기할 새 한두 마리다. 등록한 새가 없을 때만 비운다.
/// [question]을 주면 새 대화를 열자마자 보낸다. 질문 횟수를 쓰므로 주소에 넣지 않는다.
/// [photo]나 [day]를 주면 새 대화의 입력 칸에 붙여 두고, 보호자가 보낼 때까지 보내지 않는다.
/// 모두 없으면 그 새들과 마지막으로 나눈 대화를 연다. 기록은 서버가 읽으므로 넘기지 않는다.
Future<void> openChat(
  BuildContext context, {
  required List<String> birdIds,
  String? question,
  AttachedPhoto? photo,
  DateTime? day,
}) {
  return context.pushNamed<void>(
    chatRouteName,
    queryParameters: {'bird': birdIds},
    extra: (question: question, photo: photo, day: day),
  );
}

/// [record]를 붙인 대화를 연다. 사진 확인이 결과 없이 끝났으면(null) 붙이지 않고 열고,
/// 붙일 수 없는 예전 결과면 그렇다고 알린다.
Future<void> openChatWithPhoto(
  BuildContext context, {
  required String birdId,
  required HealthCheckRecord? record,
}) {
  final photo =
      record == null ? null : AttachedPhoto.of(record, birdId: birdId);
  final opened = openChat(context, birdIds: [birdId], photo: photo);
  if (record != null && photo == null) {
    PerchToast.show(
      context,
      AppLocalizations.of(context).angbaksa_photoCannotAttach,
      duration: AppDurations.snackBarDisplay,
    );
  }
  return opened;
}
