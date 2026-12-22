import '../../../l10n/app_localizations.dart';
import '../../models/weight_history.dart';

/// [day]의 대표 체중과 앞선 기록의 차이. 견줄 것이 없으면 null이다.
/// 좋고 나쁨은 말하지 않는다.
String? weightChangeText(
  AppLocalizations l10n,
  WeightHistory weights,
  DateTime day, {
  required bool isToday,
}) {
  final weight = weights.on(day);
  final last = weights.before(day);
  if (weight == null || last == null) return null;

  // 화면에 보이는 0.1g 단위로 비교해야 숫자와 말이 어긋나지 않는다.
  final tenths = (weight.weight * 10).round() - (last.weight * 10).round();
  final diff = (tenths.abs() / 10).toStringAsFixed(1);
  final (same, more, less) =
      switch ((WeightHistory.isDayBefore(last.date, day), isToday)) {
    (true, true) => (
        l10n.records_sameAsYesterday,
        l10n.records_moreThanYesterday(diff),
        l10n.records_lessThanYesterday(diff),
      ),
    (true, false) => (
        l10n.calendar_sameAsDayBefore,
        l10n.calendar_moreThanDayBefore(diff),
        l10n.calendar_lessThanDayBefore(diff),
      ),
    (false, _) => (
        l10n.records_sameAsLast,
        l10n.records_moreThanLast(diff),
        l10n.records_lessThanLast(diff),
      ),
  };
  return switch (tenths.sign) { 0 => same, 1 => more, _ => less };
}
