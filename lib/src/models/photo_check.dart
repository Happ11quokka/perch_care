import 'health_check_record.dart';

/// 사진 확인에서 고를 수 있는 부위. [key]는 서버 `photo_signs.TARGETS`와 같다.
enum PhotoTarget {
  fullBody('full_body'),
  eye('eye'),
  beak('beak'),
  feather('feather'),
  foot('foot'),
  droppings('droppings');

  const PhotoTarget(this.key);

  final String key;

  static PhotoTarget? fromKey(Object? key) {
    for (final target in values) {
      if (target.key == key) return target;
    }
    return null;
  }

  /// 저장된 결과의 부위. 이전 방식으로 확인한 기록도 읽는다. 먹이 기록이면 null이다.
  static PhotoTarget? of(HealthCheckRecord record) =>
      fromKey(record.result['target']) ??
      fromKey(record.result['part']) ??
      fromKey(record.mode);
}

/// 서버가 사진을 받지 않은 까닭.
enum PhotoCheckError {
  tooLarge,
  unreadable,
  tooManyRequests,
  failed;

  factory PhotoCheckError.of(Object error) =>
      error is PhotoRefused ? error.reason : failed;

  /// 같은 사진을 다시 보내 볼 만한지. 사진이 문제면 다시 보내도 같다.
  bool get canResend => this == failed || this == tooManyRequests;
}

/// 사진을 보내는 Repository가 던진다.
class PhotoRefused implements Exception {
  const PhotoRefused(this.reason);

  final PhotoCheckError reason;
}

enum PhotoRetakeReason {
  blurry,
  noSubject,
  targetNotVisible;

  static PhotoRetakeReason fromKey(Object? key) => switch (key) {
        'no_subject' => noSubject,
        'target_not_visible' => targetNotVisible,
        _ => blurry,
      };
}

/// 서버가 사진 하나에 내린 답. 횟수를 쓰는 것은 [PhotoChecked]뿐이다.
sealed class PhotoCheckOutcome {
  const PhotoCheckOutcome();

  factory PhotoCheckOutcome.fromJson(Map<String, dynamic> json) {
    switch (json['outcome']) {
      case 'checked':
        final check = json['check'] as Map<String, dynamic>;
        return PhotoChecked(HealthCheckRecord.fromServerJson(check));
      case 'retake':
        return PhotoNeedsRetake(PhotoRetakeReason.fromKey(json['reason']));
      case 'limit_reached':
        return PhotoLimitReached(
          monthlyLimit: json['monthly_limit'] as int,
          resetsAt: DateTime.parse(json['resets_at'] as String).toLocal(),
        );
      default:
        throw FormatException('unknown outcome: ${json['outcome']}');
    }
  }
}

class PhotoChecked extends PhotoCheckOutcome {
  const PhotoChecked(this.record);

  final HealthCheckRecord record;
}

class PhotoNeedsRetake extends PhotoCheckOutcome {
  const PhotoNeedsRetake(this.reason);

  final PhotoRetakeReason reason;
}

class PhotoLimitReached extends PhotoCheckOutcome {
  const PhotoLimitReached({required this.monthlyLimit, required this.resetsAt});

  final int monthlyLimit;
  final DateTime resetsAt;
}

/// 카메라나 앨범을 열 권한이 없다.
class PhotoAccessDeniedException implements Exception {
  const PhotoAccessDeniedException();
}

/// 사진 결과를 보고 무엇을 할지. 서버 `photo_signs`의 advice와 같다. 급한 순서로 뒤에 온다.
enum PhotoAdvice {
  none('none'),
  compare('compare'),
  askToday('ask_today'),
  callNow('call_now');

  const PhotoAdvice(this.key);

  final String key;

