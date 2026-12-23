import '../data/terms_content.dart';

/// 첫 사용 흐름의 단계. 다음에 할 단계는 서버가 정한다.
///
/// 이름은 서버의 `next_step` 값과 같다. [bird]까지는 앱을 쓰기 전에 거치고, 그 뒤는
/// 기록 탭에서 이어 간다. [reagree]는 흐름과 따로, 약관이 바뀌었을 때 새가 있어도 거친다.
enum FirstUseStep {
  reagree,
  terms,
  nickname,
  bird,
  weight,
  reminder;

  /// 새를 등록하기 전 단계.
  bool get isBeforeBird => index <= bird.index;

  /// 모르는 단계면 null이다. 앱을 막지 않는다.
  static FirstUseStep? fromServer(Object? name) => values.asNameMap()[name];
}

/// 약관 화면의 답. 만 14세 이상임을 확인하고 필수 약관에 모두 동의해야 만들 수 있다.
class TermsConsent {
  const TermsConsent({this.marketing});

  /// 선택 동의: 소식과 혜택 알림. 묻지 않았으면 null이고 지금 설정이 그대로 남는다.
  final bool? marketing;

  List<Map<String, dynamic>> toJson() => [
        for (final (kind, agreed) in [
          ('age_14', true),
          ('terms', true),
          ('privacy', true),
          if (marketing case final marketing?) ('marketing', marketing),
        ])
          {'kind': kind, 'version': TermsContent.version, 'agreed': agreed},
      ];
}
