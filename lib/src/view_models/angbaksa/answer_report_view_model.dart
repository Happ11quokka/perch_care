import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/answer_report.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/answer_report_repository.dart';

enum AnswerReportOutcome { sent, dailyLimit, failed }

final answerReportViewModelProvider =
    AutoDisposeNotifierProvider<AnswerReportViewModel, bool>(
  AnswerReportViewModel.new,
);

/// AI의 글 신고. 상태는 보내는 중인지다.
class AnswerReportViewModel extends AutoDisposeNotifier<bool> {
  @override
  bool build() => false;

  Future<AnswerReportOutcome> send(
    ReportedAnswer target, {
    required AnswerReportKind kind,
    String? detail,
  }) async {
    // 보내는 동안 시트를 닫아도 끝까지 보낸다.
    final link = ref.keepAlive();
    state = true;
    try {
      await ref
          .read(answerReportRepositoryProvider)
          .report(target, kind: kind, detail: detail);
      return AnswerReportOutcome.sent;
    } on AnswerReportLimitReached {
      return AnswerReportOutcome.dailyLimit;
    } catch (_) {
      return AnswerReportOutcome.failed;
    } finally {
      state = false;
      link.close();
    }
  }
}
