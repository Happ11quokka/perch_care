import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/pet.dart';
import '../../providers/repository_providers.dart';
import '../../router/chat_navigation.dart';
import '../../router/photo_check_navigation.dart';
import '../../router/route_names.dart';
import '../../router/routes/bird_routes.dart';
import '../../services/analytics/button_tap.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/angbaksa/ai_quota_view_model.dart';
import '../../view_models/angbaksa/bird_today_view_model.dart';
import '../../view_models/angbaksa/consult_birds_view_model.dart';
import '../../view_models/angbaksa/greeting.dart';
import '../../view_models/pet/active_pet_view_model.dart';
import '../../view_models/records/records_home_view_model.dart';
import '../../widgets/perch/perch.dart';
import '../hospital/emergency_sheet.dart';
import 'ask_bar.dart';
import 'greeting_card.dart';
import 'pick_bird.dart';
import 'question_limit_card.dart';

/// 앵박사 탭 첫 화면 (A0, 한도에 도달하면 A7).
///
/// 대화는 `openChat`으로 연다.
class AngbaksaHomeScreen extends ConsumerStatefulWidget {
  const AngbaksaHomeScreen({super.key});

  @override
  ConsumerState<AngbaksaHomeScreen> createState() => _AngbaksaHomeScreenState();
}

class _AngbaksaHomeScreenState extends ConsumerState<AngbaksaHomeScreen> {
  final _input = TextEditingController();
  late final AppLifecycleListener _lifecycle;
  bool _wasVisible = true;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _reload);
    // 급할 때 인터넷이 없어도 병원 전화번호를 볼 수 있게 미리 받아 둔다.
    unawaited(ref.read(hospitalRepositoryProvider).prepareForOffline());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 탭은 닫히지 않고 남으므로, 다시 보일 때 기록과 남은 질문 수를 새로 읽는다.
    final isVisible = TickerMode.valuesOf(context).enabled;
    if (isVisible && !_wasVisible) _reload();
    _wasVisible = isVisible;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _input.dispose();
    super.dispose();
  }

  void _reload() {
    unawaited(ref.read(aiQuotaViewModelProvider.notifier).refresh());
    for (final id in ref.read(consultBirdsViewModelProvider).selectedIds) {
      unawaited(ref.read(birdTodayViewModelProvider(id).notifier).refresh());
    }
  }

  void _ask(String question, {bool suggested = false}) {
    final text = question.trim();
    if (text.isEmpty) return;
    FocusScope.of(context).unfocus();
    unawaited(
      openChat(
        context,
        birdIds: ref.read(consultBirdsViewModelProvider).selectedIds,
        question: text,
        suggested: suggested,
      ),
    );
  }

  void _toggleBird(Pet bird) {
    // 빼는 것은 다른 새로 바꾸는 것이 아니다.
    if (!ref.read(consultBirdsViewModelProvider).selectedIds.contains(bird.id)) {
      logButtonTap(context, 'pet_switch');
    }
    final added =
        ref.read(consultBirdsViewModelProvider.notifier).toggle(bird.id);
    if (!added) {
      PerchToast.show(
        context,
        AppLocalizations.of(context).angbaksa_twoBirdsMax,
      );
    }
  }

  Future<void> _checkPhoto(List<Pet> birds) async {
    logButtonTap(context, 'photo_check_open');
    final birdId = await pickBird(
      context,
      [for (final bird in birds) (id: bird.id, name: bird.name)],
      title: AppLocalizations.of(context).angbaksa_photoWhich,
    );
    if (birdId == null || !mounted) return;
    final result = await openPhotoCheck(context, petId: birdId);
    if (result == null || !result.askAngbaksa || !mounted) return;
    unawaited(
      openChatWithPhoto(context, birdId: birdId, record: result.record),
    );
  }

  void _onGreetingAction(Greeting greeting, GreetingAction action) {
    switch (action) {
      case GreetingAction.register:
        context.pushNamed(BirdRouteNames.register);
      case GreetingAction.recordWeight:
        logButtonTap(context, 'record_go');
        unawaited(_openRecords(greeting.birds.first, RecordsTask.weigh));
      case GreetingAction.continueRecord:
        logButtonTap(context, 'record_go');
        unawaited(_openRecords(greeting.birds.first, RecordsTask.nextStep));
      case GreetingAction.viewRecords:
        unawaited(_openRecords(greeting.birds.first));
      case GreetingAction.ask:
        // 두 마리를 골랐어도 카드가 말한 새만 묻는다.
        unawaited(
          openChat(
            context,
            birdIds: [greeting.birds.first.id],
            question: AppLocalizations.of(context).angbaksa_lookQuestion,
            suggested: true,
          ),
        );
    }
  }

  /// 기록 탭은 활성 새를 보여 주므로 [bird]로 바꾸고 연다.
  Future<void> _openRecords(Pet? bird, [RecordsTask? task]) async {
    final message = AppLocalizations.of(context).angbaksa_switchFailed;
    final container = ProviderScope.containerOf(context, listen: false);
    final request = container.read(recordsRequestProvider.notifier);
    final switching = bird == null
        ? null
        : container
            .read(activePetViewModelProvider.notifier)
            .switchPet(bird.id);
    if (bird != null && task != null) {
      request.state =
          (petId: bird.id, task: task, entryPoint: 'angbaksa_card');
    }
    context.goNamed(RouteNames.records);
    if (bird == null) return;

    await switching;
    if (container.read(activePetViewModelProvider).valueOrNull?.id == bird.id) {
      return;
    }
    // 못 바꿨다. 나중에 이 새를 고를 때 시트가 갑자기 열리지 않게 거둔다.
    if (request.state?.petId == bird.id) request.state = null;
    if (mounted) {
      PerchToast.show(
        context,
        message,
        duration: AppDurations.snackBarDisplay,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final birds = ref.watch(consultBirdsViewModelProvider);
    final greeting = ref.watch(greetingProvider);
    final quota = ref.watch(currentQuotaProvider);
    final exhausted = quota != null && quota.questions.remaining <= 0;

    var action = greeting?.action;
    if (exhausted) {
      // 물을 수 없으니 기록으로 보낸다. 아래 한도 카드에 이미 같은 버튼이 있다.
      if (action == GreetingAction.ask ||
          action == GreetingAction.viewRecords) {
        action = null;
      }
    }

    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(
              onPastChats: () => unawaited(openPastChats(context)),
            ),
            if (birds.all.isNotEmpty)
              _BirdRow(birds: birds, onTap: _toggleBird),
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.xl,
                  children: [
                    GreetingCard(
                      greeting: greeting,
                      onAction: greeting == null || action == null
                          ? null
                          : () => _onGreetingAction(greeting, action!),
                    ),
                    Text(
                      l10n.angbaksa_aiNotice,
                      textAlign: TextAlign.center,
                      style: PerchText.caption
                          .copyWith(color: AppColors.textSecondary),
                    ),
                    if (exhausted)
                      QuestionLimitCard(
                        limit: quota.questions.limit,
                        resetsAt: quota.resetsAt,
                        onViewRecords: () =>
                            _openRecords(birds.selected.firstOrNull),
                      )
                    else ...[
                      _QuickQuestions(
                        questions: quickQuestionsFor(greeting),
                        onAsk: (question) {
                          logButtonTap(context, 'chat_suggestion');
                          _ask(question, suggested: true);
                        },
                      ),
                      if (quota != null)
                        Text(
                          l10n.angbaksa_remaining(quota.questions.remaining),
                          textAlign: TextAlign.center,
                          style: PerchText.caption
                              .copyWith(color: AppColors.textSecondary),
                        ),
                    ],
                  ],
                ),
              ),
            ),
            if (!exhausted)
              AskBar(
                controller: _input,
                hint: birds.selected.isEmpty
                    ? l10n.angbaksa_inputHintNoBird
                    : l10n.angbaksa_inputHint(birdNames(birds.selected)),
                onSend: () {
                  final text = _input.text;
                  if (text.trim().isEmpty) return;
                  _input.clear();
                  _ask(text);
                },
                onPhoto: birds.selected.isEmpty
                    ? null
                    : () => _checkPhoto(birds.selected),
              ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onPastChats});

  final VoidCallback onPastChats;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PerchTopBar(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      title: l10n.bottomNav_angbaksa,
      actions: [
        IconButton(
          tooltip: l10n.angbaksa_pastChats,
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          onPressed: onPastChats,
          icon: const PerchIcon(PerchIconData.history),
        ),
        // 한도에 도달해도 보인다.
        const EmergencyButton(),
      ],
    );
  }
}

