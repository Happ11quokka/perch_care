import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/daily_record.dart';
import '../../models/day_progress.dart';
import '../../models/health_state.dart';
import '../../models/meal.dart';
import '../../models/pet.dart';
import '../../models/weight_history.dart';
import '../../models/weight_record.dart';
import '../../providers/pet_providers.dart';
import '../../router/app_tab.dart';
import '../../router/route_names.dart';
import '../../router/routes/bird_routes.dart';
import '../../router/routes/health_routes.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/daily_record/daily_note_view_model.dart';
import '../../view_models/food/meal_add_view_model.dart';
import '../../view_models/health_state/health_state_view_model.dart';
import '../../view_models/home/home_view_model.dart';
import '../../view_models/records/daily_flow.dart';
import '../../view_models/records/records_calendar_view_model.dart';
import '../../view_models/records/records_home_view_model.dart';
import '../../view_models/shelter/shelters_view_model.dart';
import '../../view_models/streak/streak_view_model.dart';
import '../../view_models/weight/weight_add_view_model.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/perch/perch.dart';
import '../notification/notification_bell.dart';
import 'food_sheet.dart';
import 'memo_sheet.dart';
import 'record_button.dart';
import '../shelter/shelter_hint_line.dart';
import 'records_calendar.dart';
import 'streak_badge.dart';
import 'streak_sheet.dart';
import 'weight_sheet.dart';

enum _Section { record, calendar }

/// 기록 탭 첫 화면 (H1). 머리의 분할 버튼으로 캘린더([RecordsCalendar])와 바꿔 본다.
///
/// 아직 비워 둔 자리는 `자리:` 주석으로 표시했다.
class RecordsHomeScreen extends ConsumerStatefulWidget {
  const RecordsHomeScreen({super.key});

  @override
  ConsumerState<RecordsHomeScreen> createState() => _RecordsHomeScreenState();
}

class _RecordsHomeScreenState extends ConsumerState<RecordsHomeScreen> {
  late final AppLifecycleListener _lifecycle;
  bool _wasVisible = true;
  _Section _section = _Section.record;

