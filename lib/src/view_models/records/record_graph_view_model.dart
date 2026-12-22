import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/meal.dart';
import 'records_calendar_view_model.dart';
import 'records_home_view_model.dart';

/// 그래프가 보여 주는 기간. 체중과 사료가 함께 쓴다.
enum GraphPeriod {
  week(7),
  month(30),
  all(null);

  const GraphPeriod(this.days);

  final int? days;

  /// [day]가 들어 있는 기간.
  ///
  /// 오늘부터 거꾸로 같은 길이로 나눈 구간이라, 그래프에서 다른 날을 골라도 구간이
  /// 움직이지 않는다. 전체는 [first]부터 오늘까지다.
  GraphRange rangeOf(DateTime day, {required DateTime today, DateTime? first}) {
    final length = days;
    if (length != null) {
      final back = daysBetween(day, today) ~/ length * length;
      return (
        start: _addDays(today, -back - length + 1),
        end: _addDays(today, -back),
      );
    }
    // 기록이 며칠뿐이어도 한 주는 보여 준다.
    final week = _addDays(today, 1 - DateTime.daysPerWeek);
    return (
      start: [week, day, ?first].reduce((a, b) => a.isBefore(b) ? a : b),
      end: today,
    );
  }
}

/// 두 날을 모두 포함한다.
typedef GraphRange = ({DateTime start, DateTime end});

/// 서머타임이 있는 곳에서도 하루가 24시간이 되게 UTC로 센다.
int daysBetween(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day)
        .difference(DateTime.utc(a.year, a.month, a.day))
        .inDays;

DateTime _addDays(DateTime day, int days) =>
    DateTime(day.year, day.month, day.day + days);

/// 한 기간의 하루 값. 기록이 없는 날은 [values]에 없다.
class RecordGraph {
  RecordGraph({
    required this.period,
    required this.range,
    required this.values,
    this.unknownDays = const {},
    this.isLoading = false,
    this.hasFailed = false,
  });

  final GraphPeriod period;
  final GraphRange range;

  /// 날짜순이다.
  final Map<DateTime, double> values;

  /// 기록은 있지만 값을 모르는 날. 준 양만 적은 사료다.
  final Set<DateTime> unknownDays;

  /// 아직 못 받았거나 받지 못한 날이 있다. 비어 있는 날을 기록이 없다고 할 수 없다.
  final bool isLoading;
  final bool hasFailed;

  int get totalDays => daysBetween(range.start, range.end) + 1;

  /// 긴 기간은 날마다 그리면 뭉개져서 흐름이 보이지 않는다. 한 주씩 묶어, 기록한 날만의
  /// 평균을 그 주의 가운데 날에 둔다. 기록이 없는 주는 없다. 짧은 기간이면 null이다.
  late final Map<DateTime, double>? weeklyAverages = () {
    if (totalDays <= _dailyLimit) return null;
    final weeks = <int, List<double>>{};
    for (final MapEntry(key: day, value: value) in values.entries) {
      (weeks[daysBetween(day, range.end) ~/ DateTime.daysPerWeek] ??= [])
          .add(value);
    }
    return {
      for (final MapEntry(key: back, value: week) in weeks.entries)
        _addDays(range.end, -back * DateTime.daysPerWeek - 3):
            week.reduce((a, b) => a + b) / week.length,
    };
  }();

  static const _dailyLimit = 120;

  late final double low = values.values.reduce((a, b) => a < b ? a : b);
  late final double high = values.values.reduce((a, b) => a > b ? a : b);

  /// 값을 아는 날만의 하루 평균.
  late final double average =
      values.values.reduce((a, b) => a + b) / values.length;
}

final graphPeriodProvider =
    StateProvider.autoDispose<GraphPeriod>((ref) => GraphPeriod.week);

final _weightsByDayProvider = Provider.autoDispose<Map<DateTime, double>>(
  (ref) =>
      ref
          .watch(
            recordsHomeViewModelProvider.select((h) => h.valueOrNull?.weights),
          )
          ?.byDay ??
      const {},
);

/// 체중을 잰 날 수.
final weighedDaysProvider = Provider.autoDispose<int>(
  (ref) => ref.watch(_weightsByDayProvider).length,
);

/// 고른 날이 들어 있는 기간의 하루 대표 체중. 기록을 읽기 전이면 null이다.
final weightGraphProvider =
    Provider.autoDispose.family<RecordGraph?, DateTime>((ref, day) {
  final today = ref.watch(
    recordsHomeViewModelProvider.select((h) => h.valueOrNull?.today),
  );
  if (today == null) return null;
  final days = ref.watch(_weightsByDayProvider);
  final period = ref.watch(graphPeriodProvider);
  final range = period.rangeOf(day, today: today, first: days.keys.firstOrNull);
  return RecordGraph(period: period, range: range, values: _within(days, range));
});

/// 고른 날이 들어 있는 기간의 하루에 먹은 양. 기록을 읽기 전이면 null이다.
///
/// 주와 월은 달력이 받은 달을 함께 쓰고, 전체만 하루 합계를 따로 받는다. 받지 못한
/// 날은 기기에 있는 최근 끼니로 채운다.
final foodGraphProvider =
    Provider.autoDispose.family<RecordGraph?, DateTime>((ref, day) {
  final home = ref.watch(recordsHomeViewModelProvider).valueOrNull;
  final petId = home?.pet?.id;
  if (home == null || petId == null) return null;
  final period = ref.watch(graphPeriodProvider);
  final recent = home.meals.eatenByDay;

  final List<AsyncValue<Object?>> sources;
  final Map<DateTime, double?> days;
  if (period == GraphPeriod.all) {
    final totals = ref.watch(foodTotalsProvider(petId));
    sources = [totals];
    days = totals.valueOrNull ?? recent;
  } else {
    final range = period.rangeOf(day, today: home.today);
    sources = [];
    days = {};
    for (var month = DateTime(range.start.year, range.start.month);
        !month.isAfter(range.end);
        month = DateTime(month.year, month.month + 1)) {
      final records =
          ref.watch(monthRecordsProvider((petId: petId, month: month)));
      sources.add(records);
      if (records.valueOrNull case final loaded?) {
        for (final MapEntry(key: day, value: record) in loaded.entries) {
          if (record.meals.isNotEmpty) days[day] = Meal.eaten(record.meals);
        }
      } else {
        for (final MapEntry(key: day, value: grams) in recent.entries) {
          if (day.year == month.year && day.month == month.month) {
            days[day] = grams;
          }
        }
      }
    }
  }

  final sorted = days.keys.toList()..sort();
  final range =
      period.rangeOf(day, today: home.today, first: sorted.firstOrNull);
  return RecordGraph(
    period: period,
    range: range,
    values: _within({for (final d in sorted) d: ?days[d]}, range),
    unknownDays: {
      for (final d in sorted)
        if (days[d] == null && _isIn(range, d)) d,
    },
    isLoading: sources.any((s) => s.isLoading && !s.hasValue),
    hasFailed: sources.any((s) => s.hasError && !s.isLoading),
  );
});

bool _isIn(GraphRange range, DateTime day) =>
    !day.isBefore(range.start) && !day.isAfter(range.end);

Map<DateTime, double> _within(Map<DateTime, double> days, GraphRange range) => {
      for (final MapEntry(key: day, value: value) in days.entries)
        if (_isIn(range, day)) day: value,
    };
