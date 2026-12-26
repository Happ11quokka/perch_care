import 'dart:math' as math;

import 'body_shape.dart';
import 'weight_history.dart';
import 'weight_record.dart';

/// 건강 상태 줄에 쓸 말. 어떤 말을 할지는 서버가 정한다.
enum HealthMessage {
  stable('stable'),
  changed('changed'),
  reweigh('reweigh'),
  tracking('tracking'),
  needRecords('need_records'),

  /// 수의사와 정한 감량 중이고 그밖에 알릴 것이 없다.
  plannedLoss('planned_loss'),

  /// 알릴 만큼은 아니지만 몇 달 전보다 가벼워 "비슷하다"고도 하지 않는다.
  slightlyLighter('slightly_lighter');

  const HealthMessage(this.key);

  final String key;

  /// 이 앱이 모르는 말이면 더 조심스러운 쪽으로 읽는다.
  static HealthMessage of(String? key) =>
      values.where((m) => m.key == key).firstOrNull ?? changed;

  /// 보호자가 한 번 살펴보면 좋은 상태인지.
  bool get needsAttention => this == changed || this == reweigh;
}

/// 달라진 것을 어떻게 말하고 무엇을 권할지. 서버의 `notice`이고, 뜻은 서버의
/// `health_model.py`에 있다.
enum HealthNotice {
  noEnergy('no_energy'),
  noEnergyLaying('no_energy_laying'),

  /// 10% 이상 줄었고 아직 돌아오지 않았다. 시간이 지나는 것으로는 끝나지 않는다.
  bigDrop('big_drop'),
  bigDropFirst('big_drop_first'),
  bigDropReturning('big_drop_returning'),

  /// 석 달도 더 전에 크게 줄었고 최근 두 달은 그대로다.
  bigDropHeld('big_drop_held'),
  afterWeaning('after_weaning'),
  notGaining('not_gaining'),
  losing('losing'),
  losingWeaning('losing_weaning'),
  slowlyLosing('slowly_losing'),

  /// 반년 전이나 1년 전보다 가볍다.
  lighterThanBefore('lighter_than_before'),
  fastGain('fast_gain'),
  fastGainMaybeEgg('fast_gain_maybe_egg'),
  plannedLoss('planned_loss'),

  /// 앞뒤와 너무 달라 잘못 적은 것 같은 체중이 있다.
  checkWeight('check_weight'),

  /// 이 앱이 모르는 말. 병원에 물어보라고 한다.
  unknown('');

  const HealthNotice(this.key);

  final String key;

  static HealthNotice? of(String? key) => key == null
      ? null
      : values.where((n) => n.key == key).firstOrNull ?? unknown;

  /// 진료나 새의 상태를 표시하면 끝나거나 달라지는 알림인지.
  bool get canBeMarked => switch (this) {
        bigDrop ||
        bigDropReturning ||
        bigDropHeld ||
        slowlyLosing ||
        lighterThanBefore ||
        losing ||
        notGaining =>
          true,
        _ => false,
      };
}

/// 보호자가 표시하는 새의 상태. 무엇과 비교하고 무엇을 알릴지가 달라진다.
enum CareState {
  weaning('weaning'),
  laying('laying'),
  plannedLoss('planned_loss');

  const CareState(this.key);

  final String key;
}

typedef BirdCare = ({CareState state, DateTime since});

