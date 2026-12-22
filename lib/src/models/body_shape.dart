/// 체형 단계. 품종 참고 범위와 비교한 것이고, 기존 WCI 1~5(5가 가장 좋음)와 뜻이 다르다.
enum BodyStep {
  thin,
  slightlyLight,
  justRight,
  slightlyPlump,
  overweight;

  /// 1(마름) ~ 5(과체중)
  int get number => index + 1;
}

/// 단계를 보여 줄 수 없는 까닭.
enum BodyShapeUnavailable {
  growing('growing'),
  noReference('no_reference'),

  /// 표의 품종 체중이 맞는지 검토하는 중
  referenceUnderReview('reference_under_review'),
  ageUnknown('age_unknown'),
  noRecentWeight('no_recent_weight');

  const BodyShapeUnavailable(this.key);

  final String key;
}

/// 품종의 성체 체중 범위(g).
typedef WeightReference = ({
  double min,
  double idealMin,
  double idealMax,
  double max,
});

/// 체형 (건강 상태 응답의 `body_shape`). 규칙은 서버 `body_shape.py`에 있다.
class BodyShape {
  const BodyShape({
    this.step,
    this.unavailable,
    this.weight,
    this.weightsUsed = 0,
    this.reference,
  });

  factory BodyShape.fromJson(Map<String, dynamic> json) {
    final step = json['step'] as int?;
    final range = json['reference'] as Map<String, dynamic>?;
    double gram(String key) => (range![key] as num).toDouble();
    return BodyShape(
      step: step == null ? null : BodyStep.values[step - 1],
      unavailable: BodyShapeUnavailable.values
          .where((u) => u.key == json['unavailable'])
          .firstOrNull,
      weight: (json['weight'] as num?)?.toDouble(),
      weightsUsed: json['weights_used'] as int,
      reference: range == null
          ? null
          : (
              min: gram('min'),
              idealMin: gram('ideal_min'),
              idealMax: gram('ideal_max'),
              max: gram('max'),
            ),
    );
  }

  /// 성체이고 품종을 알 때만 있다.
  final BodyStep? step;
  final BodyShapeUnavailable? unavailable;

  /// 단계를 정한 체중. 마지막 몇 번의 가운데 값이라 방금 잰 체중과 다를 수 있다.
  final double? weight;

  /// [weight]를 구하는 데 쓴 날 수.
  final int weightsUsed;
  final WeightReference? reference;
}