  /// 모르는 값은 가장 급한 것으로 본다. 이 값이 없는 예전 결과는 `status`로 읽는다.
  static PhotoAdvice of(HealthCheckRecord record) {
    final advice = record.result['advice'];
    if (advice != null) {
      return values.firstWhere((v) => v.key == advice, orElse: () => callNow);
    }
    return switch (record.status) {
      'normal' || 'not_visible' || 'error' => none,
      'caution' => compare,
      _ => askToday,
    };
  }
}

/// 저장된 사진 결과에서 지금 보여도 되는 글.
///
/// 수의사 검토 전에는(`AppFeature.assertiveMedicalText` 꺼짐) 서버가 정한 문장
/// (`wording: observed`)만 보인다. 그 밖의 결과에는 AI가 자유롭게 쓴 원인·진단·처치가
/// 섞여 있어 글을 모두 가린다. 사진 결과를 그리는 화면은 `record.result`를 직접 읽지
/// 말고 이것을 쓴다.
class PhotoResultText {
  const PhotoResultText._({
    this.observations = const [],
    this.causes = const [],
    this.nextSteps = const [],
    this.vetReason,
    this.withheld = false,
  });

  factory PhotoResultText.of(
    HealthCheckRecord record, {
    required bool assertiveAllowed,
  }) {
    final result = record.result;
    if (!isReviewed(result) && !assertiveAllowed) {
      return const PhotoResultText._(withheld: true);
    }
    final findings = [
      for (final finding in _list(result['findings']))
        // 서버가 정한 문장은 늘 보인다. 출시된 앱으로 확인한 것은 판정하지 않는다는
        // 뜻으로 not_visible을 쓴다.
        if (finding is Map &&
            (isReviewed(result) || finding['severity'] != 'not_visible'))
          finding,
    ];
    final observations = [
      for (final finding in findings)
        if (_observation(finding) case final text when text.isNotEmpty) text,
      for (final item in _list(result['identified_items']))
        if (item is Map)
          [item['name'], item['note']].whereType<String>().join(' · '),
    ];
    return PhotoResultText._(
      observations: observations,
      causes: {
        for (final finding in findings) ..._texts(finding['possible_causes']),
        ..._texts(result['possible_conditions']),
      }.toList(),
      // 출시된 앱의 배설물 결과는 보이는 점을 권장 사항에도 넣는다.
      nextSteps: [
        for (final step in _texts(result['recommendations']))
          if (!observations.contains(step)) step,
      ],
      vetReason: result['vet_visit_needed'] == true
          ? result['vet_reason'] as String?
          : null,
    );
  }

  /// 서버가 정한 문장만 든 결과인지.
  static bool isReviewed(Map<String, dynamic> result) =>
      result['wording'] == 'observed';

  /// 화면에 보일 상태. 출시된 앱은 `normal`을 "정상"으로 보여서, 그 앱으로 확인한
  /// 사진은 눈에 띄는 점이 없어도 `not_visible`로 저장된다. 부위가 정말 보이지 않은
  /// 사진에는 `target`이 없다.
  static String statusOf(HealthCheckRecord record) =>
      isReviewed(record.result) &&
              record.status == 'not_visible' &&
              PhotoTarget.fromKey(record.result['target']) != null
          ? 'normal'
          : record.status;

  /// 살펴볼 점이 있었는지. 모르는 상태도 있는 것으로 본다. 등급 이름(정상·위험)은
  /// 검토 전에 보이지 않는다.
  static bool isNotable(String status) =>
      !const {'normal', 'not_visible', 'error'}.contains(status);

  final List<String> observations;
  final List<String> causes;
  final List<String> nextSteps;
  final String? vetReason;

  /// 검토 전이라 글을 가렸다. 화면은 대신 정해진 안내를 보여 준다.
  final bool withheld;

  static String _observation(Map<dynamic, dynamic> finding) =>
      finding['observation'] is String
          ? finding['observation'] as String
          : [finding['color'], finding['texture']]
              .whereType<String>()
              .join(', ');

  static List<dynamic> _list(Object? value) => value is List ? value : const [];

  static List<String> _texts(Object? value) =>
      _list(value).whereType<String>().toList();
}
