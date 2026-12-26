import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';

/// 월 달력 카드 (R1). 높이가 남으면 주 사이가 벌어진다.
class MonthCalendar extends StatelessWidget {
  const MonthCalendar({
    super.key,
    required this.month,
    required this.today,
    required this.selected,
    required this.hasRecord,
    this.onSelect,
    this.onPreviousMonth,
    this.onNextMonth,
  });

  /// 보여 줄 달의 1일.
  final DateTime month;
  final DateTime today;
  final DateTime selected;
  final bool Function(DateTime day) hasRecord;
  final ValueChanged<DateTime>? onSelect;
  final VoidCallback? onPreviousMonth;

  /// null이면 다음 달 화살표가 흐려진다.
  final VoidCallback? onNextMonth;

  /// 1일 앞의 빈칸. 일요일부터 시작한다.
  static int _leading(DateTime month) =>
      DateTime(month.year, month.month).weekday % DateTime.daysPerWeek;

  static int weeksIn(DateTime month) =>
      weekOf(DateTime(month.year, month.month + 1, 0)) + 1;

  /// [day]가 그 달의 몇째 줄인지. 0부터 센다.
  static int weekOf(DateTime day) =>
      (_leading(day) + day.day - 1) ~/ DateTime.daysPerWeek;

  static const double bottomPadding = AppSpacing.lg;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    final leading = _leading(month);
    final weeks = weeksIn(month);

    return PerchCard(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        bottomPadding,
      ),
      // 일곱 칸은 폭이 정해져 있어 글자가 끝없이 커질 수 없다.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.4,
        child: Column(
          children: [
            Row(
              children: [
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Semantics(
                    header: true,
                    liveRegion: true,
                    child: Text(
                      material.formatMonthYear(month),
                      style: PerchText.titleS.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
                _MonthButton(
                  icon: PerchIconData.monthPrev,
                  label: l10n.a11y_previousMonth,
                  onTap: onPreviousMonth,
                ),
                _MonthButton(
                  icon: PerchIconData.monthNext,
                  label: l10n.a11y_nextMonth,
                  onTap: onNextMonth,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            const WeekdayHeader(),
            const SizedBox(height: AppSpacing.lg),
            for (var week = 0; week < weeks; week++)
              Expanded(
                child: Row(
                  children: [
                    for (var i = 0; i < DateTime.daysPerWeek; i++)
                      Expanded(child: _day(week * 7 + i - leading + 1)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _day(int number) {
    final day = DateTime(month.year, month.month, number);
    if (day.month != month.month) return const SizedBox.shrink();
    final isFuture = day.isAfter(today);
    return CalendarDay(
      day: day,
      isToday: day == today,
      isFuture: isFuture,
      isSelected: day == selected,
      hasRecord: !isFuture && hasRecord(day),
      onTap: isFuture || onSelect == null ? null : () => onSelect!(day),
    );
  }
}

/// 일요일부터 시작하는 요일 줄.
class WeekdayHeader extends StatelessWidget {
  const WeekdayHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Row(
        children: [
          for (final weekday in MaterialLocalizations.of(context).narrowWeekdays)
            Expanded(
              child: Text(
                weekday,
                textAlign: TextAlign.center,
                style: PerchText.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MonthButton extends StatelessWidget {
  const _MonthButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final PerchIconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox.square(
          dimension: 44,
          child: Center(
            child: PerchIcon(
              icon,
              color: onTap == null
                  ? AppColors.textDisabled
                  : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

/// 달력의 날짜 한 칸 (Figma "CalendarDay"). [onTap]이 null이면 고를 수 없다.
class CalendarDay extends StatelessWidget {
  const CalendarDay({
    super.key,
    required this.day,
    required this.isToday,
    required this.isFuture,
    required this.isSelected,
    required this.hasRecord,
    required this.onTap,
  });

  final DateTime day;
  final bool isToday;
  final bool isFuture;
  final bool isSelected;
  final bool hasRecord;
  final VoidCallback? onTap;

  static const double minHeight = 52;

  @override
  Widget build(BuildContext context) {
    final Color color;
    if (isSelected) {
      color = AppColors.onBrandPrimary;
    } else if (isFuture) {
      color = AppColors.textDisabled;
    } else if (isToday) {
      color = AppColors.brandTextOnLight;
    } else {
      color = hasRecord ? AppColors.textPrimary : AppColors.textSecondary;
    }
    final date = MaterialLocalizations.of(context).formatFullDate(day);

    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      selected: isSelected,
      label: hasRecord
          ? '$date, ${AppLocalizations.of(context).calendar_dayRecorded}'
          : date,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        excludeFromSemantics: onTap == null,
        child: ExcludeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: minHeight),
            child: Center(
              heightFactor: 1,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: isSelected
                        ? const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: AppColors.brandGradient,
                          )
                        : null,
                    child: Text(
                      '${day.day}',
                      style: (hasRecord || isSelected || isToday
                              ? PerchText.label
                              : PerchText.bodyS)
                          .copyWith(color: color),
                    ),
                  ),
                  // 점이 없는 날에도 자리를 지켜 숫자 높이가 같다.
                  Container(
                    width: 5,
                    height: 5,
                    margin: const EdgeInsets.only(top: 1),
                    decoration: hasRecord
                        ? const BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.brandPrimary,
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
