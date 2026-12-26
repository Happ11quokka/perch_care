import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/shelter.dart';
import '../../router/app_tab.dart';
import '../../router/navigation_extensions.dart';
import '../../router/routes/bird_routes.dart';
import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/pet/breed_name.dart';
import '../../view_models/shelter/shelter_setup_view_model.dart';
import '../../widgets/perch/perch.dart';
import 'shelter_step_layout.dart';
import 'wifi_steps.dart';

/// 쉼터 연결 (Figma D1~D8). 닫으면 프로필, 마치면 기록 탭으로 간다.
///
/// [onExit]이 있으면 닫거나 마쳤을 때 그것을 대신 부른다 (첫 사용 흐름).
class ShelterSetupScreen extends ConsumerStatefulWidget {
  const ShelterSetupScreen({super.key, this.onExit}) : shelter = null, zero = false;

  /// 연결한 쉼터의 영점만 다시 맞춘다. 마치면 앞 화면으로 돌아간다.
  const ShelterSetupScreen.zero(Shelter this.shelter, {super.key})
    : onExit = null,
      zero = true;

  /// 연결한 쉼터를 쓰는 새만 다시 고른다. 마치면 앞 화면으로 돌아간다.
  const ShelterSetupScreen.birds(Shelter this.shelter, {super.key})
    : onExit = null,
      zero = false;

  final void Function(BuildContext context)? onExit;
  final Shelter? shelter;
  final bool zero;

  @override
  ConsumerState<ShelterSetupScreen> createState() => _ShelterSetupScreenState();
}

class _ShelterSetupScreenState extends ConsumerState<ShelterSetupScreen> {
  @override
  void initState() {
    super.initState();
    final shelter = widget.shelter;
    if (shelter == null) return;
    Future.microtask(() {
      if (!mounted) return;
      final viewModel = ref.read(shelterSetupViewModelProvider.notifier);
      widget.zero ? viewModel.openZero(shelter) : viewModel.openBirds(shelter);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(shelterSetupViewModelProvider);
    final single = widget.shelter != null;
    // 첫 프레임에는 아직 연결 흐름의 첫 단계다.
    if (single && !state.single) {
      return const Scaffold(backgroundColor: AppColors.surfacePage);
    }
    final isDone = state.step == ShelterSetupStep.done;

    void exit(String location) {
      final onExit = widget.onExit;
      onExit == null ? context.go(location) : onExit(context);
    }

    void back() {
      if (isDone) {
        exit(AppTab.records.path);
      } else if (!ref.read(shelterSetupViewModelProvider.notifier).back()) {
        context.popOrGo(AppTab.profile.path);
      }
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) back();
      },
      child: Scaffold(
        backgroundColor: AppColors.surfacePage,
        body: SafeArea(
          child: _Step(
            state: state,
            onBack: back,
            onClose: isDone || single ? null : () => exit(AppTab.profile.path),
          ),
        ),
      ),
    );
  }
}

class _Step extends ConsumerWidget {
  const _Step({required this.state, required this.onBack, this.onClose});

  final ShelterSetupState state;
  final VoidCallback onBack;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final viewModel = ref.read(shelterSetupViewModelProvider.notifier);
    final stepNumber = state.stepNumber;

    Widget layout({
      bool centered = false,
      required List<Widget> children,
      List<Widget> actions = const [],
    }) => ShelterStepLayout(
      key: ValueKey(state.step),
      onBack: onBack,
      onClose: onClose,
      progress: stepNumber == null ? null : (stepNumber, state.totalSteps),
      centered: centered,
      actions: actions,
      children: children,
    );

