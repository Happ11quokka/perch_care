import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/records/record_graph_view_model.dart';
import '../../widgets/perch/perch.dart';
import '../../widgets/record_chart.dart';
import '../food/nutrient_text.dart';

/// 그래프의 기간. 어느 카드에서 바꿔도 체중과 사료가 같은 기간을 보여 준다.
class GraphPeriodToggle extends ConsumerWidget {
  const GraphPeriodToggle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: l10n.graph_periodLabel,
      child: PerchSegment<GraphPeriod>(
        style: PerchSegmentStyle.period,
        items: [
          PerchSegmentItem(value: GraphPeriod.week, label: l10n.graph_week),
          PerchSegmentItem(value: GraphPeriod.month, label: l10n.graph_month),
          PerchSegmentItem(value: GraphPeriod.all, label: l10n.graph_all),
        ],
        selected: ref.watch(graphPeriodProvider),
        onChanged: (period) =>
            ref.read(graphPeriodProvider.notifier).state = period,
      ),
    );
  }
}

/// 체중을 이만큼 쟀을 때부터 선으로 잇는다. 건강 상태가 평소와 비교하기 시작하는
/// 기록 수(`health_model.py`의 `records_wanted`)와 같다.
const recordsForTrend = 4;

/// 기간 체중 그래프.
class WeightGraph extends ConsumerWidget {
  const WeightGraph({
    super.key,
    required this.day,
    required this.petName,
    required this.onSelectDay,
  });

  final DateTime day;
  final String petName;
  final ValueChanged<DateTime> onSelectDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final graph = ref.watch(weightGraphProvider(day));
    final weighedDays = ref.watch(weighedDaysProvider);
    if (graph == null) return const SizedBox.shrink();

    // 왜 선이 없는지 그래프 바로 아래에서 알린다. 한 번도 재지 않았으면 이 글만 있다.
    final quiet = PerchText.bodyS.copyWith(color: AppColors.textSecondary);
    final needed = recordsForTrend - weighedDays;
    final below = needed > 0
        ? Text(
            l10n.graph_needForTrend(needed),
            textAlign: weighedDays == 0 ? null : TextAlign.center,
            style: quiet,
          )
        : RecordedDaysText(
            days: weighedDays,
            sentence: (days) => l10n.graph_weightTotal(petName, days),
          );
    if (weighedDays == 0) return below;

    final values = graph.values;
    final recorded = l10n.graph_recorded(graph.totalDays, values.length);
    final (:start, :end) = _dates(l10n, graph.range);
    final weekly = graph.weeklyAverages != null;
    final String caption;
    final String spoken;
    if (values.isEmpty) {
      caption = [l10n.graph_dates(start, end), l10n.graph_weightEmpty]
          .join(' · ');
      spoken = caption;
    } else {
      final (low, high) = (_weight(graph.low), _weight(graph.high));
      caption = [
        l10n.graph_dates(start, end),
        recorded,
        low == high ? '${low}g' : l10n.bodyShape_range(low, high),
        if (weekly) l10n.graph_weekly,
      ].join(' · ');
      final summary = l10n.graph_weightSpoken(
        l10n.graph_datesSpoken(start, end),
        recorded,
        _weight(values.values.first),
        _weight(values.values.last),
        low,
        high,
      );
      spoken = weekly ? '$summary. ${l10n.graph_weekly}' : summary;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        _Summarized(
          label: spoken,
          caption: caption,
          chart: RecordChart(
            days: values,
            start: graph.range.start,
            end: graph.range.end,
            selected: day,
            unit: (weight) => '${_weight(weight)}g',
            weeklyAverages: graph.weeklyAverages,
            drawLine: needed <= 0,
            joinWithin: DateTime.daysPerWeek,
            onSelectDay: onSelectDay,
          ),
        ),
        below,
      ],
    );
  }

  static String _weight(double grams) => grams.toStringAsFixed(1);
}

/// 기간 사료 그래프. 한 주는 디자인(R2)의 막대, 더 긴 기간은 체중과 같은 모양이다.
class FoodGraph extends ConsumerWidget {
  const FoodGraph({
    super.key,
    required this.day,
    required this.onSelectDay,
    required this.onRetry,
  });

  final DateTime day;
  final ValueChanged<DateTime> onSelectDay;
  /// null이면 버튼을 두지 않는다.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final graph = ref.watch(foodGraphProvider(day));
    if (graph == null) return const SizedBox.shrink();

