/// 병원 방문 요약. 서버가 공유 링크와 같은 내용을 앱 언어로 만들어 준다.
class VisitSummary {
  const VisitSummary({
    required this.birdName,
    this.birdFacts = const [],
    required this.start,
    required this.end,
    this.weights = const [],
    this.photoChecks = const [],
    this.memos = const [],
  });

  factory VisitSummary.fromJson(Map<String, dynamic> json) => VisitSummary(
        birdName: json['bird_name'] as String,
        birdFacts: (json['bird_facts'] as List).cast<String>(),
        start: DateTime.parse(json['start'] as String),
        end: DateTime.parse(json['end'] as String),
        weights: _list(json['weights'], VisitWeightDay.fromJson),
        photoChecks: _list(json['photo_checks'], VisitPhotoCheck.fromJson),
        memos: _list(json['memos'], VisitMemo.fromJson),
      );

  final String birdName;

  /// 종, 나이, 성별.
  final List<String> birdFacts;

  /// 첫날과 마지막 날. 둘 다 들어간다.
  final DateTime start;
  final DateTime end;

  /// 오래된 순.
  final List<VisitWeightDay> weights;

  /// 최근 순.
  final List<VisitPhotoCheck> photoChecks;
  final List<VisitMemo> memos;

  static List<T> _list<T>(
    Object? json,
    T Function(Map<String, dynamic>) fromJson,
  ) =>
      [for (final item in json as List) fromJson(item as Map<String, dynamic>)];
}

/// 하루의 체중.
class VisitWeightDay {
  const VisitWeightDay({
    required this.date,
    required this.weight,
    this.measurementCount = 1,
  });

  factory VisitWeightDay.fromJson(Map<String, dynamic> json) => VisitWeightDay(
        date: DateTime.parse(json['date'] as String),
        weight: (json['weight'] as num).toDouble(),
        measurementCount: (json['measurements'] as List).length,
      );

  final DateTime date;

  /// 하루 대표값.
  final double weight;

  /// 그날 잰 횟수. 링크에는 잰 값이 모두 보인다.
  final int measurementCount;
}

class VisitPhotoCheck {
  const VisitPhotoCheck({
    required this.date,
    required this.target,
    required this.lines,
  });

  factory VisitPhotoCheck.fromJson(Map<String, dynamic> json) =>
      VisitPhotoCheck(
        date: DateTime.parse(json['date'] as String),
        target: json['target'] as String,
        lines: (json['lines'] as List).cast<String>(),
      );

  final DateTime date;

  /// 부위 이름.
  final String target;
  final List<String> lines;
}

class VisitMemo {
  const VisitMemo({required this.date, this.mood, this.memo});

  factory VisitMemo.fromJson(Map<String, dynamic> json) => VisitMemo(
        date: DateTime.parse(json['date'] as String),
        mood: json['mood'] as String?,
        memo: json['memo'] as String?,
      );

  final DateTime date;
  final String? mood;
  final String? memo;
}
