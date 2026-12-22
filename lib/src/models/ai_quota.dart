/// 앵박사 질문과 사진 확인의 월 한도 (`GET /ai/quota`). 한도 숫자는 서버가 정한다.
class AiQuota {
  const AiQuota({
    required this.questions,
    required this.photos,
    required this.resetsAt,
  });

  factory AiQuota.fromJson(Map<String, dynamic> json) => AiQuota(
        questions: MonthlyLimit.fromJson(
          json['ai_encyclopedia'] as Map<String, dynamic>,
        ),
        photos: MonthlyLimit.fromJson(json['vision'] as Map<String, dynamic>),
        resetsAt: DateTime.parse(json['resets_at'] as String).toLocal(),
      );

  final MonthlyLimit questions;
  final MonthlyLimit photos;

  /// 두 한도가 다시 시작되는 때(기기 현지 시각).
  final DateTime resetsAt;
}

class MonthlyLimit {
  const MonthlyLimit({required this.limit, required this.remaining});

  factory MonthlyLimit.fromJson(Map<String, dynamic> json) => MonthlyLimit(
        limit: json['monthly_limit'] as int,
        remaining: json['remaining'] as int,
      );

  final int limit;
  final int remaining;
}
