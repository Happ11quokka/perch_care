import 'body_shape.dart';
import 'weight_history.dart';
import 'weight_record.dart';

/// 건강 상태 줄에 쓸 말. 어떤 말을 할지는 서버가 정한다.
enum HealthMessage {
  stable('stable'),
  changed('changed'),
  reweigh('reweigh'),
  tracking('tracking'),
  needRecords('need_records');

  const HealthMessage(this.key);

  final String key;

  /// 보호자가 한 번 살펴보면 좋은 상태인지.
  bool get needsAttention => this == changed || this == reweigh;
}

/// 평소와 다르다고 본 까닭. 원인이나 병이 아니라 어느 기록이 달라졌는지다.
enum HealthChange {
  /// 최근 3일 안에 기운이 "없어요"라고 남겼다.
  noEnergy,
  weightLoss,
  weightGain,
  foodOrMood,
}

/// 최근 기록이 평소와 다른지 (`GET /pets/{id}/health-state/`).
///
/// 진단이 아니다. [HealthMessage.stable]은 "평소와 비슷하다"는 뜻이지 건강하다는
/// 뜻이 아니다. 응답의 나머지 값은 필요한 화면이 생기면 여기에 더한다.
class HealthState {
  const HealthState({
    required this.petId,
    required this.message,
    this.recordsNeeded = 0,
    this.accuracy,
    this.lastWeight,
    this.lastWeightDate,
    this.bodyShape = const BodyShape(),
    this.recentMood,
    this.change,
    this.limits,
  });

  factory HealthState.fromJson(String petId, Map<String, dynamic> json) {
    final date = json['last_weight_date'] as String?;
    return HealthState(
      petId: petId,
      message: HealthMessage.values.firstWhere(
        (m) => m.key == json['message'],
      ),
      recordsNeeded: json['records_needed'] as int,
      accuracy: (json['accuracy'] as num?)?.toDouble(),
      lastWeight: (json['last_weight'] as num?)?.toDouble(),
      lastWeightDate: date == null ? null : DateTime.parse(date),
      bodyShape: BodyShape.fromJson(json['body_shape'] as Map<String, dynamic>),
      recentMood: json['recent_mood'] as String?,
      change: _change(json),
      limits: switch (json['immediate_alert']) {
        final Map<String, dynamic> alert =>
          AlertLimits.fromJson({
            ...alert,
            'as_of': json['as_of'],
            'received_at': DateTime.now().toIso8601String(),
          }),
        _ => null,
      },
    );
  }

  static HealthChange? _change(Map<String, dynamic> json) {
    if (json['status'] != 'changed') return null;
    if (json['no_energy'] == true) return HealthChange.noEnergy;
    if (json['big_weight_drop'] == true) return HealthChange.weightLoss;
    final odds = json['probabilities'] as Map<String, dynamic>?;
    if (odds == null) return null;
    final loss = odds['weight_loss'] as num;
    final gain = odds['weight_gain'] as num;
    final foodOrMood = odds['food_or_mood'] as num;
    if (foodOrMood >= loss && foodOrMood >= gain) {
      return HealthChange.foodOrMood;
    }
    return loss >= gain ? HealthChange.weightLoss : HealthChange.weightGain;
  }

  final String petId;
  final HealthMessage message;

  /// 평소와 비교하려면 더 필요한 체중 기록 수.
  final int recordsNeeded;

  /// 체중 기록이 분석에 얼마나 충분한지 (0~1). 건강한 정도가 아니다. 급성장기이거나
  /// 체중이 없으면 null이다.
  final double? accuracy;

  /// 서버가 계산에 쓴 마지막 체중.
  final double? lastWeight;
  final DateTime? lastWeightDate;

  /// 체형. [message]와는 별개다. 늘 통통한 새는 "평소와 비슷해요"이면서 5단계다.
  final BodyShape bodyShape;

  /// 서버가 계산에 쓴 마지막 기운.
  final String? recentMood;

  /// 무엇이 평소와 달라졌는지. 달라지지 않았거나 알 수 없으면 null이다.
  final HealthChange? change;

  /// 다음 기록을 서버가 보기 전에 앱이 견줄 기준.
  final AlertLimits? limits;

