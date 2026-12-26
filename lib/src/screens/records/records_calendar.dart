import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/day_record.dart';
import '../../models/pet.dart';
import '../../models/weight_history.dart';
import '../../router/visit_summary_navigation.dart';
import '../../theme/colors.dart';
import '../../theme/large_text.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/records/day_detail_view_model.dart';
import '../../view_models/records/records_calendar_view_model.dart';
import '../../widgets/bird_art.dart';
import '../../widgets/perch/perch.dart';
import 'day_detail.dart';
import 'day_record_actions.dart';
import 'month_calendar.dart';
import 'mood_text.dart';
import 'weight_change_text.dart';

/// 기록 탭의 캘린더 (R1). [pet]이 오늘 체중을 재기 전에는 잠겨 있다 (R0). 고른 날을
/// 펼치면 [DayDetailView]가 된다 (R2).
///
/// 병원 방문 요약과 주간 요약 알림으로 연 그래프는 잠겨 있어도 열린다.
class RecordsCalendar extends ConsumerWidget {
  const RecordsCalendar({
    super.key,
    required this.pet,
    required this.weights,
    required this.onRecordWeight,
    required this.onUnlock,
    required this.onRefresh,
  });

  final Pet pet;
  final WeightHistory weights;
  final VoidCallback onRecordWeight;

  /// 잠긴 캘린더를 여는 체중을 잰다.
  final VoidCallback onUnlock;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(recordsCalendarViewModelProvider);
    final calendar = ref.read(recordsCalendarViewModelProvider.notifier);
    final weighed = {for (final r in weights.records) r.date};

    if (ref.watch(calendarUnlockedProvider) != true &&
        view.graphPetId != pet.id) {
      final locked = LayoutBuilder(
        builder: (context, constraints) => _refreshable([
          SliverPadding(
            padding: _padding,
            sliver: SliverToBoxAdapter(
              child: _LockedLayout(
                today: view.today,
                viewHeight: constraints.maxHeight - _padding.vertical,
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
                  _LockCard(name: pet.name, onWeigh: onUnlock),
                ],
              ),
            ),
          ),
        ]),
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

    // 한 주는 두 달에 걸칠 수 있다.
    final shownMonths = view.isOpen
        ? {
            for (final day in WeekStrip.daysOf(view.selected))
              if (!day.isAfter(view.today)) DateTime(day.year, day.month),
          }
        : {view.month};
    final recorded = {
      for (final month in shownMonths)
        ...?ref
            .watch(monthRecordsProvider((petId: pet.id, month: month)))
            .valueOrNull
            ?.keys,
    };
    bool hasRecord(DateTime day) =>
        weighed.contains(day) || recorded.contains(day);
    final detail = ref.watch(dayDetailProvider(view.selected));
    if (detail == null) return const SizedBox.shrink();
    final actions = DayRecordActions(context, ref, pet: pet, detail: detail);

    if (view.isOpen) {
      return DayDetailView(
        detail: detail,
        actions: actions,
        hasRecord: hasRecord,
        onSelectDay: calendar.select,
        onAddTodayWeight: onRecordWeight,
        onRetry: onRefresh,
        onClose: calendar.close,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) => Column(
        children: [
          Expanded(
            child: _refreshable([
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: _padding.copyWith(bottom: AppSpacing.md),
                  child: Column(
                    spacing: AppSpacing.sm,
                    children: [
                      Expanded(
                        child: MonthCalendar(
                          month: view.month,
                          today: view.today,
                          selected: view.selected,
                          hasRecord: hasRecord,
                          onSelect: calendar.select,
                          onPreviousMonth: calendar.showPreviousMonth,
                          onNextMonth:
                              view.hasNextMonth ? calendar.showNextMonth : null,
                        ),
                      ),
                      const _VisitSummaryRow(),
                    ],
                  ),
                ),
              ),
            ]),
          ),
          ConstrainedBox(
            // 큰 글씨에서도 달력을 다 가리지 않는다. 넘치면 안에서 스크롤한다.
            constraints: BoxConstraints(maxHeight: constraints.maxHeight / 2),
            child: _DaySummary(
              detail: detail,
              breedKey: pet.breedKey,
              onOpen: () => calendar.open(view.selected),
              // 상세를 먼저 펼쳐야 시트를 닫아도 사료와 메모를 더할 수 있다.
              onAdd: () {
                calendar.open(view.selected);
                actions.addPastWeight();
              },
              onRetry: onRefresh,
            ),
          ),
        ],
      ),
    );
  }

  static const _padding = EdgeInsets.fromLTRB(
    AppSpacing.lg,
    AppSpacing.sm,
    AppSpacing.lg,
    0,
  );

  Widget _refreshable(List<Widget> slivers) {
    return RefreshIndicator.adaptive(
      color: AppColors.brandPrimary,
      onRefresh: onRefresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: slivers,
      ),
    );
  }
}

/// 비치는 달력 위에 잠김 안내를 놓는다. 자식은 달력, 안내의 순서다.
///
/// 안내는 오늘이 있는 주를 가리지 않는다. 그 주의 아래에 두고, 화면에 다 들어가지
/// 않으면 위에 둔다. 위에도 자리가 모자라면 달력을 내린다. 어디에 두든 안내의 버튼이
/// 먼저 보인다.
class _LockedLayout extends MultiChildRenderObjectWidget {
  const _LockedLayout({
    required this.today,
    required this.viewHeight,
    required super.children,
  });

