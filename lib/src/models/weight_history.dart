import 'dart:collection';

import 'weight_record.dart';

/// 다이얼의 시작값이 어디서 왔는지.
enum WeightStartBasis {
  /// 같은 날 먼저 잰 값
  sameDay,

  /// 바로 전날의 대표값
  dayBefore,

  /// 그보다 앞선 날의 대표값
  earlier,

  /// 앞선 기록이 없어 품종으로 정한 값
  none,
}

typedef WeightStart = ({double weight, WeightStartBasis basis});

/// 한 새의 체중 기록을 날짜로 찾아본다.
class WeightHistory {
  const WeightHistory([this.records = const [], this.complete = false]);

  final List<WeightRecord> records;

  /// 서버의 기록까지 받은 이력인지. false면 앞선 기록이 이 휴대폰에만 없을 수 있다.
  final bool complete;

  /// 옛 앱이 저장한 0 이하의 값은 잰 체중이 아니다. [on]으로는 보이고 지울 수 있지만,
  /// 다른 날과 견주거나 그래프로 그리지 않는다.
  Iterable<WeightRecord> get _measured => records.where((r) => r.weight > 0);

  bool get isEmpty => records.isEmpty;

  /// 그날의 대표값. 기록이 없으면 null.
  WeightRecord? on(DateTime day) =>
      representative(records.where((r) => _sameDay(r.date, day)));

  /// 잰 날과 그날의 대표 체중. 날짜순이다.
  Map<DateTime, double> get byDay {
    final days = SplayTreeMap<DateTime, List<WeightRecord>>();
    for (final r in _measured) {
      (days[DateTime(r.date.year, r.date.month, r.date.day)] ??= []).add(r);
    }
    return {
      for (final MapEntry(key: day, value: all) in days.entries)
        day: representative(all)!.weight,
    };
  }

  /// 그날의 모든 측정. 시각 순이고 시각 모름은 맨 뒤다.
  List<WeightRecord> allOn(DateTime day) =>
      [...records.where((r) => _sameDay(r.date, day))]
        ..sort((a, b) => _minutes(a) - _minutes(b));

  /// [day]보다 뒤의 가장 가까운 날의 대표값.
  WeightRecord? after(DateTime day) {
    DateTime? next;
    for (final r in _measured) {
      if (r.date.isAfter(day) && (next == null || r.date.isBefore(next))) {
        next = r.date;
      }
    }
    return next == null ? null : on(next);
  }

  /// [day]보다 앞선 가장 가까운 날의 대표값.
  WeightRecord? before(DateTime day) {
    final start = DateTime(day.year, day.month, day.day);
    DateTime? latest;
    for (final r in _measured) {
      if (r.date.isBefore(start) &&
          (latest == null || r.date.isAfter(latest))) {
        latest = r.date;
      }
    }
    return latest == null ? null : on(latest);
  }

  /// 가장 최근 날의 대표값.
  WeightRecord? get latest => _measured.isEmpty
      ? null
      : on(_measured.map((r) => r.date).reduce((a, b) => a.isAfter(b) ? a : b));

  /// [day]의 체중을 입력할 때 다이얼이 시작할 값.
  WeightStart startFor(DateTime day, {double? breedWeight}) {
    final today = on(day);
    if (today != null && today.weight > 0) {
      return (weight: today.weight, basis: WeightStartBasis.sameDay);
    }
    final last = before(day);
    if (last == null) {
      return (
        weight: breedWeight ?? _unknownBreedWeight,
        basis: WeightStartBasis.none,
      );
    }
    return (
      weight: last.weight,
      basis: isDayBefore(last.date, day)
          ? WeightStartBasis.dayBefore
          : WeightStartBasis.earlier,
    );
  }

  /// 품종을 모르는 새의 첫 기록. 집에서 기르는 작은 앵무의 흔한 무게다.
  static const double _unknownBreedWeight = 50;

  static bool isDayBefore(DateTime date, DateTime day) =>
      _sameDay(date, DateTime(day.year, day.month, day.day - 1));

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// 같은 날 기록에서 하루 대표값을 고른다.
  ///
  /// 직접 잰 값 중 가장 늦은 값, 없으면 쉼터의 첫 값이다. 시각 모름은 마지막으로
  /// 저장한 것일 때만 고른다. 서버 `weight_service._representative`와 같은 규칙이다.
  /// 오프라인에서도 바로 보여 주려고 앱에도 둔다. 한쪽을 바꾸면 함께 바꾼다.
  static WeightRecord? representative(Iterable<WeightRecord> all) {
    if (all.isEmpty) return null;
    final measured = all.where((r) => r.weight > 0);
    final day = measured.isEmpty ? all : measured;
    final manual = day.where((r) => r.source == 'manual');
    if (manual.isEmpty) {
      return day.reduce((a, b) => _minutes(b) < _minutes(a) ? b : a);
    }
    final lastSaved = manual.reduce((a, b) => _savedLater(a, b) ? a : b);
    if (!lastSaved.hasTime) return lastSaved;
    return manual.where((r) => r.hasTime).reduce((a, b) {
      final gap = _minutes(a) - _minutes(b);
      return gap > 0 || (gap == 0 && _savedLater(a, b)) ? a : b;
    });
  }

  /// 시각 모름은 쉼터 측정에서 맨 뒤로 본다.
  static int _minutes(WeightRecord r) =>
      r.hasTime ? r.recordedHour! * 60 + r.recordedMinute! : 24 * 60;

  /// [a]가 목록에서 [b]보다 앞에 있을 때, 더 나중에 저장됐는지.
  static bool _savedLater(WeightRecord a, WeightRecord b) =>
      a.createdAt != null &&
      b.createdAt != null &&
      a.createdAt!.isAfter(b.createdAt!);
}
