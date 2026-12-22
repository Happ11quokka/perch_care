import '../../../l10n/app_localizations.dart';
import '../../models/pet_birth.dart';

/// 새의 나이. 아는 만큼만 말하고, 생일을 모르면 null이다.
/// 진료용 요약의 `visit_summary_service._age`(서버)와 같은 규칙이다.
String? birdAgeText(AppLocalizations l10n, PetBirth? birth, DateTime today) {
  if (birth == null || birth.isAfter(today)) return null;
  // 이번 달에 태어난 것만 알면 가장 늦은 날이 아직 오지 않았다.
  final latest = birth.latest.isAfter(today) ? today : birth.latest;
  final youngest = _months(latest, today);
  final earliest = birth.earliest;

  if (birth.precision == BirthPrecision.approximate) {
    final from = youngest ~/ 12;
    if (earliest == null) return l10n.birdAge_yearsOrMore(from);
    final to = _months(earliest, today) ~/ 12;
    if (from == to) return l10n.birdAge_years(from);
    return from == 0
        ? l10n.birdAge_yearsUpTo(to)
        : l10n.birdAge_yearsBetween(from, to);
  }

  final days = DateTime.utc(today.year, today.month, today.day)
      .difference(DateTime.utc(latest.year, latest.month, latest.day))
      .inDays;
  if (birth.precision == BirthPrecision.day && days < 100) {
    return l10n.birdAge_days(days);
  }
  if (youngest == 0) return l10n.birdAge_underMonth;
  return youngest < 12
      ? l10n.birdAge_months(youngest)
      : l10n.birdAge_years(youngest ~/ 12);
}

/// 태어난 날부터 꽉 채운 개월 수.
int _months(DateTime from, DateTime to) {
  final months = (to.year - from.year) * 12 + to.month - from.month;
  return to.day < from.day ? months - 1 : months;
}