  /// 방금 체중을 저장한 새. 이 새를 보는 동안 반짝이를 보여 준다.
  String? _celebratedPetId;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _reload);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 탭은 닫히지 않고 남으므로, 다시 보일 때 날짜와 기록을 새로 읽는다.
    final isVisible = TickerMode.valuesOf(context).enabled;
    if (isVisible && !_wasVisible) _reload();
    _wasVisible = isVisible;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    unawaited(ref.read(streakViewModelProvider.notifier).refresh());
    if (mounted) setState(() {});
    final reads = [
      ref.read(recordsHomeViewModelProvider.notifier).refresh(),
      ref.read(healthStateViewModelProvider.notifier).refresh(),
    ];
    // 빌드 중에 불릴 수 있어 빌드가 끝난 뒤 무효화한다.
    await Future<void>.value();
    if (mounted) ref.invalidate(monthRecordsProvider);
    await Future.wait(reads);
  }

  /// 한 단계의 시트를 열고 저장한다. 다음 단계는 저절로 열지 않는다. 결과를 보여 준 뒤
  /// 기록 버튼이 다음 할 일로 바뀐다.
  Future<void> _record(RecordStep step, RecordsHomeState state) async {
    await switch (step) {
      RecordStep.weight => _recordWeight(state),
      RecordStep.food => _recordFood(state),
      RecordStep.memo => _recordMemo(state),
    };
    // 체중 뒤에 바로 다음 시트를 열었으면 축하를 미뤘으니 단계마다 다시 본다.
    await _celebrateStreak();
  }

  /// 연속 7·30·100일이 된 날, 시트가 모두 닫혀 있을 때 연속 기록 시트를 한 번 연다.
  Future<void> _celebrateStreak() async {
    bool due() =>
        ref.read(streakViewModelProvider).valueOrNull?.shouldCelebrate ?? false;
    if (!mounted || !due()) return;
    await Future<void>.delayed(AppDurations.celebrationDelay);
    // 그사이 다른 화면이나 시트를 열었으면 방해하지 않고 다음 기록 뒤로 미룬다.
    if (!mounted || !due() || !_isInFront(context)) return;
    ref.read(streakViewModelProvider.notifier).celebrated();
    await showStreakSheet(context);
  }

  /// 이 화면 위에 덮인 화면이나 시트가 없는지. 시트는 바깥 Navigator에 열린다.
  static bool _isInFront(BuildContext context) {
    if (!TickerMode.valuesOf(context).enabled) return false;
    final route = ModalRoute.of(context);
    if (route == null) return true;
    return route.isCurrent && _isInFront(Navigator.of(context).context);
  }

  Future<void> _recordWeight(RecordsHomeState state) async {
    final l10n = AppLocalizations.of(context);
    final pet = state.pet!;
    final today = DateTime.now();
    final start = state.startFor(today);
    final startWeight = start.weight.toStringAsFixed(1);

    final input = await showWeightSheet(
      context,
      title: l10n.weightSheet_title(pet.name),
      start: start.weight,
      startLabel: switch (start.basis) {
        WeightStartBasis.sameDay => l10n.weightSheet_centerToday(startWeight),
        WeightStartBasis.dayBefore =>
          l10n.weightSheet_centerYesterday(startWeight),
        WeightStartBasis.earlier => l10n.weightSheet_centerLast(startWeight),
        WeightStartBasis.none => l10n.weightSheet_first,
      },
      date: today,
    );
    if (input == null || !mounted) return;

    try {
      await ref.read(weightAddViewModelProvider.notifier).saveRecord(
            WeightRecord(
              petId: pet.id,
              date: input.date,
              weight: input.weight,
              recordedHour: input.time?.hour,
              recordedMinute: input.time?.minute,
            ),
          );
    } catch (_) {
      _showSaveError(l10n.error_saveWeightFailed);
      return;
    }
    if (!mounted) return;
    setState(() => _celebratedPetId = pet.id);
  }

  /// 사료 시트를 열고 고른 것을 저장한다.
  Future<void> _recordFood(RecordsHomeState state) async {
    final l10n = AppLocalizations.of(context);
    final pet = state.pet!;
    final result = await showFoodSheet(
      context,
      title: l10n.foodSheet_title(pet.name),
      history: state.meals,
      date: DateTime.now(),
    );
    if (result == null || !mounted) return;

    try {
      switch (result) {
        case FoodSkipped():
          await _skip(state, RecordStep.food);
        case FoodPicked(:final foodId, :final foodName, :final grams):
          final now = DateTime.now();
          await ref.read(mealAddViewModelProvider.notifier).save(
                Meal(
                  petId: pet.id,
                  date: DateUtils.dateOnly(now),
                  hour: now.hour,
                  minute: now.minute,
                  foodId: foodId,
                  foodName: foodName,
                  grams: grams,
                ),
              );
      }
    } catch (_) {
      _showSaveError(l10n.error_saveFoodFailed);
    }
  }

  /// 메모 시트를 열고 적은 것을 저장한다.
  Future<void> _recordMemo(RecordsHomeState state) async {
    final l10n = AppLocalizations.of(context);
    final result = await showMemoSheet(context, title: l10n.memoSheet_title);
    if (result == null || !mounted) return;

    try {
      switch (result) {
        case MemoSkipped():
          await _skip(state, RecordStep.memo);
        case MemoWritten(:final mood, :final notes, :final askAngbaksa):
          await ref.read(dailyNoteViewModelProvider.notifier).save(
                DailyNote(
                  petId: state.pet!.id,
                  date: state.today,
                  editedAt: DateTime.now(),
                  mood: mood,
                  notes: notes,
                ),
              );
          if (askAngbaksa && mounted) context.go(AppTab.angbaksa.path);
      }
    } catch (_) {
      _showSaveError(l10n.error_saveMemoFailed);
    }
  }

  Future<void> _skip(RecordsHomeState state, RecordStep step) => ref
      .read(recordsHomeViewModelProvider.notifier)
      .skip(state.pet!.id, state.today, step);

  void _showSaveError(String message) {
    if (!mounted) return;
    PerchToast.show(
      context,
      message,
      duration: AppDurations.snackBarDisplay,
    );
  }

  /// 다른 화면이 [petId]의 체중 시트를 부탁했으면 연다.
  void _openRequestedSheet(String petId) {
    if (!mounted || ref.read(weightSheetRequestProvider) != petId) return;
    final state = ref.read(recordsHomeViewModelProvider).valueOrNull;
    if (state?.pet?.id != petId) return;
    ref.read(weightSheetRequestProvider.notifier).state = null;
    setState(() => _section = _Section.record);
    unawaited(_record(RecordStep.weight, state!));
  }

  void _openToday(DateTime today) {
    ref.read(recordsCalendarViewModelProvider.notifier).open(today);
    setState(() => _section = _Section.calendar);
  }

  void _openSummary() {
    // 체중을 저장한 뒤일 수 있으니 점수를 새로 읽는다.
    ref.invalidate(homeViewModelProvider);
    context.pushNamed(healthSummaryRoute);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final activePet = ref.watch(activePetViewModelProvider);
    final home = ref.watch(recordsHomeViewModelProvider);
    final state = home.valueOrNull;
    final pet = activePet.valueOrNull;
    // 분할 버튼이나 새를 바꾸는 동안에도 캘린더에서 보던 달과 날짜를 기억한다.
    ref.listen(recordsCalendarViewModelProvider, (_, _) {});

    final Widget body;
    if (pet == null && activePet.isLoading) {
      body = AppLoading.fullPage();
    } else if (pet == null && activePet.hasError) {
      body = EmptyStateWidget(
        icon: Icons.cloud_off_outlined,
        title: l10n.error_loadPet,
        actionLabel: l10n.hc_retry,
        onAction: () => ref.invalidate(activePetViewModelProvider),
      );
    } else if (pet == null) {
      body = EmptyStateWidget(
        icon: Icons.add_circle_outline,
        title: l10n.records_noBird,
        actionLabel: l10n.a11y_addBird,
        onAction: () => context.pushNamed(BirdRouteNames.register),
      );
    } else if (state?.pet?.id != pet.id) {
      body = AppLoading.fullPage();
    } else {
      body = switch (_section) {
        _Section.record => _buildBody(l10n, state!),
        _Section.calendar => RecordsCalendar(
            pet: pet,
            weights: state!.weights,
            onRecordWeight: () => _record(RecordStep.weight, state),
            onRefresh: _reload,
          ),
      };
      // 화면 이동이 끝나 이 탭이 보일 때 연다. 먼저 열면 이동하면서 시트가 닫힌다.
      if (ref.watch(weightSheetRequestProvider) == pet.id &&
          TickerMode.valuesOf(context).enabled) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _openRequestedSheet(pet.id),
        );
      }
    }

    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHeader(l10n, pet),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(AppLocalizations l10n, Pet? pet) {
    final pets = ref.watch(petListViewModelProvider).valueOrNull;
    final weighed = ref.watch(dailyFlowProvider)?.weighed ?? const {};
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Column(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Row(
              children: [
                const SizedBox(width: NotificationBell.size),
                Expanded(
                  child: Center(
                    heightFactor: 1,
                    child: PerchSegment(
                      selected: _section,
                      onChanged: (section) => setState(() => _section = section),
                      items: [
                        PerchSegmentItem(
                          value: _Section.record,
                          label: l10n.records_title,
                        ),
                        PerchSegmentItem(
                          value: _Section.calendar,
                          label: l10n.calendar_title,
                          trailing: ref.watch(calendarUnlockedProvider) == false
                              ? Semantics(
                                  label: l10n.calendar_locked,
                                  child: const PerchIcon(
                                    PerchIconData.lockSmall,
                                    color: AppColors.textTertiary,
                                  ),
                                )
                              : null,
                        ),
                      ],
                    ),
                  ),
                ),
                const NotificationBell(),
              ],
            ),
          ),
          if (pet != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  spacing: 6,
                  children: [
                    // 목록을 못 읽었어도(오프라인) 보고 있는 새는 보인다.
                    for (final bird
                        in pets == null || pets.isEmpty ? [pet] : pets)
                      BirdChip(
                        name: bird.name,
                        selected: bird.id == pet.id,
                        recordedToday: weighed.contains(bird.id),
                        onTap: () => _selectBird(bird),
                      ),
                    AddBirdChip(
                      onTap: () => context.pushNamed(BirdRouteNames.register),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _selectBird(Pet bird) {
    ref.read(weightSheetRequestProvider.notifier).state = null;
    setState(() => _celebratedPetId = null);
    ref.read(activePetViewModelProvider.notifier).switchPet(bird.id);
  }

  Widget _buildBody(AppLocalizations l10n, RecordsHomeState state) {
    final health = ref.watch(healthStateViewModelProvider).valueOrNull;
    // 방금 저장한 오늘 체중을 상세에서 지웠으면 축하를 거둔다.
    final celebrating = _celebratedPetId == state.pet!.id &&
        state.weights.on(state.today) != null;
    return Stack(
      children: [
        const Positioned.fill(child: _StageLight()),
        RefreshIndicator.adaptive(
          color: AppColors.brandPrimary,
          onRefresh: _reload,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.lg,
                    children: [
                      if (ref.watch(streakViewModelProvider).valueOrNull
                          case final streak?)
                        StreakBadge(
                          streak: streak,
                          showGain: celebrating,
                        ),
                      Expanded(
                        // 자리: 체형 단계 그림(#16). 지금은 디자인 H1의 그림이다.
                        child: _BirdStage(
                          celebrating: celebrating,
                        ),
                      ),
                      _HealthLine(
                        weights: state.weights,
                        health: health != null &&
                                health.petId == state.pet!.id &&
                                health.includes(
                                  state.weights,
                                  todayMood: state.progress.note?.mood,
                                )
                            ? health
                            : null,
                        // 새 프로필(B1). 지금은 기존 화면이고 #31이 바꾼다.
                        onTap: () =>
                            context.pushNamed(RouteNames.petProfileDetail),
                        // 오늘 체중이 있으면 기록 버튼은 이미 다음 단계다.
                        onReweigh: () => _record(RecordStep.weight, state),
                      ),
                      if (ref.watch(
                        shelterHintProvider(_celebratedPetId == state.pet!.id),
                      )
                          case final hint?)
                        ShelterHintLine(hint),
                      _Shortcuts(onOpenSummary: _openSummary),
                      if (ref.watch(dailyFlowProvider) case final flow?)
                        RecordButton(
                          pet: state.pet!,
                          flow: flow,
                          onStep: (step) => _record(step, state),
                          onNextBird: _selectBird,
                        ),
                      // 단계를 마치면 기록 버튼은 다음 일로 넘어간다. 두 번째 체중과
                      // 끼니를 더하고 메모를 고치는 길은 오늘의 날짜 상세다.
                      if (state.weights.on(state.today) != null)
                        PerchButton.text(
                          label: l10n.dayDetail_openToday,
                          onPressed: () => _openToday(state.today),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 새 뒤의 흰빛 (Figma "Bg · 새 무대"). 화면보다 크게 번진다.
class _StageLight extends StatelessWidget {
  const _StageLight();

  @override
  Widget build(BuildContext context) {
    return const ClipRect(
      child: OverflowBox(
        alignment: Alignment(0, -0.2),
        minWidth: 560,
        maxWidth: 560,
        minHeight: 560,
        maxHeight: 560,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              colors: [
                AppColors.white,
                AppColors.white,
                Color(0x61FFFFFF),
                Color(0x00FFFFFF),
              ],
              stops: [0, 0.58, 0.8, 1],
            ),
          ),
        ),
      ),
    );
  }
}

/// 가운데 새 그림. 남은 높이에 맞춰 줄어들고, 체중을 저장하면 반짝인다.
class _BirdStage extends StatelessWidget {
  const _BirdStage({required this.celebrating});

  final bool celebrating;

  @override
  Widget build(BuildContext context) {
    final duration = AppDurations.of(context, AppDurations.normal);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 160),
      child: Stack(
        children: [
          Positioned.fill(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: 244,
                height: 317,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    _MultiplyBlend(
                      child: Image.asset(
                        'assets/images/home_vector/lv2.png',
                        height: 280,
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                      ),
                    ),
                    Positioned.fill(
                      child: AnimatedScale(
                        scale: celebrating ? 1 : 0.8,
                        duration: duration,
                        curve: AppCurves.enter,
                        child: AnimatedOpacity(
                          opacity: celebrating ? 1 : 0,
                          duration: duration,
                          child: SvgPicture.asset(
                            'assets/images/home_vector/bird_sparkle.svg',
                            excludeFromSemantics: true,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 뒤 색에 곱해서 그린다. 새 그림 파일의 불투명한 흰 배경이 네모로 보이지 않는다.
class _MultiplyBlend extends SingleChildRenderObjectWidget {
  const _MultiplyBlend({required Widget super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMultiplyBlend();
}

class _RenderMultiplyBlend extends RenderProxyBox {
  @override
  void paint(PaintingContext context, Offset offset) {
    context.canvas.saveLayer(
      offset & size,
      Paint()..blendMode = BlendMode.multiply,
    );
    super.paint(context, offset);
    context.canvas.restore();
  }
}

/// 건강 상태 한 줄 (Figma H1 "상태 한 줄").
///
/// 상태를 모르거나([health]가 null) 아직 말할 수 없으면 체중과 앞선 기록과의 차이만
/// 보여 준다. 좋고 나쁨은 말하지 않는다.
class _HealthLine extends StatelessWidget {
  const _HealthLine({
    required this.weights,
    required this.health,
    required this.onTap,
    required this.onReweigh,
  });

  final WeightHistory weights;
  final HealthState? health;
  final VoidCallback onTap;

  /// "한 번 더 재볼까요?"일 때 누르면 할 일.
  final VoidCallback onReweigh;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final message = health?.message;
    final attention = message?.needsAttention ?? false;

    final status = switch (message) {
      HealthMessage.stable => l10n.health_stable,
      HealthMessage.changed => l10n.health_changed,
      HealthMessage.reweigh => l10n.health_reweigh,
      HealthMessage.tracking || HealthMessage.needRecords || null => null,
    };
    final note = switch (message) {
      HealthMessage.tracking => l10n.health_trackingOnly,
      HealthMessage.needRecords =>
        l10n.health_needRecords(health!.recordsNeeded),
      null => null,
      _ => l10n.health_notDiagnosis,
    };

    return PerchCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      onTap: message == HealthMessage.reweigh ? onReweigh : onTap,
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: attention ? null : AppColors.textTertiary,
              gradient: attention ? AppColors.brandGradient : null,
            ),
            child: const PerchIcon(
              PerchIconData.angbaksaFace,
              size: 14,
              color: AppColors.onBrandPrimary,
            ),
          ),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    status == null
                        ? _weightChange(context)
                        : '$status · ${_weight(context)}',
                    style: PerchText.bodyS.copyWith(
                      color: attention || status == null
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                    ),
                  ),
                  if (note != null)
                    Text(
                      note,
                      style: PerchText.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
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

  /// 오늘 체중, 없으면 지난 체중과 그 날짜.
  String _weight(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    final today = weights.on(now);
    if (today != null) {
      return l10n.records_weightToday(today.weight.toStringAsFixed(1));
    }
    final last = weights.before(now);
    return last == null
        ? l10n.records_weightNone
        : l10n.records_weightLast(
            last.weight.toStringAsFixed(1),
            MaterialLocalizations.of(context).formatShortMonthDay(last.date),
          );
  }

  /// [_weight]에 앞선 기록과의 차이를 더한 말.
  String _weightChange(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    final text = _weight(context);
    final today = weights.on(now);
    final last = weights.before(now);
    if (today == null || last == null) return text;

    // 화면에 보이는 0.1g 단위로 비교해야 숫자와 말이 어긋나지 않는다.
    final tenths = (today.weight * 10).round() - (last.weight * 10).round();
    final diff = (tenths.abs() / 10).toStringAsFixed(1);
    final fromYesterday = WeightHistory.isDayBefore(last.date, now);
    final change = switch (tenths.sign) {
      0 => fromYesterday
          ? l10n.records_sameAsYesterday
          : l10n.records_sameAsLast,
      1 => fromYesterday
          ? l10n.records_moreThanYesterday(diff)
          : l10n.records_moreThanLast(diff),
      _ => fromYesterday
          ? l10n.records_lessThanYesterday(diff)
          : l10n.records_lessThanLast(diff),
    };
    return '$text · $change';
  }
}

/// 개편 화면이 다 만들어지기 전까지 기존 화면으로 가는 길. 디자인에는 없다.
///
/// 사진(#25)과 체형(#16)이 자리를 잡으면 하나씩 빼고,
/// 남은 것은 #44가 정리한다.
class _Shortcuts extends StatelessWidget {
  const _Shortcuts({required this.onOpenSummary});

  final VoidCallback onOpenSummary;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void open(String route) => context.pushNamed(route);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 6,
        children: [
          for (final (label, onTap) in [
            (l10n.records_openPhotoCheck, () => open(RouteNames.healthCheck)),
            (l10n.records_openSummary, onOpenSummary),
          ])
            PerchChip(label: label, selected: false, onTap: onTap),
        ],
      ),
    );
  }
}
