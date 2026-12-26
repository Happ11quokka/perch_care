import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../services/photo/server_photo.dart';
import '../../models/health_check_record.dart';
import '../../models/health_state.dart';
import '../../models/meal.dart';
import '../../models/photo_check.dart';
import '../../models/weight_record.dart';
import '../../router/bird_navigation.dart';
import '../../router/chat_navigation.dart';
import '../../router/photo_check_navigation.dart';
import '../../services/analytics/button_tap.dart';
import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/health_check/bird_photo_checks_view_model.dart';
import '../../view_models/health_state/health_state_view_model.dart';
import '../../view_models/records/day_detail_view_model.dart';
import '../../view_models/records/record_graph_view_model.dart';
import '../../view_models/records/records_home_view_model.dart';
import '../../view_models/shelter/shelter_readings_view_model.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/bird_art.dart';
import '../../widgets/perch/perch.dart';
import '../../widgets/photo_check_result_body.dart';
import '../../widgets/pressable_scale.dart';
import '../food/nutrient_text.dart';
import 'accuracy_gauge.dart';
import 'day_record_actions.dart';
import 'month_calendar.dart';
import 'mood_text.dart';
import 'record_graph.dart';
import 'weight_change_text.dart';
import 'weight_reference.dart';
import '../shelter/shelter_reading_flow.dart';

/// 날짜 상세 (R2). 위에 그 주, 아래에 그날의 체중, 사료, 기운과 메모, 사진을 보여 준다.
///
/// 오늘도 여기에서 두 번째 체중과 끼니를 더하고 메모를 고친다.
class DayDetailView extends ConsumerStatefulWidget {
  const DayDetailView({
    super.key,
    required this.detail,
    required this.actions,
    required this.hasRecord,
    required this.onSelectDay,
    required this.onAddTodayWeight,
    required this.onRetry,
    required this.onClose,
  });

  final DayDetail detail;
  final DayRecordActions actions;
  final bool Function(DateTime day) hasRecord;
  final ValueChanged<DateTime> onSelectDay;
  final VoidCallback onAddTodayWeight;
  final VoidCallback onRetry;
  final VoidCallback onClose;

  @override
  ConsumerState<DayDetailView> createState() => _DayDetailViewState();
}

class _DayDetailViewState extends ConsumerState<DayDetailView> {
  final _scroll = ScrollController();
  LocalHistoryEntry? _back;
  ModalRoute<Object?>? _route;

