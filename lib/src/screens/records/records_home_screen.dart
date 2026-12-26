import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/app_feature.dart';
import '../../models/body_shape.dart';
import '../../models/daily_record.dart';
import '../../models/day_progress.dart';
import '../../models/health_state.dart';
import '../../models/meal.dart';
import '../../models/pet.dart';
import '../../models/weight_history.dart';
import '../../models/weight_record.dart';
import '../../providers/today_provider.dart';
import '../../providers/pet_providers.dart';
import '../../router/bird_navigation.dart';
import '../../router/chat_navigation.dart';
import '../../router/routes/bird_routes.dart';
import '../../router/routes/shelter_routes.dart';
import '../../services/analytics/button_tap.dart';
import '../../services/analytics/record_input_log.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/daily_record/daily_note_view_model.dart';
import '../../view_models/feature_switch/feature_switch_view_model.dart';
import '../../view_models/first_use/reminder_prompt_view_model.dart';
import '../../view_models/food/meal_add_view_model.dart';
import '../../view_models/health_state/health_state_view_model.dart';
import '../../view_models/records/daily_flow.dart';
import '../../view_models/records/records_calendar_view_model.dart';
import '../../view_models/records/records_home_view_model.dart';
import '../../view_models/shelter/shelter_celebration_view_model.dart';
import '../../view_models/shelter/shelter_readings_view_model.dart';
import '../../view_models/shelter/shelters_view_model.dart';
import '../../view_models/streak/streak_view_model.dart';
import '../../view_models/weight/weight_add_view_model.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/bird_art.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/perch/perch.dart';
import '../../widgets/pressable_scale.dart';
import '../bird/bird_page.dart';
import '../bird/care_sheet.dart';
import '../notification/notification_bell.dart';
import '../shelter/shelter_day_sheet.dart';
import '../shelter/shelter_hint_line.dart';
import 'food_sheet.dart';
import 'health_text.dart';
import 'memo_sheet.dart';
import 'record_button.dart';
import 'records_calendar.dart';
import 'streak_badge.dart';
import 'streak_sheet.dart';
import 'weight_sheet.dart';
import '../shelter/shelter_reading_flow.dart';

enum _Section { record, calendar }

/// 기록 탭 첫 화면 (H1). 머리의 분할 버튼으로 캘린더([RecordsCalendar])와 바꿔 본다.
class RecordsHomeScreen extends ConsumerStatefulWidget {
  const RecordsHomeScreen({super.key});

  @override
  ConsumerState<RecordsHomeScreen> createState() => _RecordsHomeScreenState();
}

class _RecordsHomeScreenState extends ConsumerState<RecordsHomeScreen> {
  late final AppLifecycleListener _lifecycle;
  bool _wasVisible = true;
  _Section _section = _Section.record;

  /// 방금 체중을 저장했거나 쉼터가 잰 그날 첫 체중을 본 새. 다음 단계를 마치거나 다른
  /// 새를 고를 때까지 `+1`과 반짝이를, 손으로 저장했으면 쉼터 소개도 보여 준다.
  String? _celebratedPetId;

  /// 쉼터가 잰 체중을 축하할 때 `+1`도 보일지. 손으로 저장했으면 null이고 연속 기록을 따른다.
  bool? _shelterGained;

