import '../models/answer_report.dart';
import '../services/api/api_client.dart';

/// 오늘은 AI의 글을 더 신고할 수 없다.
class AnswerReportLimitReached implements Exception {}

abstract class AnswerReportRepository {
  /// AI가 만든 글을 운영자에게 신고한다. 같은 글을 다시 신고하면 앞의 신고를 고친다.
  /// 하루 한도를 넘으면 [AnswerReportLimitReached].
  Future<void> report(
    ReportedAnswer target, {
    required AnswerReportKind kind,
    String? detail,
  });
}

class AnswerReportRepositoryImpl implements AnswerReportRepository {
  // 스플래시가 ApiClient를 다시 만들기 때문에 호출할 때 가져온다.
  ApiClient get _api => ApiClient.instance;

  @override
  Future<void> report(
    ReportedAnswer target, {
    required AnswerReportKind kind,
    String? detail,
  }) async {
    try {
      await _api.post(
        '/answer-reports',
        body: {
          'answer_id': ?target.answerId,
          'photo_check_id': ?target.photoCheckId,
          'kind': kind.code,
          'detail': ?detail,
        },
      );
    } on ApiException catch (e) {
      if (e.statusCode == 429) throw AnswerReportLimitReached();
      rethrow;
    }
  }
}