/// 최근에 끝난 상태.
typedef EndedCare = ({CareState state, DateTime since, DateTime until});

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
    this.notice,
    this.eatingButLosing = false,
    this.changeFromUsual,
    this.changeFromMonthsAgo,
    this.comparedMonths,
    this.droppedOn,
    this.checkWeight,
    this.growthStage,
    this.care,
    this.asksIfCareEnded = false,
    this.endedCare = const [],
    this.vetVisits = const [],
    this.visitResetsUsual = false,
    this.limits,
  });

  factory HealthState.fromJson(String petId, Map<String, dynamic> json) {
    final date = json['last_weight_date'] as String?;
    return HealthState(
      petId: petId,
      message: HealthMessage.of(json['message'] as String?),
      recordsNeeded: json['records_needed'] as int,
      accuracy: (json['accuracy'] as num?)?.toDouble(),
      lastWeight: (json['last_weight'] as num?)?.toDouble(),
      lastWeightDate: date == null ? null : DateTime.parse(date),
      bodyShape: BodyShape.fromJson(json['body_shape'] as Map<String, dynamic>),
      recentMood: json['recent_mood'] as String?,
      change: _change(json),
      notice: HealthNotice.of(json['notice'] as String?),
      eatingButLosing: json['eating_but_losing'] == true,
      changeFromUsual: (json['change_from_usual'] as num?)?.toDouble(),
      changeFromMonthsAgo: (json['change_from_months_ago'] as num?)?.toDouble(),
      comparedMonths: json['compared_months'] as int?,
      droppedOn: _date(json['dropped_on']),
      checkWeight: switch (json['check_weight']) {
        {'date': final String date, 'weight': final num weight} => (
            date: DateTime.parse(date),
            weight: weight.toDouble(),
          ),
        _ => null,
      },
      growthStage: json['growth_stage'] as String?,
      care: _care(json['care'] as Map<String, dynamic>?),
      asksIfCareEnded:
          (json['care'] as Map<String, dynamic>?)?['ask_ended'] == true,
      endedCare: [
        for (final past in json['ended_care'] as List? ?? const [])
          if (_care(past as Map<String, dynamic>) case final care?)
            (
              state: care.state,
              since: care.since,
              until: DateTime.parse(past['until'] as String),
            ),
      ],
      vetVisits: [
        for (final day in json['vet_visits'] as List? ?? const [])
          DateTime.parse(day as String),
      ],
      visitResetsUsual: json['visit_resets_usual'] == true,
      limits: switch (json['immediate_alert']) {
        final Map<String, dynamic> alert =>
          AlertLimits.fromJson({
            ...alert,
            'as_of': json['as_of'],
            'dropped_on': json['dropped_on'],
            'received_at': DateTime.now().toIso8601String(),
          }),
        _ => null,
      },
    );
  }

  static DateTime? _date(Object? json) =>
      json == null ? null : DateTime.parse(json as String);

  static BirdCare? _care(Map<String, dynamic>? json) {
    final state =
        CareState.values.where((s) => s.key == json?['state']).firstOrNull;
    return state == null
        ? null
        : (state: state, since: DateTime.parse(json!['since'] as String));
  }

  static HealthChange? _change(Map<String, dynamic> json) {
    if (json['status'] != 'changed') return null;
    if (json['no_energy'] == true) return HealthChange.noEnergy;
    if (json['big_weight_drop'] == true) return HealthChange.weightLoss;
    switch (HealthNotice.of(json['notice'] as String?)) {
      case HealthNotice.afterWeaning ||
            HealthNotice.losing ||
            HealthNotice.losingWeaning ||
            HealthNotice.slowlyLosing ||
            HealthNotice.lighterThanBefore:
        return HealthChange.weightLoss;
      case HealthNotice.fastGain || HealthNotice.fastGainMaybeEgg:
        return HealthChange.weightGain;
      case HealthNotice.notGaining ||
            HealthNotice.checkWeight ||
            HealthNotice.unknown:
        return null;
      default:
    }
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

  /// 무엇을 말하고 권할지. null이면 [message]만큼만 말한다.
  final HealthNotice? notice;

  /// 알림이 있거나 살펴볼 상태인지. 이때는 새를 반짝이게 그리지 않는다. 정한 감량 중이라는
  /// 것만으로는 알릴 것이 없다.
  bool get hasAlert =>
      message.needsAttention ||
      (notice != null && notice != HealthNotice.plannedLoss);

  /// 먹이는 그대로거나 늘었는데 체중이 줄었는지.
  final bool eatingButLosing;

  /// 마지막 체중이 이 새의 평소에서 달라진 비율. −0.07이면 7% 가볍다. 알림이 있으면 그
  /// 알림이 견준 평소이고, 몇 달 전과 견준 알림에는 없다.
  final double? changeFromUsual;

  /// 몇 달 전과 견준 알림일 때 달라진 비율과 그 몇 달.
  final double? changeFromMonthsAgo;
  final int? comparedMonths;

  /// 크게 줄어든 상태가 시작된 날.
  final DateTime? droppedOn;

  /// 잘못 적은 것 같은 체중 ([HealthNotice.checkWeight]).
  final ({DateTime date, double weight})? checkWeight;

  /// 보호자의 이유 표시까지 넣은 성장 단계.
  final String? growthStage;

  /// 지금 표시된 상태. 없음이면 null이고, 서버의 답이 아니면([isReceived]) 모르는 것이다.
  final BirdCare? care;

  /// 이유나 산란기로 보기에는 오래됐다. 끝났는지 묻는다.
  final bool asksIfCareEnded;

  /// 최근에 끝난 감량 표시. 잘못 표시한 것이면 이제라도 거둘 수 있다.
  final List<EndedCare> endedCare;

  /// 진료받았다고 표시한 날. 최근 것부터다.
  final List<DateTime> vetVisits;

  /// 지금 진료를 표시하면 지금 체중이 새 평소가 되는지. 아니면 방문만 남는다.
  final bool visitResetsUsual;

  /// 서버가 준 상태인지. 아니면 [AlertLimits]로 앱이 알아낸 것이다.
  bool get isReceived => limits != null;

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
    this.recoveredWeight,
    this.usualWeight,
    this.lowDays = 0,
    this.heldWeight,
    this.droppedOn,
    this.moods = const [],
  });

  factory AlertLimits.fromJson(Map<String, dynamic> json) => AlertLimits(
        asOf: DateTime.parse(json['as_of'] as String),
        receivedAt: DateTime.tryParse(json['received_at'] as String? ?? ''),
        weight: (json['weight'] as num?)?.toDouble(),
        // 앞선 앱이 저장한 것에는 없다.
        recoveredWeight: (json['recovered_weight'] as num?)?.toDouble(),
        usualWeight: (json['usual_weight'] as num?)?.toDouble(),
        lowDays: json['low_days'] as int? ?? 0,
        heldWeight: (json['held_weight'] as num?)?.toDouble(),
        droppedOn: DateTime.tryParse(json['dropped_on'] as String? ?? ''),
        moods: (json['moods'] as List).cast<String>(),
      );

  Map<String, dynamic> toJson() => {
        'as_of': asOf.toIso8601String(),
        if (receivedAt != null) 'received_at': receivedAt!.toIso8601String(),
        'weight': weight,
        'recovered_weight': recoveredWeight,
        'usual_weight': usualWeight,
        'low_days': lowDays,
        'held_weight': heldWeight,
        'dropped_on': droppedOn?.toIso8601String(),
        'moods': moods,
      };

  /// 기준을 정한 날. 그보다 앞선 날의 체중에는 쓸 수 없다.
  final DateTime asOf;

  /// 이 휴대폰이 기준을 받은 때.
  final DateTime? receivedAt;

  /// 이보다 무겁지 않으면 크게 줄어든 것이다. 이미 줄어 있으면 끝나지 않는 가장 무거운
  /// 값이다. 견줄 기록이 없던 새는 null이다.
  final double? weight;

  /// 이 체중부터는 줄기 전으로 돌아온 값이다.
  final double? recoveredWeight;

  /// 줄기 전의 평소.
  final double? usualWeight;

  /// 기준을 받을 때 이미 크게 줄어 있었으면 줄어든 값의 수(2까지).
  final int lowDays;

  /// 오래전에 줄고 그대로인 새([HealthNotice.bigDropHeld])가 다시 급해지는 체중.
  final double? heldWeight;

  /// 이미 줄어 있으면 그때.
  final DateTime? droppedOn;
  final List<String> moods;

  /// 화면의 기록이 기준에 닿았으면 그 상태. 아니면 null이다.
  HealthState? check(
    String petId,
    WeightHistory weights, {
    String? todayMood,
  }) {
    final latest = weights.latest;
    var drop = latest == null ? null : _drop(weights);
    if ((drop, heldWeight) case (HealthNotice.bigDrop, final held?)
        when latest!.weight > held + 0.001) {
      drop = HealthNotice.bigDropHeld;
    }
    final notice =
        moods.contains(todayMood) ? HealthNotice.noEnergy : drop;
    if (notice == null) return null;
    return HealthState(
      petId: petId,
      message: switch (notice) {
        HealthNotice.noEnergy ||
        HealthNotice.bigDrop ||
        HealthNotice.bigDropHeld =>
          HealthMessage.changed,
        _ => HealthMessage.reweigh,
      },
      change: notice == HealthNotice.noEnergy
          ? HealthChange.noEnergy
          : HealthChange.weightLoss,
      notice: notice,
      lastWeight: latest?.weight,
      lastWeightDate: latest?.date,
      changeFromUsual: notice == HealthNotice.bigDropHeld
          ? latest!.weight / usualWeight! - 1
          : null,
      droppedOn: notice == HealthNotice.bigDropHeld ? droppedOn : null,
      recentMood: todayMood,
    );
  }

  /// 서버가 보지 못한 체중까지 차례로 보면 크게 줄어든 상태인지. 서버의 `_Track`과 같은
  /// 규칙이다: 줄어든 값 하나는 다음 값이 평소에 더 가까우면 잘못 잰 것이고, 둘부터는
  /// 줄기 전의 5% 안쪽이 세 번, 닷새 넘게 이어져야 끝난다.
  HealthNotice? _drop(WeightHistory weights) {
    var limit = weight;
    var lows = lowDays;
    double? first; // 앱이 본 첫 줄어든 값
    final backs = <DateTime>[];
    for (final day in weights.byDay.keys) {
      final record = weights.on(day)!;
      if (limit == null || !_isNew(record)) continue;
      final grams = record.weight;
      final usual = usualWeight;
      if (lows == 0) {
        if (grams <= limit + 0.001) (lows, first) = (1, grams);
        continue;
      }
      if (usual == null) {
        // 견줄 기록이 적던 새는 이어서 볼 수 없다. 그날그날 견준다.
        lows = grams <= limit + 0.001 ? 1 : 0;
        continue;
      }
      // 기준을 받은 뒤 처음 보는 값이면 서버가 정한 선이 그대로 맞다.
      final ended = lowDays > 0 && first == null && backs.isEmpty
          ? grams > limit + 0.001
          : lows == 1 && grams > math.max(usual * 0.9, (usual + first!) / 2);
      if (ended) {
        lows = 0;
        first = null;
        backs.clear();
        limit = usual * 0.9;
      } else if (grams < recoveredWeight! - 0.001) {
        lows++;
        first ??= grams;
        backs.clear();
      } else {
        first ??= grams;
        backs.add(day);
        if (backs.length >= 3 &&
            day.difference(backs.first).inHours >= 5 * 24 - 1) {
          lows = 0;
          first = null;
          backs.clear();
          limit = usual * 0.9;
        }
      }
    }
    if (lows == 0) return null;
    if (backs.isNotEmpty) return HealthNotice.bigDropReturning;
    return lows == 1 ? HealthNotice.bigDropFirst : HealthNotice.bigDrop;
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
