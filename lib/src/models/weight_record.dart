class WeightRecord {
  final String? id;
  final String petId;
  final DateTime date;
  final double weight; // in grams
  final String? memo;
  final int? recordedHour;   // 0-23, null이면 시간 미기록 (기존 데이터 호환)
  final int? recordedMinute; // 0-59
  final String source; // 'manual'(직접) 또는 'shelter'(쉼터)
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const WeightRecord({
    this.id,
    required this.petId,
    required this.date,
    required this.weight,
    this.memo,
    this.recordedHour,
    this.recordedMinute,
    this.source = 'manual',
    this.createdAt,
    this.updatedAt,
  });

  /// 서버의 측정(`measured_time`)과 하루 대표값, 기기에 저장한 [toJson]을 모두 읽는다.
  factory WeightRecord.fromJson(Map<String, dynamic> json) {
    final time = (json['measured_time'] as String?)?.split(':');
    return WeightRecord(
      id: json['id'] as String?,
      petId: json['pet_id'] as String,
      date: DateTime.parse(json['recorded_date'] as String),
      weight: (json['weight'] as num).toDouble(),
      memo: json['memo'] as String?,
      recordedHour: time != null
          ? int.parse(time[0])
          : json['recorded_hour'] as int?,
      recordedMinute: time != null
          ? int.parse(time[1])
          : json['recorded_minute'] as int?,
      source: json['source'] as String? ?? 'manual',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
    );
  }

  // JSON 직렬화
  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'pet_id': petId,
      'recorded_date': date.toIso8601String().split('T').first,
      'weight': weight,
      if (memo != null) 'memo': memo,
      if (recordedHour != null) 'recorded_hour': recordedHour,
      if (recordedMinute != null) 'recorded_minute': recordedMinute,
      'source': source,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
    };
  }

  /// Insert용 JSON (id 제외)
  Map<String, dynamic> toInsertJson() {
    return {
      'pet_id': petId,
      'recorded_date': date.toIso8601String().split('T').first,
      'weight': weight,
      if (memo != null) 'memo': memo,
      if (recordedHour != null) 'recorded_hour': recordedHour,
      if (recordedMinute != null) 'recorded_minute': recordedMinute,
    };
  }

  // copyWith 메서드
  WeightRecord copyWith({
    String? id,
    String? petId,
    DateTime? date,
    double? weight,
    String? memo,
    int? recordedHour,
    int? recordedMinute,
    String? source,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return WeightRecord(
      id: id ?? this.id,
      petId: petId ?? this.petId,
      date: date ?? this.date,
      weight: weight ?? this.weight,
      memo: memo ?? this.memo,
      recordedHour: recordedHour ?? this.recordedHour,
      recordedMinute: recordedMinute ?? this.recordedMinute,
      source: source ?? this.source,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// 시간이 기록되었는지 여부
  bool get hasTime => recordedHour != null && recordedMinute != null;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WeightRecord &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          date == other.date &&
          weight == other.weight;

  @override
  int get hashCode => id.hashCode ^ date.hashCode ^ weight.hashCode;
}
