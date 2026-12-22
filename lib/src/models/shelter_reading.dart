/// 쉼터가 잰 값 하나.
class ShelterReading {
  const ShelterReading({
    required this.id,
    required this.shelterId,
    required this.date,
    required this.hour,
    required this.minute,
    required this.weight,
    this.petId,
    this.excluded = false,
  });

  factory ShelterReading.fromJson(Map<String, dynamic> json) {
    final time = (json['measured_time'] as String).split(':');
    return ShelterReading(
      id: json['id'] as String,
      shelterId: json['shelter_id'] as String,
      date: DateTime.parse(json['recorded_date'] as String),
      hour: int.parse(time[0]),
      minute: int.parse(time[1]),
      weight: (json['weight'] as num).toDouble(),
      petId: json['pet_id'] as String?,
      excluded: json['excluded'] as bool? ?? false,
    );
  }

  final String id;
  final String shelterId;

  /// 날짜와 시각은 쉼터가 있는 곳 기준이다.
  final DateTime date;
  final int hour;
  final int minute;
  final double weight;

  /// null이면 어느 새인지 아직 모르거나, [excluded]면 어느 새도 아니라고 했다.
  final String? petId;

  /// 보호자가 뺐다. 기록에 들어가지 않고, 다시 넣을 수 있다.
  final bool excluded;
}

/// 어느 새인지 물어볼 측정 묶음.
///
/// 새가 온종일 드나들어도 하나씩 묻지 않도록 서버가 같은 날 비슷한 무게끼리 묶는다.
class ShelterQuestion {
  const ShelterQuestion({
    required this.shelterId,
    required this.date,
    required this.readings,
    required this.birds,
  });

  factory ShelterQuestion.fromJson(Map<String, dynamic> json) =>
      ShelterQuestion(
        shelterId: json['shelter_id'] as String,
        date: DateTime.parse(json['recorded_date'] as String),
        readings: [
          for (final r
              in (json['readings'] as List).cast<Map<String, dynamic>>())
            ShelterReading.fromJson({
              ...r,
              'shelter_id': json['shelter_id'],
              'recorded_date': json['recorded_date'],
            }),
        ],
        birds: [
          for (final b in (json['birds'] as List).cast<Map<String, dynamic>>())
            (
              petId: b['pet_id'] as String,
              recentWeight: (b['recent_weight'] as num?)?.toDouble(),
            ),
        ],
      );

  final String shelterId;
  final DateTime date;

  /// 잰 순서. 비어 있지 않다.
  final List<ShelterReading> readings;

  /// 쉼터를 쓰는 새. 최근 체중을 모르면 `recentWeight`가 null이다.
  final List<({String petId, double? recentWeight})> birds;
}