    switch (state.step) {
      case ShelterSetupStep.prepare:
        return layout(
          centered: true,
          children: [
            const BlinkingHub(),
            ShelterStepTitle(
              l10n.shelter_prepareTitle,
              body: l10n.shelter_prepareBody,
              centered: true,
            ),
            ShelterStepNote(
              l10n.shelter_prepareCharge,
              align: TextAlign.center,
            ),
          ],
          actions: [
            PerchButton(
              label: l10n.shelter_prepareDone,
              onPressed: viewModel.search,
            ),
          ],
        );

      case ShelterSetupStep.search:
        return layout(
          centered: true,
          children: [
            const BlinkingHub(),
            const SearchingDots(),
            ShelterStepTitle(l10n.shelter_searchTitle, centered: true),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                PerchButton.text(
                  label: l10n.shelter_searchGiveUp,
                  onPressed: viewModel.giveUpSearch,
                ),
              ],
            ),
          ],
        );

      case ShelterSetupStep.notFound:
        return layout(
          children: [
            ShelterStepTitle(l10n.shelter_notFoundTitle),
            PerchCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.md,
                children: [
                  for (final check in [
                    l10n.shelter_notFoundLights,
                    l10n.shelter_notFoundBluetooth,
                    l10n.shelter_notFoundNear,
                  ])
                    Text(
                      '· $check',
                      style: PerchText.body.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                ],
              ),
            ),
          ],
          actions: [
            PerchButton(
              label: l10n.shelter_searchAgain,
              onPressed: viewModel.search,
            ),
          ],
        );

      case ShelterSetupStep.found:
        return layout(
          children: [
            ShelterStepTitle(l10n.shelter_foundTitle),
            for (final device in state.nearby)
              PerchCard(
                onTap: state.busy ? null : () => viewModel.connect(device),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 40),
                  child: Row(
                    spacing: AppSpacing.md,
                    children: [
                      const PerchIcon(PerchIconData.shelter),
                      Expanded(
                        child: Text(
                          l10n.shelter_nameWithCode(shelterCode(device.serial)),
                          style: PerchText.body.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (state.busy)
                        const SearchingDots()
                      else
                        Text(
                          l10n.shelter_connect,
                          style: PerchText.button.copyWith(
                            color: AppColors.brandTextOnLight,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            if (state.error case final error?)
              ShelterStepError(
                error == ShelterSetupError.taken
                    ? l10n.shelter_errorTaken
                    : l10n.shelter_errorConnect,
              ),
          ],
        );

      case ShelterSetupStep.wifi:
        return layout(
          children: [WifiListStep(state: state)],
          actions: [
            if (state.error != null || (state.networks?.isEmpty ?? false))
              PerchButton(
                label: l10n.shelter_searchAgain,
                onPressed: viewModel.loadNetworks,
              ),
          ],
        );

      case ShelterSetupStep.wifiPassword:
        // 비밀번호 칸과 버튼이 함께 움직여 틀까지 맡긴다.
        return WifiPasswordStep(
          state: state,
          layout: (children, actions) =>
              layout(children: children, actions: actions),
        );

      case ShelterSetupStep.install:
        return layout(
          centered: true,
          children: [
            ShelterImage.full.build(width: 160),
            ShelterStepTitle(l10n.shelter_installTitle, centered: true),
            PerchCard(
              child: Column(
                spacing: AppSpacing.md,
                children: [
                  for (final check in [
                    l10n.shelter_installScrew,
                    l10n.shelter_installWire,
                    l10n.shelter_installOpening,
                  ])
                    Row(
                      spacing: AppSpacing.sm,
                      children: [
                        const PerchCheckCircle(selected: true),
                        Expanded(
                          child: Text(
                            check,
                            style: PerchText.body.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
          actions: [
            PerchButton(
              label: l10n.shelter_installDone,
              onPressed: viewModel.setZero,
            ),
          ],
        );

      case ShelterSetupStep.zero:
        final error = state.error;
        return layout(
          centered: true,
          children: [
            ShelterImage.open.build(width: 180),
            if (error == null) ...[
              ShelterStepTitle(
                l10n.shelter_zeroTitle,
                body: l10n.shelter_zeroBody,
                centered: true,
              ),
              const SizedBox(
                width: 220,
                child: LinearProgressIndicator(
                  minHeight: 4,
                  color: AppColors.textPrimary,
                  backgroundColor: AppColors.surfaceSunken,
                  borderRadius: AppRadius.radiusFull,
                ),
              ),
            ] else if (error == ShelterSetupError.notEmpty)
              ShelterStepTitle(
                l10n.shelter_zeroNotEmptyTitle,
                body: l10n.shelter_zeroNotEmptyBody,
                centered: true,
              )
            else
              ShelterStepTitle(
                l10n.shelter_zeroFailedTitle,
                body: l10n.shelter_zeroFailedBody,
                centered: true,
              ),
          ],
          actions: [
            if (error != null)
              PerchButton(
                label: l10n.shelter_zeroRetry,
                onPressed: viewModel.setZero,
              ),
          ],
        );

      case ShelterSetupStep.zeroDone:
        return layout(
          centered: true,
          children: [
            ShelterImage.open.build(width: 180),
            ShelterStepTitle(l10n.shelter_zeroDoneTitle, centered: true),
            Text(
              '${state.zeroGrams!.toStringAsFixed(1)}g',
              style: PerchText.displayNum.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ],
          actions: [
            PerchButton(
              label: state.single ? l10n.shelter_birdsDone : l10n.shelter_next,
              onPressed: state.single ? onBack : viewModel.loadBirds,
            ),
          ],
        );

      case ShelterSetupStep.birds:
        final birds = state.birds;
        return layout(
          children: [
            ShelterStepTitle(l10n.shelter_birdsTitle),
            if (birds == null && state.error == null)
              const Center(child: SearchingDots())
            else if (birds != null && birds.isNotEmpty) ...[
              ShelterRows(
                verticalPadding: AppSpacing.lg,
                children: [
                  for (final bird in birds)
                    _BirdRow(
                      bird: bird,
                      selected: state.selectedPetIds.contains(bird.pet.id),
                      onTap: () => viewModel.toggleBird(bird.pet.id),
                    ),
                ],
              ),
              ShelterStepNote(l10n.shelter_birdsHint),
            ] else if (birds != null)
              Text(
                l10n.records_noBird,
                style: PerchText.body.copyWith(color: AppColors.textSecondary),
              ),
            if (state.error != null)
              ShelterStepError(
                birds == null ? l10n.error_loadPet : l10n.shelter_errorBirds,
              ),
          ],
          actions: [
            if (birds == null && state.error != null)
              PerchButton(label: l10n.hc_retry, onPressed: viewModel.loadBirds)
            else if (birds != null && birds.isEmpty)
              PerchButton(
                label: l10n.a11y_addBird,
                onPressed: () async {
                  await context.pushNamed(BirdRouteNames.register);
                  if (context.mounted) unawaited(viewModel.loadBirds());
                },
              )
            else
              PerchButton(
                label: l10n.shelter_birdsDone,
                onPressed: state.busy || state.selectedPetIds.isEmpty
                    ? null
                    : () async {
                        final saved = await viewModel.saveBirds();
                        if (saved && state.single && context.mounted) onBack();
                      },
              ),
          ],
        );

      case ShelterSetupStep.done:
        return layout(
          centered: true,
          children: [
            ShelterImage.withBird.build(width: 200),
            ShelterStepTitle(
              l10n.shelter_doneTitle,
              body: l10n.shelter_doneBody,
              centered: true,
            ),
          ],
          actions: [
            PerchButton(label: l10n.shelter_toRecords, onPressed: onBack),
          ],
        );
    }
  }
}

class _BirdRow extends ConsumerWidget {
  const _BirdRow({
    required this.bird,
    required this.selected,
    required this.onTap,
  });

  final ShelterBirdOption bird;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final weight = bird.lastWeight;
    final breed = ref.watchBreedName(bird.pet);
    return MergeSemantics(
      child: Semantics(
        checked: selected,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Row(
              spacing: AppSpacing.md,
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        [bird.pet.name, ?breed].join(' · '),
                        style: PerchText.body.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                      ShelterStepNote(
                        weight == null
                            ? l10n.shelter_birdNoWeight
                            : l10n.shelter_birdWeight(
                                weight.toStringAsFixed(1),
                              ),
                      ),
                    ],
                  ),
                ),
                PerchCheckCircle(selected: selected),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
