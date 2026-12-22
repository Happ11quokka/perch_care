import 'dart:math' as math;

/// 제때 기록한 순간 하나: 기기의 현지 날짜와 그때의 시간대.
class StreakEntry {
  StreakEntry({required DateTime day, required this.at, required this.offset})
    : day = _dateOnly(day);

  /// 이 기기의 [now]. 지금 기록한다면 이 날로 센다.
  factory StreakEntry.now(DateTime now) =>
      StreakEntry(day: now, at: now, offset: now.timeZoneOffset.inMinutes);

  /// 전송을 기다리는 체중. 측정 날짜와 입력한 날짜가 다르면 세지 않으므로 null이다.
  static StreakEntry? fromMeasurement(Map<String, dynamic> payload) {
    final day = DateTime.parse(payload['recorded_date'] as String);
    final at = DateTime.parse(payload['entered_at'] as String);
    final offset = payload['utc_offset_minutes'] as int;
    return _dayAt(at, offset) == _dateOnly(day)
        ? StreakEntry(day: day, at: at, offset: offset)
        : null;
  }

  /// 날짜만 쓴다. 서머타임에 하루가 24시간이 아니어도 날수가 맞도록 UTC 자정이다.
  final DateTime day;
  final DateTime at;

  /// UTC와의 차이(분).
  final int offset;

  /// 이 기록 다음에 온 [next]가 연속인지. 날짜가 바로 이어지면 연속이다.
  ///
  /// 동쪽으로 멀리 가면 달력의 하루를 건너뛴다. 그래서 두 곳 중 한 곳의 시간대로 보아
  /// 이어진 날이면 끊긴 것으로 보지 않는다.
  bool _continuesTo(StreakEntry next) =>
      next.day.difference(day).inDays <= 1 ||
      _dayAt(next.at, offset).difference(day).inDays <= 1 ||
      next.day.difference(_dayAt(at, next.offset)).inDays <= 1;

  static DateTime _dayAt(DateTime at, int offset) =>
      _dateOnly(at.toUtc().add(Duration(minutes: offset)));
}

DateTime _dateOnly(DateTime d) => DateTime.utc(d.year, d.month, d.day);

String _dateKey(DateTime d) => d.toIso8601String().split('T').first;

/// 사용자의 연속 기록. 서버가 센 값에 아직 보내지 못한 기록을 [add]로 이어 붙인다.
///
/// 세는 규칙은 서버 `streak_service`와 같다. 오프라인에서도 바로 보여 주려고 앱에도
/// 둔다. 한쪽을 바꾸면 함께 바꾼다.
class Streak {
  const Streak._({
    required this.best,
    required this.hasUncountedHistory,
    required int run,
    required StreakEntry? last,
    required Set<DateTime> days,
    required Map<String, DateTime> lastWeighed,
  }) : _run = run,
       _last = last,
       _days = days,
       _lastWeighed = lastWeighed;

  factory Streak.fromJson(Map<String, dynamic> json) {
    final last = json['last_run'] as Map<String, dynamic>?;
    return Streak._(
      best: json['best'] as int,
      hasUncountedHistory: json['has_uncounted_history'] as bool,
      run: last?['length'] as int? ?? 0,
      last: last == null
          ? null
          : StreakEntry(
              day: DateTime.parse(last['day'] as String),
              at: DateTime.parse(last['entered_at'] as String),
              offset: last['utc_offset_minutes'] as int,
            ),
      days: {
        for (final day in json['recent_days'] as List)
          _dateOnly(DateTime.parse(day as String)),
      },
      lastWeighed: {
        for (final MapEntry(:key, :value)
            in (json['last_weighed'] as Map<String, dynamic>).entries)
          key: _dateOnly(DateTime.parse(value as String)),
      },
    );
  }

  Map<String, dynamic> toJson() {
    final last = _last;
    return {
      'best': best,
      'has_uncounted_history': hasUncountedHistory,
      'last_run': last == null
          ? null
          : {
              'length': _run,
              'day': _dateKey(last.day),
              'entered_at': last.at.toUtc().toIso8601String(),
              'utc_offset_minutes': last.offset,
            },
      'recent_days': [for (final day in _days) _dateKey(day)],
      'last_weighed': {
        for (final MapEntry(:key, :value) in _lastWeighed.entries)
          key: _dateKey(value),
      },
    };
  }

  /// 가장 길었던 연속 일수.
  final int best;

  /// 언제 입력했는지 몰라 세지 않은 기록이 있는지(이전 버전 앱의 기록).
  final bool hasUncountedHistory;

  /// 마지막으로 이어진 일수. 이미 끊겼을 수 있으니 [currentAt]으로 본다.
  final int _run;
  final StreakEntry? _last;
  final Set<DateTime> _days;
  final Map<String, DateTime> _lastWeighed;

  /// [now]에 이어지고 있는 일수. 어제까지 이어졌으면 오늘 재기 전에도 그대로다.
  int currentAt(StreakEntry now) =>
      _last?._continuesTo(now) ?? false ? _run : 0;

  bool countedOn(DateTime day) => _days.contains(_dateOnly(day));

  /// 이 새의 체중이 [day]에 있는지. 연속 기록에 세지 않는 기록도 본다.
  bool weighedOn(String petId, DateTime day) =>
      !(_lastWeighed[petId]?.isBefore(_dateOnly(day)) ?? true);

  /// 이 새의 [day] 체중을 모두 지운 뒤의 값. 서버가 다시 세기 전까지만 쓴다.
  ///
  /// [someoneWeighed]는 다른 새의 그날 체중이 남아 있는지다. 앞날의 기록은 모르므로
  /// 마지막 날을 지울 때만 하루를 뺀다. 가장 길었던 일수는 그대로 둔다.
  Streak without(String petId, DateTime day, {required bool someoneWeighed}) {
    final last = _last;
    final dayBefore = _dateOnly(day).subtract(const Duration(days: 1));
    final losesDay = !someoneWeighed && last?.day == _dateOnly(day);
    return Streak._(
      best: best,
      hasUncountedHistory: hasUncountedHistory,
      run: losesDay ? _run - 1 : _run,
      last: !losesDay
          ? last
          : _run <= 1
          ? null
          : StreakEntry(
              day: dayBefore,
              at: last!.at.subtract(const Duration(days: 1)),
              offset: last.offset,
            ),
      days: losesDay ? _days.difference({_dateOnly(day)}) : _days,
      lastWeighed: {
        ..._lastWeighed,
        if (_lastWeighed[petId] == _dateOnly(day)) petId: dayBefore,
      },
    );
  }

  /// 아직 서버가 모르는 체중을 더한다. [day]는 측정 날짜이고 [entry]는 제때 기록한
  /// 것일 때만 있다.
  Streak add(String petId, DateTime day, StreakEntry? entry) {
    final last = _last;
    // 마지막 날보다 앞선 날은 이미 셌거나, 도착한 뒤 서버가 다시 센다.
    final isLater =
        entry != null && (last == null || !entry.day.isBefore(last.day));
    final isNewDay = isLater && entry.day != last?.day;
    final run = !isNewDay
        ? _run
        : last != null && last._continuesTo(entry)
        ? _run + 1
        : 1;
    return Streak._(
      best: math.max(best, run),
      hasUncountedHistory: hasUncountedHistory,
      run: run,
      last: isLater ? entry : last,
      days: {..._days, if (entry != null) entry.day},
      lastWeighed: {
        ..._lastWeighed,
        if (!weighedOn(petId, day)) petId: _dateOnly(day),
      },
    );
  }
}