  final DateTime today;

  /// 스크롤하지 않고 보이는 높이.
  final double viewHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderLockedLayout(today, viewHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderLockedLayout renderObject,
  ) =>
      renderObject
        ..today = today
        ..viewHeight = viewHeight;
}

class _RenderLockedLayout extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, MultiChildLayoutParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, MultiChildLayoutParentData> {
  _RenderLockedLayout(this._today, this._viewHeight);

  DateTime _today;
  set today(DateTime value) {
    if (value == _today) return;
    _today = value;
    markNeedsLayout();
  }

  double _viewHeight;
  set viewHeight(double value) {
    if (value == _viewHeight) return;
    _viewHeight = value;
    markNeedsLayout();
  }

  /// 디자인(R0)의 달력 높이.
  static const double _calendarHeight = 443;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! MultiChildLayoutParentData) {
      child.parentData = MultiChildLayoutParentData();
    }
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final calendar = firstChild!;
    final card = lastChild!
      ..layout(BoxConstraints(maxWidth: width), parentUsesSize: true);

    // 달력은 남는 높이를 주마다 똑같이 나눈다.
    final least = calendar.getMinIntrinsicHeight(width);
    final height = math.max(least, math.min(_viewHeight, _calendarHeight));
    calendar.layout(BoxConstraints.tightFor(width: width, height: height));
    final weeks = MonthCalendar.weeksIn(_today);
    final week = CalendarDay.minHeight + (height - least) / weeks;
    final weekBottom = height -
        MonthCalendar.bottomPadding -
        (weeks - 1 - MonthCalendar.weekOf(_today)) * week;
    final weekTop = weekBottom - week;

    var cardTop = weekBottom;
    var calendarTop = 0.0;
    if (cardTop + card.size.height > _viewHeight) {
      cardTop = math.max(
        0,
        math.min(weekTop, _viewHeight) - card.size.height,
      );
      calendarTop = math.max(0, card.size.height - weekTop);
    }
    _place(calendar, Offset(0, calendarTop));
    _place(card, Offset((width - card.size.width) / 2, cardTop));
    size = constraints.constrain(
      Size(
        width,
        math.max(calendarTop + height, cardTop + card.size.height),
      ),
    );
  }

  static void _place(RenderBox child, Offset offset) =>
      (child.parentData! as MultiChildLayoutParentData).offset = offset;

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);
}

/// 잠긴 이유와 여는 방법.
class _LockCard extends StatelessWidget {
  const _LockCard({required this.name, required this.onWeigh});

  final String name;
  final VoidCallback onWeigh;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // 글자가 크면 작은 화면에서도 버튼까지 보이게 줄인다.
    final compact = usesLargeText(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 310),
      child: PerchCard(
        outlined: true,
        padding: EdgeInsets.all(compact ? AppSpacing.md : AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: compact ? AppSpacing.sm : AppSpacing.md,
          children: [
            if (!compact)
              const PerchIcon(
                PerchIconData.lock,
                color: AppColors.textSecondary,
              ),
            Text(
              l10n.calendar_lockedMessage(name),
              textAlign: TextAlign.center,
              style: (compact ? PerchText.bodyS : PerchText.body)
                  .copyWith(color: AppColors.textPrimary),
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
    required this.detail,
    required this.breedKey,
    required this.onOpen,
    required this.onAdd,
    required this.onRetry,
  });

  final DayDetail detail;
  final String? breedKey;
  final VoidCallback onOpen;

  /// 빈 날에 기록을 더한다.
  final VoidCallback onAdd;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final record = detail.record;
    final mood = record.mood;
    final isEmpty = detail.isEmpty;
    final failed = detail.knowledge == DayKnowledge.failed;
    final date = DateFormat.MMMEd(l10n.localeName).format(detail.day);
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
              Semantics(
                container: true,
                header: true,
                button: true,
                liveRegion: true,
                hint: l10n.calendar_openDay,
                onTap: onOpen,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        isEmpty ? l10n.calendar_dayEmpty(date) : date,
                        style: PerchText.titleM.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (mood != null)
                      MoodArt(
                        breedKey: breedKey,
                        mood: mood,
                        size: 24,
                        semanticLabel: l10n.mood_ofDay(l10n.moodLabel(mood)),
                      ),
                  ],
                ),
              ),
              if (isEmpty) ...[
                PerchButton.secondary(
                  label: l10n.dayDetail_addRecord,
                  size: PerchButtonSize.small,
                  onPressed: onAdd,
                ),
                Text(
                  l10n.dayDetail_pastHint,
                  style: PerchText.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ] else
                Text(_weightText(l10n), style: bodyStyle),
              if (_hasText(record))
                Text(
                  _recordText(l10n, record),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: bodyStyle,
                ),
              if (failed)
                Row(
                  children: [
                    Expanded(
                      child: Text(l10n.calendar_loadFailed, style: bodyStyle),
                    ),
                    PerchButton.text(label: l10n.hc_retry, onPressed: onRetry),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// 그날의 체중과 앞선 기록과의 차이.
  String _weightText(AppLocalizations l10n) {
    final weight = detail.representative;
    if (weight == null) return l10n.calendar_noWeight;
    return [
      l10n.calendar_weight(weight.weight.toStringAsFixed(1)),
      ?weightChangeText(
        l10n,
        detail.weights,
        detail.day,
        isToday: detail.isToday,
      ),
    ].join(' · ');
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
}
