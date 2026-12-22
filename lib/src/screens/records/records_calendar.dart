import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/daily_record.dart';
import '../../models/day_record.dart';
import '../../models/pet.dart';
import '../../models/weight_history.dart';
import '../../router/route_names.dart';
import '../../router/visit_summary_navigation.dart';
import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/records/records_calendar_view_model.dart';
import '../../widgets/perch/perch.dart';
import 'month_calendar.dart';

/// 기록 탭의 캘린더 (R1). [pet]이 오늘 체중을 재기 전에는 잠겨 있다 (R0).
///
/// 병원 방문 요약은 잠겨 있어도 열린다.
class RecordsCalendar extends ConsumerWidget {
  const RecordsCalendar({
    super.key,
    required this.pet,
    required this.weights,
    required this.onRecordWeight,
    required this.onRefresh,
  });

  final Pet pet;
  final WeightHistory weights;
  final VoidCallback onRecordWeight;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(recordsCalendarViewModelProvider);
    final calendar = ref.read(recordsCalendarViewModelProvider.notifier);
    final weighed = {for (final r in weights.records) r.date};

    if (ref.watch(calendarUnlockedProvider) != true) {
      final locked = _scrollable(
        Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(
              child: IgnorePointer(
                child: Opacity(
                  opacity: 0.3,
                  child: MonthCalendar(
                    month: view.month,
                    today: view.today,
                    selected: view.selected,
                    hasRecord: weighed.contains,
                  ),
                ),
              ),
            ),
            Center(child: _LockCard(name: pet.name, onWeigh: onRecordWeight)),
          ],
        ),
      );
      return Column(
        children: [
          Expanded(child: locked),
          // 급할 때 찾지 않게, 작은 화면에서도 스크롤 없이 보인다.
          const Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: _VisitSummaryRow(),
          ),
        ],
      );
    }

    AsyncValue<Map<DateTime, DayRecord>> recordsOf(DateTime day) => ref.watch(
          monthRecordsProvider(
            (petId: pet.id, month: DateTime(day.year, day.month)),
          ),
        );
    final shown = recordsOf(view.month).valueOrNull ?? const {};

    return LayoutBuilder(
      builder: (context, constraints) => Column(
        children: [
          Expanded(
            child: _scrollable(
              MonthCalendar(
                month: view.month,
                today: view.today,
                selected: view.selected,
                hasRecord: (day) =>
                    weighed.contains(day) || shown.containsKey(day),
                onSelect: calendar.select,
                onPreviousMonth: calendar.showPreviousMonth,
                onNextMonth: view.hasNextMonth ? calendar.showNextMonth : null,
              ),
              footer: const _VisitSummaryRow(),
            ),
          ),
          ConstrainedBox(
            // 큰 글씨에서도 달력을 다 가리지 않는다. 넘치면 안에서 스크롤한다.
            constraints: BoxConstraints(maxHeight: constraints.maxHeight / 2),
            child: _DaySummary(
              day: view.selected,
              today: view.today,
              weights: weights,
              records: recordsOf(view.selected),
              onOpen: () => _openDay(context, view.selected),
              onRetry: onRefresh,
            ),
          ),
        ],
      ),
    );
  }

  /// 자리: 날짜 상세 R2(#18)가 개편 전 화면을 대신한다. 옛 달력, 그래프, 하루 기록이
  /// 이 화면에 있다.
  void _openDay(BuildContext context, DateTime day) => context.pushNamed(
        RouteNames.weightDetail,
        queryParameters: {'date': day.toIso8601String().split('T').first},
      );

  Widget _scrollable(Widget calendar, {Widget? footer}) {
    return RefreshIndicator.adaptive(
      color: AppColors.brandPrimary,
      onRefresh: onRefresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                footer == null ? 0 : AppSpacing.md,
              ),
              child: Column(
                spacing: AppSpacing.sm,
                children: [
                  Expanded(child: calendar),
                  ?footer,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 잠긴 이유와 여는 방법.
class _LockCard extends StatelessWidget {
  const _LockCard({required this.name, required this.onWeigh});

  final String name;
  final VoidCallback onWeigh;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 310),
      child: PerchCard(
        outlined: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.md,
          children: [
            const PerchIcon(PerchIconData.lock, color: AppColors.textTertiary),
            Text(
              l10n.calendar_lockedMessage(name),
              textAlign: TextAlign.center,
              style: PerchText.body.copyWith(color: AppColors.textPrimary),
            ),
            IntrinsicWidth(
              child: PerchButton(
                label: l10n.calendar_weigh,
                size: PerchButtonSize.medium,
                onPressed: onWeigh,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 병원 방문 요약으로 가는 줄. 잠겨 있어도 보인다.
class _VisitSummaryRow extends StatelessWidget {
  const _VisitSummaryRow();

  @override
  Widget build(BuildContext context) {
    return PerchCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      onTap: () => openVisitSummary(context),
      child: Row(
        children: [
          Expanded(
            child: Text(
              AppLocalizations.of(context).report_vetSummary,
              style: PerchText.bodyS.copyWith(color: AppColors.textPrimary),
            ),
          ),
          const PerchIcon(
            PerchIconData.chevronRight,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}

/// 고른 날의 요약 (Figma "DayDetail" 접힘). 누르거나 위로 끌면 [onOpen]을 부른다.
class _DaySummary extends StatelessWidget {
  const _DaySummary({
    required this.day,
    required this.today,
    required this.weights,
    required this.records,
    required this.onOpen,
    required this.onRetry,
  });

  final DateTime day;
  final DateTime today;
  final WeightHistory weights;
  final AsyncValue<Map<DateTime, DayRecord>> records;
  final VoidCallback onOpen;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final record = records.valueOrNull?[day];
    final mood = record?.mood;
    final weight = _weightText(l10n);
    // 사료와 메모를 아직 모르면 기록이 없다고 하지 않는다.
    final isEmpty = weight == null &&
        record == null &&
        records.hasValue &&
        !records.hasError;
    final date = DateFormat.MMMEd(l10n.localeName).format(day);
    final bodyStyle = PerchText.bodyS.copyWith(color: AppColors.textSecondary);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: onOpen,
      onVerticalDragEnd: (drag) {
        if ((drag.primaryVelocity ?? 0) < 0) onOpen();
      },
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: AppRadius.sheet,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              const Center(child: SheetHandle()),
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      liveRegion: true,
                      child: Text(
                        isEmpty ? l10n.calendar_dayEmpty(date) : date,
                        style: PerchText.titleM.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  if (mood != null)
                    Image.asset(
                      'assets/images/mood/${mood.value}.png',
                      width: 24,
                      height: 24,
                      semanticLabel: _moodLabel(l10n, mood),
                    ),
                ],
              ),
              if (!isEmpty)
                Text(weight ?? l10n.calendar_noWeight, style: bodyStyle),
              if (record != null && _hasText(record))
                Text(
                  _recordText(l10n, record),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: bodyStyle,
                ),
              if (records.hasError)
                Row(
                  children: [
                    Expanded(
                      child: Text(l10n.calendar_loadFailed, style: bodyStyle),
                    ),
                    PerchButton.text(label: l10n.hc_retry, onPressed: onRetry),
                  ],
                ),
              PerchButton.secondary(
                label: l10n.calendar_openDay,
                size: PerchButtonSize.small,
                onPressed: onOpen,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 그날의 체중과 앞선 기록과의 차이. 좋고 나쁨은 말하지 않는다.
  String? _weightText(AppLocalizations l10n) {
    final weight = weights.on(day);
    if (weight == null) return null;
    final text = l10n.calendar_weight(weight.weight.toStringAsFixed(1));
    final last = weights.before(day);
    if (last == null) return text;

    // 화면에 보이는 0.1g 단위로 비교해야 숫자와 말이 어긋나지 않는다.
    final tenths = (weight.weight * 10).round() - (last.weight * 10).round();
    final diff = (tenths.abs() / 10).toStringAsFixed(1);
    final (same, more, less) = switch ((
      WeightHistory.isDayBefore(last.date, day),
      day == today,
    )) {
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
    return '$text · ${switch (tenths.sign) { 0 => same, 1 => more, _ => less }}';
  }

  static bool _hasText(DayRecord r) =>
      r.foodGrams != null || r.activityLevel != null || r.memo != null;

  static String _recordText(AppLocalizations l10n, DayRecord record) => [
        if (record.foodGrams case final grams?)
          grams > 0
              ? l10n.calendar_food(grams.toStringAsFixed(1))
              : l10n.calendar_foodRecorded,
        if (record.activityLevel case final level?)
          l10n.calendar_activity('$level'),
        if (record.memo case final memo?)
          l10n.calendar_memo(memo.replaceAll('\n', ' ')),
      ].join(' · ');

  /// 자리: 기운의 새 이름(쌩쌩해요~없어요)은 #12가 만든다. 그때 이것도 바꾼다.
  static String _moodLabel(AppLocalizations l10n, Mood mood) =>
      '${l10n.dailyRecord_mood}: ${switch (mood) {
        Mood.great => l10n.dailyRecord_moodGreat,
        Mood.good => l10n.dailyRecord_moodGood,
        Mood.normal => l10n.dailyRecord_moodNormal,
        Mood.bad => l10n.dailyRecord_moodBad,
        Mood.sick => l10n.dailyRecord_moodSick,
      }}';
}
