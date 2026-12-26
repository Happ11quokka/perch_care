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

  /// 이만큼 안에서 비슷하면 그 새일 수 있다. 서버 `shelter_bird_guess.SAME_BIRD`와 같은
  /// 값이다. 한쪽을 바꾸면 함께 바꾼다.
  static const _sameBird = 0.10;

  /// 평소와 달라서 묻는 것이면 비교해 보여 줄 새. 보고 있는 새([viewing])가 먼저다.
  ///
  /// 비교할 체중이 없으면 null이다. 비슷한 새가 있으면 달라서 묻는 것이 아니므로 역시
  /// null이다.
  ({String petId, double weight})? unlike(String? viewing) {
    if (_known.any(_couldBe)) return null;
    return _known.where((bird) => bird.petId == viewing).firstOrNull ??
        _known.firstOrNull;
  }

  /// 평소 체중이 서로 비슷해서 묻는 것이면 그 새들. 그렇지 않으면 비어 있다.
  ///
  /// 잰 값과 비슷한 새가 있고, 그 새들끼리도 모두 비슷할 때만이다.
  List<String> get alike {
    final group = <({String petId, double weight})>[];
    for (final bird in [
      ..._known.where(_couldBe),
      ..._known.where((bird) => !_couldBe(bird)),
    ]) {
      if (group.isEmpty && !_couldBe(bird)) return const [];
      if (group.every((other) => _near(bird.weight, other.weight))) {
        group.add(bird);
      }
    }
    if (group.length < 2) return const [];
    final ids = {for (final bird in group) bird.petId};
    return [
      for (final bird in birds)
        if (ids.contains(bird.petId)) bird.petId,
    ];
  }

  List<({String petId, double weight})> get _known => [
        for (final (:petId, :recentWeight) in birds)
          if (recentWeight != null) (petId: petId, weight: recentWeight),
      ];

  bool _couldBe(({String petId, double weight}) bird) =>
      readings.any((r) => _near(r.weight, bird.weight));

  static bool _near(double weight, double usual) =>
      (weight - usual).abs() <= usual * _sameBird;
}
