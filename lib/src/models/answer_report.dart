/// 신고하는 까닭. 서버 `AnswerReportKind`와 같다.
enum AnswerReportKind {
  harmful('harmful'),
  offensive('offensive'),
  wrong('wrong'),
  other('other');

  const AnswerReportKind(this.code);

  final String code;
}

/// 신고하는 AI의 글: 앵박사의 답이나 사진 확인 결과.
class ReportedAnswer {
  const ReportedAnswer.answer(String this.answerId) : photoCheckId = null;
  const ReportedAnswer.photoCheck(String this.photoCheckId) : answerId = null;

  final String? answerId;
  final String? photoCheckId;
}
