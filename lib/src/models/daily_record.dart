/// 일일 건강 기록 모델 (캘린더용)
class DailyRecord {
  final String? id;
  final String petId;
  final DateTime recordedDate;
  final String? notes;
  final String? mood; // 'great', 'good', 'normal', 'bad', 'sick'
  final int? activityLevel; // 1~5
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const DailyRecord({
    this.id,
    required this.petId,
    required this.recordedDate,
    this.notes,
    this.mood,
    this.activityLevel,
    this.createdAt,
    this.updatedAt,
  });

  factory DailyRecord.fromJson(Map<String, dynamic> json) {
    return DailyRecord(
      id: json['id'] as String?,
      petId: json['pet_id'] as String,
      recordedDate: DateTime.parse(json['recorded_date'] as String),
      notes: json['notes'] as String?,
      mood: json['mood'] as String?,
      activityLevel: json['activity_level'] as int?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'pet_id': petId,
      'recorded_date': recordedDate.toIso8601String().split('T').first,
      if (notes != null) 'notes': notes,
      if (mood != null) 'mood': mood,
      if (activityLevel != null) 'activity_level': activityLevel,
      if (updatedAt != null) 'updated_at': updatedAt!.toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'pet_id': petId,
      'recorded_date': recordedDate.toIso8601String().split('T').first,
      if (notes != null) 'notes': notes,
      if (mood != null) 'mood': mood,
      if (activityLevel != null) 'activity_level': activityLevel,
    };
  }

  /// 적은 기운이나 메모가 있는지. 활동량만 있는 날은 아니다.
  bool get hasNote => mood != null || (notes?.trim().isNotEmpty ?? false);

  /// 아직 서버에 없는 [note]까지 넣은 기록.
  ///
  /// 이 기록이 더 나중에 저장된 것이면 비어 있는 항목만 채운다. 서버
  /// `daily_record_service.edit_record`와 같은 규칙이다. 한쪽을 바꾸면 함께 바꾼다.
  DailyRecord withNote(DailyNote note) {
    final saved = updatedAt;
    final isLatest = saved == null || !note.editedAt.isBefore(saved);
    final newMood = note.mood?.value;
    return copyWith(
      mood: isLatest ? newMood ?? mood : mood ?? newMood,
      notes: isLatest ? note.notes ?? notes : notes ?? note.notes,
      updatedAt: isLatest ? note.editedAt : saved,
    );
  }

  DailyRecord copyWith({
    String? id,
    String? petId,
    DateTime? recordedDate,
    String? notes,
    String? mood,
    int? activityLevel,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DailyRecord(
      id: id ?? this.id,
      petId: petId ?? this.petId,
      recordedDate: recordedDate ?? this.recordedDate,
      notes: notes ?? this.notes,
      mood: mood ?? this.mood,
      activityLevel: activityLevel ?? this.activityLevel,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DailyRecord && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => (id ?? '').hashCode;
}

/// 하루 기록에 더할 기운과 메모. null인 항목은 그날 값을 그대로 둔다.
class DailyNote {
  const DailyNote({
    required this.petId,
    required this.date,
    required this.editedAt,
    this.mood,
    this.notes,
  });

  factory DailyNote.fromPayload(
    Map<String, dynamic> payload, {
    required String petId,
    required DateTime date,
  }) =>
      DailyNote(
        petId: petId,
        date: date,
        editedAt: DateTime.parse(payload['edited_at'] as String),
        mood: Mood.fromValue(payload['mood'] as String?),
        notes: payload['notes'] as String?,
      );

  final String petId;

  /// 기기의 현지 날짜.
  final DateTime date;

  /// 입력한 순간. 늦게 보내도 서버가 더 나중 값을 덮지 않게 한다.
  final DateTime editedAt;
  final Mood? mood;
  final String? notes;

  /// `PATCH /pets/{id}/daily-records/by-date/{date}`의 본문.
  Map<String, dynamic> toPayload() => {
        if (mood != null) 'mood': mood!.value,
        if (notes != null) 'notes': notes,
        'edited_at': editedAt.toUtc().toIso8601String(),
      };
}

/// 기운 5단계. [value]는 출시된 앱과 건강 상태 계산도 읽으므로 바꾸지 않는다.
/// 화면의 이름은 앱마다 다르다(예: `sick`은 출시된 앱에서 "아픔", 새 앱에서 "없어요").
enum Mood {
  great('great'),
  good('good'),
  normal('normal'),
  bad('bad'),
  sick('sick');

  final String value;

  const Mood(this.value);

  static Mood? fromValue(String? value) {
    if (value == null) return null;
    return Mood.values.firstWhere(
      (e) => e.value == value,
      orElse: () => Mood.normal,
    );
  }
}