  /// 화면에 보이는 체중과 오늘 고른 기운까지 넣고 계산한 상태인지.
  ///
  /// 방금 저장한 것이 아직 서버에 없으면 false다. 그때 이 상태를 보여 주면 새 체중
  /// 옆에 그 전의 판정이 붙고, 기운이 없다고 적었는데도 평소와 비슷하다고 말한다.
  bool includes(WeightHistory weights, {String? todayMood}) {
    if (todayMood != null && todayMood != recentMood) return false;
    final latest = weights.latest;
    final date = lastWeightDate;
    if (latest == null || date == null) return latest == null && date == null;
    return latest.date.year == date.year &&
        latest.date.month == date.month &&
        latest.date.day == date.day &&
        (latest.weight - lastWeight!).abs() < 0.001;
  }
}

/// 서버의 답을 기다리지 않고 바로 알릴 변화의 기준 (`immediate_alert`).
///
/// 크게 줄어든 체중과 "없어요"는 연결이 없어도 알린다. 기준은 서버가 정하고 앱은 견주기만
/// 한다. 그밖의 변화는 서버의 답이 와야 안다.
class AlertLimits {
  const AlertLimits({
    required this.asOf,
    this.receivedAt,
    this.weight,
    this.moods = const [],
  });

  factory AlertLimits.fromJson(Map<String, dynamic> json) => AlertLimits(
        asOf: DateTime.parse(json['as_of'] as String),
        receivedAt: DateTime.tryParse(json['received_at'] as String? ?? ''),
        weight: (json['weight'] as num?)?.toDouble(),
        moods: (json['moods'] as List).cast<String>(),
      );

  Map<String, dynamic> toJson() => {
        'as_of': asOf.toIso8601String(),
        if (receivedAt != null) 'received_at': receivedAt!.toIso8601String(),
        'weight': weight,
        'moods': moods,
      };

  /// 기준을 정한 날. 그보다 앞선 날의 체중에는 쓸 수 없다.
  final DateTime asOf;

  /// 이 휴대폰이 기준을 받은 때.
  final DateTime? receivedAt;

  /// 이보다 무겁지 않으면 크게 줄어든 것이다. 견줄 기록이 없던 새는 null이다.
  final double? weight;
  final List<String> moods;

  /// 화면의 기록이 기준에 닿았으면 그 상태. 아니면 null이다.
  HealthState? check(
    String petId,
    WeightHistory weights, {
    String? todayMood,
  }) {
    final latest = weights.latest;
    final limit = weight;
    final noEnergy = moods.contains(todayMood);
    final dropped = latest != null &&
        limit != null &&
        _isNew(latest) &&
        latest.weight <= limit + 0.001;
    if (!noEnergy && !dropped) return null;
    return HealthState(
      petId: petId,
      message: noEnergy ? HealthMessage.changed : HealthMessage.reweigh,
      change: noEnergy ? HealthChange.noEnergy : HealthChange.weightLoss,
      lastWeight: latest?.weight,
      lastWeightDate: latest?.date,
      recentMood: todayMood,
    );
  }

  /// 서버가 기준을 정할 때 보지 못한 체중인지. 서쪽으로 이동하면 받은 뒤에 적어도 날짜가
  /// 하루 앞설 수 있다.
  bool _isNew(WeightRecord record) {
    if (!record.date.isBefore(DateTime(asOf.year, asOf.month, asOf.day))) {
      return true;
    }
    final (written, received) = (record.createdAt, receivedAt);
    return written != null &&
        received != null &&
        written.isAfter(received) &&
        !record.date.isBefore(DateTime(asOf.year, asOf.month, asOf.day - 1));
  }
}

/// 화면의 기록에 맞는 상태. 서버의 답이 아직 앞선 기록의 것이면 [limits]로 알 수 있는
/// 것만 말하고, 그것도 아니면 null이다.
HealthState? healthNow(
  String petId,
  WeightHistory weights, {
  required HealthState? received,
  required AlertLimits? limits,
  String? todayMood,
}) {
  if (received != null &&
      received.petId == petId &&
      received.includes(weights, todayMood: todayMood)) {
    return received;
  }
  return limits?.check(petId, weights, todayMood: todayMood);
}
