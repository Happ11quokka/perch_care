/// 서버 스위치로 켜고 끄는 기능.
///
/// [key]는 서버 `feature_switch_service.Feature`의 값과 같아야 한다.
enum AppFeature {
  shelter('shelter'),
  judgmentCard('judgment_card'),
  assertiveMedicalText('assertive_medical_text'),

  /// 체형 단계의 이름(마름~과체중)과 범위 비교. 꺼져 있으면 다섯 단계의 그림만 보인다.
  bodyShapeNames('body_shape_names');

  const AppFeature(this.key);

  final String key;

  /// 모르는 키(새 서버가 보낸 기능)는 버린다.
  static Set<AppFeature> fromKeys(Iterable<String> keys) => {
        for (final feature in values)
          if (keys.contains(feature.key)) feature,
      };
}