  /// 첫 체중을 본 새와 날. 화면을 다시 그릴 때마다 묻지 않는다.
  (String, DateTime)? _seen;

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
    if (mounted) {
      ref.invalidate(monthRecordsProvider);
      ref.invalidate(foodTotalsProvider);
      ref.invalidate(sheltersViewModelProvider);
      ref.invalidate(shelterQuestionsProvider);
    }
    await Future.wait(reads);
  }

  /// 한 단계의 시트를 열고 저장한다. 다음 단계는 저절로 열지 않는다. 결과를 보여 준 뒤
  /// 기록 버튼이 다음 할 일로 바뀐다.
  ///
  /// [entryPoint]는 어디서 왔는지다. 이용 통계에만 쓴다.
  Future<void> _record(
    RecordStep step,
    RecordsHomeState state, {
    String entryPoint = 'record_tab',
  }) async {
    final saved = await switch (step) {
      RecordStep.weight => _recordWeight(state, entryPoint),
      RecordStep.food => _recordFood(state, entryPoint),
      RecordStep.memo => _recordMemo(state),
    };
    try {
      await _celebrateStreak();
    } catch (e) {
      // 축하하지 못해도 알림은 권한다.
      debugPrint('[Records] celebration failed: $e');
    }
    if (!saved || !mounted) return;
    // 축하까지 끝난 마지막에 둔다. 닫거나 건너뛴 것은 기록이 아니다.
    await ref.read(reminderPromptViewModelProvider.notifier).afterRecord();
  }

  /// 연속 7·30·100일이 된 날, 연속 기록 시트를 한 번 연다. 그사이 다른 화면이나 시트를
  /// 열었으면 닫을 때까지 기다린다.
  Future<void> _celebrateStreak() async {
    bool due() =>
        mounted &&
        (ref.read(streakViewModelProvider).valueOrNull?.shouldCelebrate ??
            false);
    while (due()) {
      await Future<void>.delayed(AppDurations.celebrationDelay);
      if (!mounted || !due() || !_isInFront(context)) continue;
      ref.read(streakViewModelProvider.notifier).celebrated();
      await showStreakSheet(context);
    }
  }

  /// 이 화면 위에 덮인 화면이나 시트가 없는지. 시트는 바깥 Navigator에 열린다.
  static bool _isInFront(BuildContext context) {
    if (!TickerMode.valuesOf(context).enabled) return false;
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return false;
    // Navigator.of는 Navigator의 context를 받으면 바깥이 아니라 자신을 돌려준다.
    final outer = context.findAncestorStateOfType<NavigatorState>();
    return outer == null || _isInFront(outer.context);
  }

  /// 체중 시트를 연다. 저장했으면 true다.
  Future<bool> _recordWeight(RecordsHomeState state, String entryPoint) async {
    final l10n = AppLocalizations.of(context);
    final pet = state.pet!;
    final start = state.startFor(state.today);
    final startWeight = start.weight.toStringAsFixed(1);

    final log =
        RecordInputLog.start(recordType: 'weight', entryPoint: entryPoint);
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
      date: state.today,
    );
    if (input == null || !mounted) return false;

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
      log.saved();
    } catch (_) {
      _showSaveError(l10n.error_saveWeightFailed);
      return false;
    }
    if (!mounted) return true;
    setState(() {
      _celebratedPetId = pet.id;
      _shelterGained = null;
    });
    return true;
  }

  /// 오늘 체중이 보인다. 쉼터가 잰 그날 첫 체중이면 손으로 저장한 것처럼 축하한다.
  Future<void> _seeFirstWeight(RecordsHomeState state) async {
    final petId = state.pet!.id;
    if (!mounted || _seen == (petId, state.today)) return;
    _seen = (petId, state.today);
    final celebration = await ref
        .read(shelterCelebrationViewModelProvider.notifier)
        .firstSeen(petId, state.weights, state.today);
    if (celebration == null || !mounted) return;
    setState(() {
      _celebratedPetId = petId;
      _shelterGained = celebration.gained;
    });
  }

  /// 사료 시트를 열고 고른 것을 저장한다. 사료를 저장했으면 true다.
  Future<bool> _recordFood(RecordsHomeState state, String entryPoint) async {
    final l10n = AppLocalizations.of(context);
    final pet = state.pet!;
    final opened = ref.read(clockProvider)();
    final log =
        RecordInputLog.start(recordType: 'food', entryPoint: entryPoint);
    final result = await showFoodSheet(
      context,
      title: l10n.foodSheet_title(pet.name),
      history: state.meals,
      date: state.today,
    );
    if (result == null || !mounted) return false;

    try {
      switch (result) {
        case FoodSkipped():
          await _skip(state, RecordStep.food);
          return false;
        case FoodPicked(:final foodId, :final foodName, :final grams):
          // 열어 둔 채 자정이 지났으면 연 때의 기록이다.
          final now = ref.read(clockProvider)();
          final at = DateUtils.isSameDay(now, state.today) ? now : opened;
          await ref.read(mealAddViewModelProvider.notifier).save(
                Meal(
                  petId: pet.id,
                  date: state.today,
                  hour: at.hour,
                  minute: at.minute,
                  foodId: foodId,
                  foodName: foodName,
                  grams: grams,
                ),
              );
          log.saved();
          return true;
      }
    } catch (_) {
      _showSaveError(l10n.error_saveFoodFailed);
      return false;
    }
  }

  /// 메모 시트를 열고 적은 것을 저장한다. 메모를 저장했으면 true다.
  Future<bool> _recordMemo(RecordsHomeState state) async {
    final l10n = AppLocalizations.of(context);
    final result = await showMemoSheet(context, title: l10n.memoSheet_title);
    if (result == null || !mounted) return false;

    try {
      switch (result) {
        case MemoSkipped():
          await _skip(state, RecordStep.memo);
          return false;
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
          if (askAngbaksa && mounted) {
            unawaited(
              openChat(context, birdIds: [state.pet!.id], day: state.today),
            );
          }
          return true;
      }
    } catch (_) {
      _showSaveError(l10n.error_saveMemoFailed);
      return false;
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

  /// 다른 화면이 [petId]로 부탁한 일을 한다.
  void _doRequested(String petId) {
    final request = ref.read(recordsRequestProvider);
    if (!mounted || request?.petId != petId) return;
    final state = ref.read(recordsHomeViewModelProvider).valueOrNull;
    if (state?.pet?.id != petId) return;

    _forgetRequest();
    if (request!.task == RecordsTask.graph) {
      ref.read(recordsCalendarViewModelProvider.notifier).openGraph(petId);
      setState(() => _section = _Section.calendar);
      return;
    }

    setState(() => _section = _Section.record);
    final step = request.task == RecordsTask.weigh
        ? RecordStep.weight
        : state!.nextStep;
    if (step != null) {
      unawaited(_record(step, state!, entryPoint: request.entryPoint));
    }
  }

  void _forgetRequest() =>
      ref.read(recordsRequestProvider.notifier).state = null;

  Future<void> _openShelterHint(ShelterHint hint, RecordsHomeState state) async {
    switch (hint) {
      case ShelterIntroHint():
        await context.pushNamed(ShelterRouteNames.intro);
      case ShelterQuestionHint(:final question):
        await ShelterReadingFlow(context, ref).ask(question);
      case ShelterLowBatteryHint(:final shelter) ||
          ShelterDisconnectedHint(:final shelter):
        await context.pushNamed(
          ShelterRouteNames.device,
          pathParameters: {'shelterId': shelter.id},
        );
      case ShelterMeasuredHint():
        final action = await showShelterDaySheet(context, state.pet!);
        if (!mounted) return;
        switch (action) {
          case ShelterDayAction.weighByHand:
            await _record(RecordStep.weight, state);
          case ShelterDayAction.openDay:
            _openToday(state.today);
          case null:
        }
      case ShelterNotYetHint():
    }
  }

  void _openToday(DateTime today) {
    ref.read(recordsCalendarViewModelProvider.notifier).open(today);
    setState(() => _section = _Section.calendar);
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
    // 날짜 상세에서 사료를 더해도 다음 단계로 넘어간다. 기록이 바뀐 것이라 화면은
    // 어차피 다시 그려진다.
    ref.listen(
      recordsHomeViewModelProvider.select((s) => s.valueOrNull?.nextStep),
      (before, _) {
        if (before == RecordStep.food || before == RecordStep.memo) {
          _celebratedPetId = null;
        }
      },
    );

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
            onUnlock: () {
              logButtonTap(context, 'weight_record_open');
              _record(
                RecordStep.weight,
                state,
                entryPoint: 'calendar_locked',
              );
            },
            onRefresh: _reload,
          ),
      };
      // 화면 이동이 끝나 이 탭이 보일 때 연다. 먼저 열면 이동하면서 시트가 닫힌다.
      if (ref.watch(recordsRequestProvider)?.petId == pet.id &&
          TickerMode.valuesOf(context).enabled) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _doRequested(pet.id),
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
                      onChanged: (section) {
                        if (section == _Section.calendar) {
                          logButtonTap(
                            context,
                            'calendar_open',
                            locked: ref.read(calendarUnlockedProvider) != true,
                          );
                        }
                        _forgetRequest();
                        ref
                            .read(recordsCalendarViewModelProvider.notifier)
                            .leaveGraph();
                        setState(() => _section = section);
                      },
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
                                    color: AppColors.textSecondary,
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
                        onTap: () {
                          if (bird.id != pet.id) {
                            logButtonTap(context, 'pet_switch');
                          }
                          _selectBird(bird);
                        },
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
    _forgetRequest();
    setState(() => _celebratedPetId = null);
    ref.read(activePetViewModelProvider.notifier).switchPet(bird.id);
  }

  Widget _buildBody(AppLocalizations l10n, RecordsHomeState state) {
    final received = ref.watch(healthStateViewModelProvider).valueOrNull;
    final health = received?.petId == state.pet!.id ? received : null;
    final weighedToday = state.weights.on(state.today) != null;
    // 방금 저장한 오늘 체중을 상세에서 지웠으면 축하를 거둔다.
    final celebrating = _celebratedPetId == state.pet!.id && weighedToday;
    if (weighedToday &&
        ref.watch(featureEnabledProvider(AppFeature.shelter)) &&
        TickerMode.valuesOf(context).enabled) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _seeFirstWeight(state),
      );
    }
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
                          showGain: celebrating &&
                              (_shelterGained ?? streak.justCounted),
                        ),
                      Expanded(
                        child: _BirdStage(
                          breedKey: state.pet!.breedKey,
                          // 방금 잰 체중이 서버에 닿기 전에도 앞선 단계를 그대로 둔다.
                          // 체중 한 번으로는 잘 바뀌지 않아서 그림이 깜박이지 않는다.
                          step: health?.bodyShape.step,
                          faint: state.weights.isEmpty,
                          onTap: () => openBirdProfile(context, state.pet!.id),
                          celebrating: celebrating,
                        ),
                      ),
                      _HealthLine(
                        weights: state.weights,
                        health: healthNow(
                          state.pet!.id,
                          state.weights,
                          received: health,
                          limits: ref
                              .watch(alertLimitsProvider(state.pet!.id))
                              .valueOrNull,
                          todayMood: state.progress.note?.mood,
                        ),
                        onTap: () => openBirdProfile(context, state.pet!.id),
                        // 오늘 체중이 있으면 기록 버튼은 이미 다음 단계다.
                        onReweigh: () => _record(RecordStep.weight, state),
                        onMark: () => showCareSheet(context, state.pet!.id),
                      ),
                      if (ref.watch(
                        shelterHintProvider(
                          _celebratedPetId == state.pet!.id &&
                              _shelterGained == null,
                        ),
                      )
                          case final hint?)
                        ShelterHintLine(
                          hint,
                          onTap: () => _openShelterHint(hint, state),
                        ),
                      if (ref.watch(dailyFlowProvider) case final flow?)
                        RecordButton(
                          pet: state.pet!,
                          flow: flow,
                          onStep: (step) {
                            switch (step) {
                              case RecordStep.weight:
                                logButtonTap(context, 'weight_record_open');
                              case RecordStep.food:
                                logButtonTap(context, 'food_record_open');
                              case RecordStep.memo:
                            }
                            _record(step, state);
                          },
                          onNextBird: _selectBird,
                        ),
                      // 단계를 마치면 기록 버튼은 다음 일로 넘어간다. 두 번째 체중과
                      // 끼니를 더하고 메모를 고치는 길은 오늘의 날짜 상세다.
                      if (weighedToday)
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
/// 누르면 새 프로필을 연다.
class _BirdStage extends StatelessWidget {
  const _BirdStage({
    required this.breedKey,
    required this.step,
    required this.faint,
    required this.celebrating,
    required this.onTap,
  });