  DayDetail get _detail => widget.detail;
  DayRecordActions get _actions => widget.actions;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 시스템 뒤로 가기는 다른 탭으로 가기 전에 상세부터 접는다.
    if (_back == null) {
      _back = LocalHistoryEntry(
        onRemove: () {
          _back = null;
          if (mounted) widget.onClose();
        },
      );
      _route = ModalRoute.of(context)?..addLocalHistoryEntry(_back!);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    // 화면을 걷어 내는 동안에는 route를 바꿀 수 없다. 기록 탭이 통째로 사라졌으면
    // 지울 것도 없다.
    if ((_back, _route) case (final entry?, final route?)) {
      scheduleMicrotask(() {
        if (route.isActive) entry.remove();
      });
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: AppSpacing.sm,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            0,
          ),
          child: WeekStrip(
            today: _detail.today,
            selected: _detail.day,
            hasRecord: widget.hasRecord,
            onSelect: (day) {
              // 다른 날을 고르면 처음부터 보여 준다. 그래프에서 고르면 보던 자리에 둔다.
              if (_scroll.hasClients) _scroll.jumpTo(0);
              widget.onSelectDay(day);
            },
          ),
        ),
        Expanded(
          child: Container(
            decoration: const BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: AppRadius.sheet,
            ),
            child: Column(
              children: [
                _Header(
                  detail: _detail,
                  breedKey: _actions.pet.breedKey,
                  onClose: widget.onClose,
                ),
                Expanded(
                  child: ListView(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.xs,
                      AppSpacing.lg,
                      AppSpacing.xxl,
                    ),
                    children: [
                      _weightCard(),
                      const SizedBox(height: AppSpacing.md),
                      ..._analysisCards(),
                      ..._otherCards(),
                      Center(child: _AskAngbaksa(onTap: _askAngbaksa)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  AppLocalizations get _l10n => AppLocalizations.of(context);

  void _askAngbaksa() => unawaited(
        openChat(context, birdIds: [_actions.pet.id], day: _detail.day),
      );

  Widget _weightCard() {
    final l10n = _l10n;
    final main = _detail.representative;
    final all = _detail.measurements;
    // 다른 새로 옮길 수 있는지 미리 알아 둔다.
    if (all.any((record) => record.isShelter)) {
      ref.watch(shelterReadingsProvider);
    }
    final change = weightChangeText(
      l10n,
      _detail.weights,
      _detail.day,
      isToday: _detail.isToday,
    );
    return _RecordCard(
      title: l10n.dayDetail_weight,
      trailing: const GraphPeriodToggle(),
      children: [
        if (main == null)
          _Empty(l10n.calendar_noWeight)
        else
          Wrap(
            spacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              Text(
                '${main.weight.toStringAsFixed(1)}g',
                style: PerchText.displayNum.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              if (change != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Text(
                    change,
                    style: PerchText.bodyS.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
        for (final record in all)
          _WeightRow(
            record: record,
            // 하나뿐이면 위의 큰 숫자와 같은 말을 되풀이하지 않는다.
            isOnly: all.length == 1,
            isMain: identical(record, main),
            onMore: record.canChange ? () => _changeWeight(record) : null,
          ),
        WeightGraph(
          day: _detail.day,
          petName: _actions.pet.name,
          onSelectDay: widget.onSelectDay,
        ),
        if (_healthOfPet case final health?)
          WeightReferenceRow(pet: _actions.pet, shape: health.bodyShape),
        _AddRow(
          label: l10n.dayDetail_addWeight,
          onTap: _detail.isToday
              ? widget.onAddTodayWeight
              : _actions.addPastWeight,
        ),
        if (main == null && !_detail.isToday)
          Text(
            l10n.dayDetail_pastHint,
            style: PerchText.caption.copyWith(color: AppColors.textSecondary),
          ),
      ],
    );
  }

  HealthState? get _healthOfPet {
    final health = ref.watch(healthStateViewModelProvider).valueOrNull;
    return health?.petId == _actions.pet.id ? health : null;
  }

  /// 체중 카드 아래의 기록 부족 안내와 분석 정확도. 보여 줄 것이 있을 때만 있다.
  List<Widget> _analysisCards() {
    final health = _healthOfPet;
    final note = ref.watch(
      recordsHomeViewModelProvider.select((h) => h.valueOrNull?.progress.note),
    );
    final current =
        (health?.includes(_detail.weights, todayMood: note?.mood) ?? false)
            ? health
            : null;
    final needed = current?.message == HealthMessage.needRecords &&
            ref.watch(weighedDaysProvider) >= recordsForTrend
        ? current!.recordsNeeded
        : 0;
    return [
      for (final card in [
        if (needed > 0) RecordsNeededNotice(needed: needed),
        // 정확도는 지금의 기록을 본 것이라 지난 날에는 보여 주지 않는다. 급성장기에는
        // 평소와 비교하지 않아 정확도도 없다.
        if (_detail.isToday && (current == null || current.accuracy != null))
          AccuracyGauge(health: current),
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: card,
        ),
    ];
  }

  List<Widget> _otherCards() {
    final l10n = _l10n;
    final record = _detail.record;
    final photos = _photosOfDay();
    final isKnown = _detail.knowledge == DayKnowledge.complete;
    return [
      _RecordCard(
        title: l10n.dayDetail_food,
        trailing: const GraphPeriodToggle(),
        children: [
          for (final meal in record.meals)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: _MealRow(
                meal: meal,
                onMore: meal.canDelete ? () => _changeMeal(meal) : null,
              ),
            ),
          if (record.meals.where((m) => !m.isServing).length > 1)
            Text(
              l10n.dayDetail_foodTotal(trimmedNumber(record.foodGrams!, 1)),
              style: PerchText.caption.copyWith(color: AppColors.textSecondary),
            ),
          if (isKnown && record.meals.isEmpty) _Empty(l10n.dayDetail_noFood),
          if (isKnown || record.meals.isNotEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Divider(
                height: 1,
                thickness: 1,
                color: AppColors.lineDefault,
              ),
            ),
          FoodGraph(
            day: _detail.day,
            onSelectDay: widget.onSelectDay,
            // 이날도 못 받았으면 아래 메모 카드의 다시 시도가 함께 받는다.
            onRetry: isKnown ? widget.onRetry : null,
          ),
          _AddRow(
            label: l10n.dayDetail_addFood,
            onTap: () => _actions.addMeal(_meals),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.md),
      if (isKnown)
        _memoCard()
      else if (_detail.knowledge == DayKnowledge.loading)
        SizedBox(height: 120, child: AppLoading.fullPage())
      else
        _RecordCard(
          title: l10n.dayDetail_memo,
          children: [
            _Empty(l10n.calendar_loadFailed),
            PerchButton.text(label: l10n.hc_retry, onPressed: widget.onRetry),
          ],
        ),
      const SizedBox(height: AppSpacing.md),
      // 사진 확인은 찍은 날에 남으므로 지난 날에는 더할 수 없다.
      if (photos.isNotEmpty || _detail.isToday) ...[
        _RecordCard(
          title: l10n.dayDetail_photos,
          children: [
            for (final photo in photos)
              _PhotoRow(photo, petId: _actions.pet.id),
            if (_detail.isToday)
              _AddRow(
                label: l10n.dayDetail_addPhoto,
                icon: PerchIconData.camera,
                onTap: _addPhoto,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
      ],
    ];
  }

  Widget _memoCard() {
    final l10n = _l10n;
    final record = _detail.record;
    final mood = record.mood;
    final memo = record.memo;
    final hasNote = mood != null || memo != null;
    return _RecordCard(
      title: l10n.dayDetail_memo,
      onMore: hasNote ? _changeNote : null,
      children: [
        if (hasNote)
          Row(
            spacing: AppSpacing.md,
            children: [
              if (mood != null)
                MoodArt(
                  breedKey: _actions.pet.breedKey,
                  mood: mood,
                  size: 36,
                  semanticLabel: l10n.mood_ofDay(l10n.moodLabel(mood)),
                ),
              Expanded(
                child: Text(
                  memo ?? l10n.moodLabel(mood!),
                  style: PerchText.body.copyWith(color: AppColors.textPrimary),
                ),
              ),
            ],
          )
        else
          _Empty(l10n.dayDetail_noMemo),
        // 새 앱은 묻지 않지만 출시된 앱의 기록에는 있다.
        if (record.activityLevel case final level?)
          Text(
            l10n.calendar_activity('$level'),
            style: PerchText.caption.copyWith(color: AppColors.textSecondary),
          ),
        if (!hasNote)
          _AddRow(label: l10n.records_writeMemo, onTap: _writeNote),
      ],
    );
  }

  MealHistory get _meals =>
      ref.read(recordsHomeViewModelProvider).valueOrNull?.meals ??
      const MealHistory();

  List<HealthCheckRecord> _photosOfDay() => [
        for (final record
            in ref
                    .watch(birdPhotoChecksViewModelProvider(_actions.pet.id))
                    .valueOrNull ??
                const <HealthCheckRecord>[])
          if (DateUtils.isSameDay(record.checkedAt.toLocal(), _detail.day))
            record,
      ];

  Future<void> _addPhoto() async {
    logButtonTap(context, 'photo_check_open');
    final done = await openPhotoCheck(context, petId: _actions.pet.id);
    if (done == null || !done.askAngbaksa || !mounted) return;
    await openChatWithPhoto(
      context,
      birdId: _actions.pet.id,
      record: done.record,
    );
  }

  Future<void> _writeNote() async {
    final ask = await _actions.writeNote();
    if (ask && mounted) _askAngbaksa();
  }

  Future<void> _changeWeight(WeightRecord record) async {
    if (record.isShelter) {
      final flow = ShelterReadingFlow(_actions.context, _actions.ref);
      final change = await _choose(
        delete: _l10n.dayDetail_exclude,
        canMove: _isMovable(record) && flow.canMoveFrom(record.petId),
      );
      switch (change) {
        case _Change.delete:
          await _actions.deleteWeight(record);
        case _Change.move:
          await flow.move(record.id!, from: record.petId);
        case _Change.edit || null:
      }
      return;
    }
    switch (await _choose(canEdit: true)) {
      case _Change.edit:
        await _actions.editWeight(record);
      case _Change.delete:
        await _actions.deleteWeight(record);
      case _Change.move || null:
    }
  }

  Future<void> _changeMeal(Meal meal) async {
    switch (await _choose(canEdit: meal.canEdit)) {
      case _Change.edit:
        await _actions.editMeal(meal, _meals);
      case _Change.delete:
        await _actions.deleteMeal(meal);
      case _Change.move || null:
    }
  }

  Future<void> _changeNote() async {
    switch (await _choose(canEdit: true)) {
      case _Change.edit:
        await _writeNote();
      case _Change.delete:
        await _actions.deleteNote();
      case _Change.move || null:
    }
  }

  /// 지금 연결된 내 쉼터가 잰 값만 옮길 수 있다. 연결을 끊은 쉼터의 값은 이 새의 기록이다.
  bool _isMovable(WeightRecord record) =>
      ref
          .read(shelterReadingsProvider)
          .valueOrNull
          ?.any((reading) => reading.id == record.id) ??
      false;

  /// 수정, 삭제를 고르는 시트 (S4). 닫으면 null.
  Future<_Change?> _choose({
    bool canEdit = false,
    bool canMove = false,
    String? delete,
  }) {
    final l10n = _l10n;
    return showPerchBottomSheet<_Change>(
      context,
      builder: (context) => PerchBottomSheet(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.sm,
          children: [
            if (canEdit)
              PerchButton.secondary(
                label: l10n.common_edit,
                onPressed: () => Navigator.of(context).pop(_Change.edit),
              ),
            PerchButton.secondary(
              label: delete ?? l10n.common_delete,
              destructive: true,
              onPressed: () => Navigator.of(context).pop(_Change.delete),
            ),
            if (canMove)
              PerchButton.secondary(
                label: l10n.shelter_move,
                onPressed: () => Navigator.of(context).pop(_Change.move),
              ),
            PerchButton.text(
              label: l10n.common_cancel,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

enum _Change { edit, delete, move }

/// 고른 날이 있는 한 주. 미래 날짜는 누를 수 없다.
class WeekStrip extends StatelessWidget {
  const WeekStrip({
    super.key,
    required this.today,
    required this.selected,
    required this.hasRecord,
    required this.onSelect,
  });

  final DateTime today;
  final DateTime selected;
  final bool Function(DateTime day) hasRecord;
  final ValueChanged<DateTime> onSelect;

  /// [day]가 있는 주. 달력(R1)처럼 일요일부터 시작한다.
  static List<DateTime> daysOf(DateTime day) => [
        for (var i = 0; i < DateTime.daysPerWeek; i++)
          DateTime(
            day.year,
            day.month,
            day.day - day.weekday % DateTime.daysPerWeek + i,
          ),
      ];

  @override
  Widget build(BuildContext context) {
    return PerchCard(
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.4,
        child: Column(
          spacing: AppSpacing.md,
          children: [
            const WeekdayHeader(),
            Row(
              children: [
                for (final day in daysOf(selected))
                  Expanded(
                    child: CalendarDay(
                      day: day,
                      isToday: day == today,
                      isFuture: day.isAfter(today),
                      isSelected: day == selected,
                      hasRecord: !day.isAfter(today) && hasRecord(day),
                      onTap: day.isAfter(today) ? null : () => onSelect(day),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 날짜와 그날의 기운. 누르거나 아래로 끌면 달력으로 접힌다.
class _Header extends StatelessWidget {
  const _Header({
    required this.detail,
    required this.breedKey,
    required this.onClose,
  });

  final DayDetail detail;
  final String? breedKey;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final mood = detail.record.mood;
    final date = DateFormat.MMMEd(l10n.localeName).format(detail.day);
    return Semantics(
      container: true,
      header: true,
      button: true,
      liveRegion: true,
      hint: l10n.dayDetail_collapse,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onClose,
        onVerticalDragEnd: (drag) {
          if ((drag.primaryVelocity ?? 0) > 0) onClose();
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Column(
            spacing: AppSpacing.sm,
            children: [
              const SheetHandle(),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      detail.isEmpty ? l10n.calendar_dayEmpty(date) : date,
                      style: PerchText.titleM.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (mood != null)
                    MoodArt(breedKey: breedKey, mood: mood, size: 24),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 기록 종류 하나를 담는 카드.
class _RecordCard extends StatelessWidget {
  const _RecordCard({
    required this.title,
    required this.children,
    this.trailing,
    this.onMore,
  });

  final String title;
  final List<Widget> children;

  /// 제목 오른쪽. 자리가 모자라면 다음 줄로 내려간다.
  final Widget? trailing;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: const BoxDecoration(
        color: AppColors.surfaceSunken,
        borderRadius: AppRadius.radiusLg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs,
        children: [
          Container(
            constraints: const BoxConstraints(minHeight: 44),
            alignment: Alignment.center,
            child: SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      style: PerchText.label.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  ?trailing,
                  if (onMore != null)
                    _MoreButton(record: title, onTap: onMore!),
                ],
              ),
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: PerchText.bodyS.copyWith(color: AppColors.textSecondary),
      );
}

class _MoreButton extends StatelessWidget {
  const _MoreButton({required this.record, required this.onTap});

  /// 화면 낭독기가 어느 기록의 버튼인지 말하게 한다.
  final String record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: AppLocalizations.of(context).dayDetail_more(record),
      child: PressableScale(
        onTap: onTap,
        child: const SizedBox.square(
          dimension: 44,
          child: Align(
            alignment: Alignment.centerRight,
            child: PerchIcon(
              PerchIconData.more,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

/// 측정 하나: 시각과 잰 방법. 여럿이면 체중과 대표 표시도 보인다.
class _WeightRow extends StatelessWidget {
  const _WeightRow({
    required this.record,
    required this.isOnly,
    required this.isMain,
    required this.onMore,
  });

  final WeightRecord record;
  final bool isOnly;
  final bool isMain;

  /// null이면 아직 고칠 수 없다.
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final weight = '${record.weight.toStringAsFixed(1)}g';
    final time = _timeText(context, record.recordedHour, record.recordedMinute);
    final caption = [
      if (record.isShelter) ...[
        time ?? l10n.dayDetail_unknownTime,
        l10n.dayDetail_shelter,
      ] else if (time == null)
        l10n.dayDetail_unknownTime
      else
        isOnly ? l10n.dayDetail_recordedAt(time) : time,
      if (isMain && !isOnly) l10n.dayDetail_representative,
    ].join(' · ');
    return _Row(
      lines: [
        if (!isOnly) Text(weight, style: _Row.valueStyle),
        Text(caption, style: _Row.captionStyle),
      ],
      trailing: onMore == null
          ? null
          : _MoreButton(record: '$weight, $caption', onTap: onMore!),
    );
  }
}

/// 끼니 하나. 출시된 앱이 적은 항목도 있다.
class _MealRow extends StatelessWidget {
  const _MealRow({required this.meal, required this.onMore});

  final Meal meal;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name =
        meal.foodName.trim().isEmpty ? l10n.dayDetail_food : meal.foodName;
    final grams = '${trimmedNumber(meal.grams, 1)}g';
    final caption = [
      name,
      if (meal.isServing) l10n.dayDetail_served,
      ?_timeText(context, meal.hour, meal.minute),
    ].join(' · ');
    return _Row(
      lines: [
        Text(
          caption,
          style: PerchText.bodyS.copyWith(color: AppColors.textSecondary),
        ),
        Text(grams, style: _Row.valueStyle),
        if (meal.memo case final memo?) Text(memo, style: _Row.captionStyle),
      ],
      trailing: onMore == null
          ? null
          : _MoreButton(record: '$caption, $grams', onTap: onMore!),
    );
  }
}

String? _timeText(BuildContext context, int? hour, int? minute) =>
    hour == null || minute == null
        ? null
        : MaterialLocalizations.of(context)
            .formatTimeOfDay(TimeOfDay(hour: hour, minute: minute));

class _Row extends StatelessWidget {
  const _Row({required this.lines, this.trailing});

  final List<Widget> lines;
  final Widget? trailing;

  static final valueStyle =
      PerchText.titleS.copyWith(color: AppColors.textPrimary);
  static final captionStyle =
      PerchText.caption.copyWith(color: AppColors.textSecondary);

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Row(
        children: [
          Expanded(
            child: MergeSemantics(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: lines,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// 카드 아래의 더하기 줄.
class _AddRow extends StatelessWidget {
  const _AddRow({
    required this.label,
    required this.onTap,
    this.icon = PerchIconData.plus,
  });

  final String label;
  final PerchIconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      child: PressableScale(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            spacing: AppSpacing.sm,
            children: [
              PerchIcon(icon, color: AppColors.textSecondary),
              Expanded(
                child: Text(
                  label,
                  style: PerchText.label.copyWith(color: AppColors.textPrimary),
                ),
              ),
              const PerchIcon(
                PerchIconData.chevronRight,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 그날의 사진 확인 하나. 누르면 결과를 연다.
class _PhotoRow extends StatelessWidget {
  const _PhotoRow(this.record, {required this.petId});

  final HealthCheckRecord record;
  final String petId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (color, _, status) = photoStatusStyle(l10n, record);
    // 예전 AI의 판정은 검토되지 않아 보여 주지 않는다.
    final reviewed = PhotoResultText.isReviewed(record.result);
    const noImage = SizedBox.square(
      dimension: 56,
      child: ColoredBox(
        color: AppColors.surfaceCard,
        child: Center(
          child: PerchIcon(
            PerchIconData.camera,
            color: AppColors.textTertiary,
          ),
        ),
      ),
    );
    return Semantics(
      container: true,
      button: true,
      child: PressableScale(
        onTap: () => openBirdPhotos(context, petId, checkId: record.id),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(
            spacing: AppSpacing.md,
            children: [
              ClipRRect(
                borderRadius: AppRadius.radiusMd,
                child: record.imageUrl == null
                    ? noImage
                    : Image(
                        image: ServerPhoto.sized(record.imageUrl!, 168),
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                        excludeFromSemantics: true,
                        errorBuilder: (_, _, _) => noImage,
                      ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.dayDetail_photoOf(
                        l10n.photo_targetName(
                          PhotoTarget.of(record)?.key ?? '',
                        ),
                      ),
                      style: PerchText.bodyS.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (reviewed)
                      Text(
                        status,
                        style: PerchText.caption.copyWith(color: color),
                      ),
                  ],
                ),
              ),
              const PerchIcon(
                PerchIconData.chevronRight,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 그날에 대해 묻는 대화를 연다. 질문은 보호자가 쓴다.
class _AskAngbaksa extends StatelessWidget {
  const _AskAngbaksa({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      child: PressableScale(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.sm,
            children: [
              Container(
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.textTertiary,
                ),
                child: const PerchIcon(
                  PerchIconData.angbaksaFace,
                  size: 14,
                  color: AppColors.onBrandPrimary,
                ),
              ),
              Flexible(
                child: Text(
                  AppLocalizations.of(context).dayDetail_ask,
                  style: PerchText.bodyS.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
