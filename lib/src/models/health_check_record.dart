/// 건강체크 결과 로컬 저장용 레코드 모델
class HealthCheckRecord {
  final String id;
  final String? petId;
  final String mode; // VisionMode.value (full_body, part_specific, droppings, food)
  final String? imageUrl; // 서버 이미지 상대 경로 (30일 보관)
  final Map<String, dynamic> result;
  final double? confidenceScore;
  final String status; // overall_status
  final DateTime checkedAt;

  const HealthCheckRecord({
    required this.id,
    this.petId,
    required this.mode,
    this.imageUrl,
    required this.result,
    this.confidenceScore,
    required this.status,
    required this.checkedAt,
  });

  factory HealthCheckRecord.fromJson(Map<String, dynamic> json) {
    return HealthCheckRecord(
      id: json['id'] as String,
      petId: json['pet_id'] as String?,
      mode: json['mode'] as String,
      imageUrl: json['image_url'] as String?,
      result: json['result'] as Map<String, dynamic>,
      confidenceScore: (json['confidence_score'] as num?)?.toDouble(),
      status: json['status'] as String? ?? 'normal',
      checkedAt: DateTime.parse(json['checked_at'] as String),
    );
  }

  /// 서버 응답의 한 줄. 저장본과 달리 종류가 `check_type`에 온다.
  factory HealthCheckRecord.fromServerJson(Map<String, dynamic> json) =>
      HealthCheckRecord.fromJson({...json, 'mode': json['check_type']});

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      if (petId != null) 'pet_id': petId,
      'mode': mode,
      if (imageUrl != null) 'image_url': imageUrl,
      'result': result,
      if (confidenceScore != null) 'confidence_score': confidenceScore,
      'status': status,
      'checked_at': checkedAt.toIso8601String(),
    };
  }
}