  final String? breedKey;
  final BodyStep? step;
  final bool faint;
  final bool celebrating;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final duration = AppDurations.of(context, AppDurations.normal);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 160),
      child: Stack(
        children: [
          Positioned.fill(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Semantics(
                button: true,
                label: l10n.a11y_openBirdProfile,
                value: switch (step) {
                  final step? when !faint =>
                    l10n.bodyShape_position(step.number),
                  _ => null,
                },
                child: PressableScale(
                  onTap: onTap,
                  child: Stack(
                    children: [
                      BirdArt(
                        breedKey: breedKey,
                        step: step,
                        faint: faint,
                        width: 244,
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
          ),
        ],
      ),
    );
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
    required this.onMark,
  });

  final WeightHistory weights;
  final HealthState? health;
  final VoidCallback onTap;

  /// "한 번 더 재볼까요?"일 때 누르면 할 일.
  final VoidCallback onReweigh;

  /// 진료나 새의 상태를 표시한다. 표시하면 달라지는 알림에만 보인다.
  final VoidCallback onMark;

  @override
  Widget build(BuildContext context) {
    final attention = health?.message.needsAttention ?? false;
    final text = healthText(context, weights, health);
    final note = text.note;
    final l10n = AppLocalizations.of(context);
    final question = health?.notice?.canBeMarked ?? false
        ? l10n.healthNotice_mark
        : careEndedQuestion(l10n, health);

    return PerchCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      onTap: health?.message == HealthMessage.reweigh ? onReweigh : onTap,
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          PerchIcon(
            PerchIconData.angbaksaFace,
            size: 20,
            color:
                attention ? AppColors.statusCaution : AppColors.textSecondary,
          ),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    text.line,
                    semanticsLabel: spokenHealthText(text.line),
                    style: PerchText.bodyS.copyWith(
                      color: attention || text.status == null
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                    ),
                  ),
                  if (text.advice case final advice?)
                    Text(
                      advice,
                      style: PerchText.bodyS.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  if (note != null)
                    Text(
                      note,
                      style: PerchText.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  if (question != null)
                    InlineAction(label: question, onTap: onMark),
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
}
