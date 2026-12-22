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

  /// 기운과 메모를 각각 마지막으로 적거나 지운 순간. 모르면 null이다.
  final DateTime? moodEditedAt;
  final DateTime? notesEditedAt;

  const DailyRecord({
    this.id,
    required this.petId,
    required this.recordedDate,
    this.notes,
    this.mood,
    this.activityLevel,
    this.createdAt,
    this.updatedAt,
    this.moodEditedAt,
    this.notesEditedAt,
  });

  factory DailyRecord.fromJson(Map<String, dynamic> json) {
    DateTime? time(String key) =>
        json[key] == null ? null : DateTime.parse(json[key] as String);
    return DailyRecord(
      id: json['id'] as String?,
      petId: json['pet_id'] as String,
      recordedDate: DateTime.parse(json['recorded_date'] as String),
      notes: json['notes'] as String?,
      mood: json['mood'] as String?,
      activityLevel: json['activity_level'] as int?,
      createdAt: time('created_at'),
      updatedAt: time('updated_at'),
      moodEditedAt: time('mood_edited_at'),
      notesEditedAt: time('notes_edited_at'),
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
      for (final (key, at) in [
        ('updated_at', updatedAt),
        ('mood_edited_at', moodEditedAt),
        ('notes_edited_at', notesEditedAt),
      ])
        if (at != null) key: at.toUtc().toIso8601String(),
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

  /// [note]까지 넣은 기록. [to]가 null이면 그날의 첫 기록이다.
  factory DailyRecord.adding(DailyNote note, {DailyRecord? to}) =>
      (to ?? DailyRecord(petId: note.petId, recordedDate: note.date))
          .withNote(note);

  /// 아직 서버에 없는 [note]까지 넣은 기록.
  ///
  /// 항목마다 더 나중에 적거나 지운 것이 이긴다. 그 순간을 모르는 항목은 [updatedAt]으로
  /// 보되, 비어 있으면 채운다. 서버 `daily_record_service.edit_record`와 같은 규칙이다.
  /// 한쪽을 바꾸면 함께 바꾼다.
  DailyRecord withNote(DailyNote note) {
    bool wins(DateTime? editedAt, Object? value) {
      final since = editedAt ?? (value == null ? null : updatedAt);
      return since == null || !note.editedAt.isBefore(since);
    }

    final setMood = note.changesMood && wins(moodEditedAt, mood);
    final setNotes = note.changesNotes && wins(notesEditedAt, notes);
    final saved = updatedAt;
    return DailyRecord(
      id: id,
      petId: petId,
      recordedDate: recordedDate,
      notes: setNotes ? note.notes : notes,
      mood: setMood ? note.mood?.value : mood,
      activityLevel: activityLevel,
      createdAt: createdAt,
      updatedAt: saved == null || saved.isBefore(note.editedAt)
          ? note.editedAt
          : saved,
      moodEditedAt: setMood ? note.editedAt : moodEditedAt,
      notesEditedAt: setNotes ? note.editedAt : notesEditedAt,
    );
  }

  /// 지금 값을 만든 저장들. 다른 사본에 [withNote]로 옮길 때 쓴다.
  List<DailyNote> get edits => [
        if (moodEditedAt case final at?)
          DailyNote(
            petId: petId,
            date: recordedDate,
            editedAt: at,
            mood: Mood.fromValue(mood),
            clearMood: mood == null,
          ),
        if (notesEditedAt case final at?)
          DailyNote(
            petId: petId,
            date: recordedDate,
            editedAt: at,
            notes: notes,
            clearNotes: notes == null,
          ),
      ];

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
      moodEditedAt: moodEditedAt,
      notesEditedAt: notesEditedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DailyRecord && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => (id ?? '').hashCode;
}

/// 하루 기록에 더할 기운과 메모. null인 항목은 그날 값을 그대로 둔다. 지우려면
/// [clearMood], [clearNotes]를 준다.
class DailyNote {
  const DailyNote({
    required this.petId,
    required this.date,
    required this.editedAt,
    this.mood,
    this.notes,
    this.clearMood = false,
    this.clearNotes = false,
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
        clearMood: payload.containsKey('mood') && payload['mood'] == null,
        clearNotes: payload.containsKey('notes') && payload['notes'] == null,
      );

  final String petId;

  /// 기기의 현지 날짜.
  final DateTime date;

  /// 입력한 순간. 늦게 보내도 서버가 더 나중 값을 덮지 않게 한다.
  final DateTime editedAt;
  final Mood? mood;
  final String? notes;
  final bool clearMood;
  final bool clearNotes;

  bool get changesMood => mood != null || clearMood;
  bool get changesNotes => notes != null || clearNotes;

  DailyNote at(DateTime editedAt) => DailyNote(
        petId: petId,
        date: date,
        editedAt: editedAt,
        mood: mood,
        notes: notes,
        clearMood: clearMood,
        clearNotes: clearNotes,
      );

  /// `PATCH /pets/{id}/daily-records/by-date/{date}`의 본문.
  Map<String, dynamic> toPayload() => {
        if (changesMood) 'mood': mood?.value,
        if (changesNotes) 'notes': notes,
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