    final values = graph.values;
    final unknown = graph.unknownDays.length;
    final (:start, :end) = _dates(l10n, graph.range);
    final summary = [
      if (values.isNotEmpty)
        l10n.graph_foodAverage(values.length, _grams(graph.average)),
      if (unknown > 0)
        values.isEmpty
            ? l10n.graph_foodOnlyUnknown
            : l10n.graph_foodUnknown(unknown),
      if (values.isNotEmpty && graph.weeklyAverages != null) l10n.graph_weekly,
      if (graph.isLoading)
        l10n.graph_foodLoading
      else if (graph.hasFailed)
        l10n.graph_foodFailed
      else if (values.isEmpty && unknown == 0)
        l10n.graph_foodEmpty,
    ].join(' · ');
    final spokenDates = l10n.graph_datesSpoken(start, end);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Summarized(
          label: values.isEmpty
              ? l10n.graph_foodSpokenShort(spokenDates, summary)
              : l10n.graph_foodSpoken(
                  spokenDates,
                  summary,
                  _grams(graph.low),
                  _grams(graph.high),
                ),
          caption: l10n.graph_dates(start, end),
          summary: summary,
          chart: graph.period == GraphPeriod.week
              ? _FoodBars(graph: graph, selected: day, onSelectDay: onSelectDay)
              : RecordChart(
                  days: values,
                  start: graph.range.start,
                  end: graph.range.end,
                  selected: day,
                  unit: (grams) => '${_grams(grams)}g',
                  weeklyAverages: graph.weeklyAverages,
                  fromZero: true,
                  onSelectDay: onSelectDay,
                ),
        ),
        if (graph.hasFailed && !graph.isLoading && onRetry != null)
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              PerchButton.text(label: l10n.hc_retry, onPressed: onRetry),
            ],
          ),
      ],
    );
  }

  static String _grams(double grams) => trimmedNumber(grams, 1);
}

/// 그래프와 그 아래 설명. 화면 낭독기는 [label] 하나로 읽는다. 날짜는 위의 한 주
/// 달력에서 고를 수 있다.
class _Summarized extends StatelessWidget {
  const _Summarized({
    required this.label,
    required this.caption,
    this.summary,
    required this.chart,
  });

  final String label;
  final String caption;

  /// [caption] 줄의 오른쪽. 자리가 모자라면 다음 줄로 내려간다.
  final String? summary;
  final Widget chart;

  @override
  Widget build(BuildContext context) {
    final style = PerchText.caption.copyWith(color: AppColors.textSecondary);
    return Semantics(
      container: true,
      label: label,
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.sm,
              children: [
                Text(caption, style: style),
                if (summary case final summary?) Text(summary, style: style),
              ],
            ),
            chart,
          ],
        ),
      ),
    );
  }
}

/// 올해가 아닌 날이 있으면 두 날짜 모두 해를 붙인다.
({String start, String end}) _dates(AppLocalizations l10n, GraphRange range) {
  final format = range.start.year == range.end.year &&
          range.end.year == DateTime.now().year
      ? DateFormat.MMMd(l10n.localeName)
      : DateFormat.yMMMd(l10n.localeName);
  return (start: format.format(range.start), end: format.format(range.end));
}

/// 한 주의 먹은 양. 기록이 없는 날은 옅은 자리만, 먹은 양을 모르는 날은 물음표다.
class _FoodBars extends StatelessWidget {
  const _FoodBars({
    required this.graph,
    required this.selected,
    required this.onSelectDay,
  });

  final RecordGraph graph;
  final DateTime selected;
  final ValueChanged<DateTime> onSelectDay;

  static const double _maxHeight = 32;

  @override
  Widget build(BuildContext context) {
    final start = graph.range.start;
    return Row(
      children: [
        for (var i = 0; i < graph.totalDays; i++)
          Expanded(
            child: _bar(DateTime(start.year, start.month, start.day + i)),
          ),
      ],
    );
  }

  Widget _bar(DateTime day) {
    final isSelected = day == selected;
    final color = isSelected ? AppColors.textPrimary : AppColors.textTertiary;
    final textStyle = PerchText.caption.copyWith(
      color: isSelected ? AppColors.textPrimary : AppColors.textSecondary,
      fontWeight: isSelected ? FontWeight.w600 : null,
    );
    final grams = graph.values[day];
    final Widget mark;
    if (graph.unknownDays.contains(day)) {
      mark = Text('?', style: textStyle);
    } else if (grams == 0) {
      mark = Text('0', style: textStyle);
    } else {
      mark = Container(
        width: 12,
        height: grams == null ? 3 : 4 + (_maxHeight - 4) * grams / graph.high,
        decoration: BoxDecoration(
          color: grams == null ? AppColors.lineDefault : color,
          borderRadius: AppRadius.radiusFull,
        ),
      );
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: isSelected ? null : () => onSelectDay(day),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Column(
          spacing: AppSpacing.xs,
          children: [
            SizedBox(
              height: _maxHeight,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: FittedBox(fit: BoxFit.scaleDown, child: mark),
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('${day.day}', style: textStyle),
            ),
          ],
        ),
      ),
    );
  }
}