class _BirdRow extends StatelessWidget {
  const _BirdRow({required this.birds, required this.onTap});

  final ConsultBirds birds;
  final ValueChanged<Pet> onTap;

  @override
  Widget build(BuildContext context) {
    final selected = birds.selectedIds.toSet();
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Row(
          spacing: 6,
          children: [
            for (final bird in birds.all)
              BirdChip(
                name: bird.name,
                selected: selected.contains(bird.id),
                onTap: () => onTap(bird),
              ),
          ],
        ),
      ),
    );
  }
}

class _QuickQuestions extends StatelessWidget {
  const _QuickQuestions({required this.questions, required this.onAsk});

  final List<QuickQuestion> questions;
  final ValueChanged<String> onAsk;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.sm,
      children: [
        Text(
          l10n.angbaksa_quickTitle,
          style: PerchText.caption.copyWith(color: AppColors.textSecondary),
        ),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            for (final question in questions)
              PerchChip(
                label: _text(l10n, question),
                selected: false,
                onTap: () => onAsk(_text(l10n, question)),
              ),
          ],
        ),
      ],
    );
  }

  static String _text(AppLocalizations l10n, QuickQuestion question) =>
      switch (question) {
        QuickQuestion.weightLess => l10n.angbaksa_quickWeightLess,
        QuickQuestion.weightMore => l10n.angbaksa_quickWeightMore,
        QuickQuestion.recordsDiffer => l10n.angbaksa_quickRecordsDiffer,
        QuickQuestion.growing => l10n.angbaksa_quickGrowing,
        QuickQuestion.howToWeigh => l10n.angbaksa_quickHowToWeigh,
        QuickQuestion.plucking => l10n.angbaksa_quickPlucking,
        QuickQuestion.droppings => l10n.angbaksa_quickDroppings,
        QuickQuestion.noEnergy => l10n.angbaksa_quickNoEnergy,
        QuickQuestion.weightNormal => l10n.angbaksa_quickWeightNormal,
      };
}
