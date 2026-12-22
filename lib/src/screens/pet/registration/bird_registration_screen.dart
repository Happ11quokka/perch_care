import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../models/pet.dart';
import '../../../theme/colors.dart';
import '../../../theme/durations.dart';
import '../../../theme/radius.dart';
import '../../../theme/spacing.dart';
import '../../../theme/typography.dart';
import '../../../utils/error_handler.dart';
import '../../../utils/korean_particle.dart';
import '../../../view_models/pet/bird_registration_view_model.dart';
import '../../../widgets/perch/perch.dart';
import 'birth_step.dart';
import 'option_tile.dart';
import 'species_step.dart';

/// 새 등록 (Figma N1~N5, O6~O10). 이름 → 종 → 나이 → 성별을 한 화면씩 묻는다.
///
/// 새 추가와 첫 새 등록이 함께 쓴다. 나가는 길은 모두 여는 쪽이 정한다.
class BirdRegistrationScreen extends ConsumerStatefulWidget {
  const BirdRegistrationScreen({
    super.key,
    this.isFirstBird = false,
    required this.onClose,
    required this.onRecordFirstWeight,
    required this.onLater,
  });

  /// 가입 직후 첫 새를 등록하는 중이다. 머리 문구만 다르다.
  final bool isFirstBird;

  /// 등록하지 않고 나갔다.
  final VoidCallback onClose;

  /// 등록을 마치고 "첫 체중 기록하기"를 눌렀다. 이 새가 활성 새다.
  final ValueChanged<Pet> onRecordFirstWeight;

  /// 등록을 마치고 첫 체중을 미뤘다.
  final ValueChanged<Pet> onLater;

  @override
  ConsumerState<BirdRegistrationScreen> createState() =>
      _BirdRegistrationScreenState();
}

class _BirdRegistrationScreenState
    extends ConsumerState<BirdRegistrationScreen> {
  final _name = TextEditingController();
  final _speciesQuery = TextEditingController();

  BirdRegistrationViewModel get _viewModel =>
      ref.read(birdRegistrationViewModelProvider.notifier);

  @override
  void dispose() {
    _name.dispose();
    _speciesQuery.dispose();
    super.dispose();
  }

  void _back() {
    FocusScope.of(context).unfocus();
    final registered = ref.read(birdRegistrationViewModelProvider).registered;
    if (registered != null) {
      widget.onLater(registered);
    } else if (!_viewModel.back()) {
      widget.onClose();
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    FocusScope.of(context).unfocus();
    try {
      await action();
    } catch (e) {
      if (!mounted) return;
      PerchToast.show(
        context,
        ErrorHandler.getUserMessage(
          e,
          AppLocalizations.of(context),
          context: ErrorContext.petSave,
        ),
        duration: const Duration(seconds: 3),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(birdRegistrationViewModelProvider);
    final registered = state.registered;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: AppColors.surfacePage,
        body: SafeArea(
          child: registered == null
              ? _buildQuestion(state)
              : _RegisteredBody(
                  name: registered.name,
                  onRecordFirstWeight: () =>
                      widget.onRecordFirstWeight(registered),
                  onLater: () => widget.onLater(registered),
                ),
        ),
      ),
    );
  }

  Widget _buildQuestion(BirdRegistrationState state) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        _StepHeader(
          title: widget.isFirstBird
              ? l10n.birdRegister_first
              : l10n.birdRegister_add,
          step: state.step.index + 1,
          onBack: _back,
        ),
        Expanded(
          child: GestureDetector(
            onTap: () => FocusScope.of(context).unfocus(),
            child: AnimatedSwitcher(
              duration: AppDurations.of(context, AppDurations.quick),
              layoutBuilder: (current, previous) => Stack(
                fit: StackFit.expand,
                children: [...previous, ?current],
              ),
              child: SingleChildScrollView(
                key: ValueKey(state.step),
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: switch (state.step) {
                  BirdRegistrationStep.name => _buildName(l10n),
                  BirdRegistrationStep.species =>
                    SpeciesStep(query: _speciesQuery),
                  BirdRegistrationStep.birth => const BirthStep(),
                  _ => _buildGender(l10n, state),
                },
              ),
            ),
          ),
        ),
        _Footer(
          children: [
            PerchButton(
              label: l10n.birdRegister_next,
              onPressed:
                  state.canContinue ? () => _run(_viewModel.next) : null,
            ),
            if (state.step == BirdRegistrationStep.gender)
              PerchButton.text(
                label: l10n.birdRegister_skip,
                onPressed:
                    state.saving ? null : () => _run(_viewModel.skipGender),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildName(AppLocalizations l10n) {
    return QuestionBody(
      title: l10n.birdRegister_nameTitle,
      children: [
        PerchTextField(
          controller: _name,
          label: l10n.birdRegister_nameLabel,
          hint: l10n.pet_name_hint,
          autofocus: true,
          maxLength: 50,
          textInputAction: TextInputAction.next,
          onChanged: _viewModel.setName,
          onSubmitted: (_) => _run(_viewModel.next),
        ),
      ],
    );
  }

  Widget _buildGender(AppLocalizations l10n, BirdRegistrationState state) {
    return QuestionBody(
      title: l10n.birdRegister_genderTitle(state.trimmedName),
      children: [
        for (final (value, label) in [
          ('male', l10n.pet_genderMale),
          ('female', l10n.pet_genderFemale),
          ('unknown', l10n.pet_genderUnknown),
        ])
          OptionTile(
            label: label,
            selected: state.gender == value,
            onTap: () => _viewModel.selectGender(value),
          ),
      ],
    );
  }
}

/// 단계 머리 (Figma "StepHeader"): 닫기·뒤로, 제목, 진행 막대 4칸.
class _StepHeader extends StatelessWidget {
  const _StepHeader({
    required this.title,
    required this.step,
    required this.onBack,
  });

  static const int _steps = 4;

  final String title;
  final int step;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isFirst = step == 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.xs,
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: isFirst ? l10n.a11y_close : l10n.a11y_goBack,
                onPressed: onBack,
                padding: EdgeInsets.zero,
                alignment: Alignment.centerLeft,
                constraints: const BoxConstraints.tightFor(width: 44, height: 44),
                icon: PerchIcon(
                  isFirst ? PerchIconData.close : PerchIconData.back,
                  size: 20,
                ),
              ),
              Expanded(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: PerchText.caption
                      .copyWith(color: AppColors.textSecondary),
                ),
              ),
              const SizedBox(width: 44),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Semantics(
            label: l10n.birdRegister_progress(step),
            child: Row(
              spacing: AppSpacing.xs,
              children: [
                for (var i = 1; i <= _steps; i++)
                  Expanded(
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color: i <= step
                            ? AppColors.textPrimary
                            : AppColors.surfaceSunken,
                        borderRadius: AppRadius.radiusFull,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 화면 아래 버튼 묶음 (Figma "StepFooter").
class _Footer extends StatelessWidget {
  const _Footer({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.sm,
        AppSpacing.xl,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs,
        children: children,
      ),
    );
  }
}

/// 등록 완료 (Figma N5, O10).
class _RegisteredBody extends StatelessWidget {
  const _RegisteredBody({
    required this.name,
    required this.onRecordFirstWeight,
    required this.onLater,
  });

  final String name;
  final VoidCallback onRecordFirstWeight;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final object = l10n.localeName == 'ko' ? withParticle(name, '을', '를') : name;
    return Column(
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                spacing: AppSpacing.lg,
                children: [
                  // 모든 종이 당분간 왕관앵무 그림을 쓴다.
                  SvgPicture.asset(
                    'assets/images/bird/cockatiel_lv0.svg',
                    width: 200,
                    height: 260,
                    excludeFromSemantics: true,
                  ),
                  Semantics(
                    header: true,
                    liveRegion: true,
                    child: Text(
                      l10n.birdRegister_doneTitle(object),
                      textAlign: TextAlign.center,
                      style: PerchText.titleL
                          .copyWith(color: AppColors.textPrimary),
                    ),
                  ),
                  Text(
                    l10n.birdRegister_doneMessage(name),
                    textAlign: TextAlign.center,
                    style: PerchText.bodyS
                        .copyWith(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ),
        ),
        _Footer(
          children: [
            PerchButton(
              label: l10n.birdRegister_firstWeight,
              onPressed: onRecordFirstWeight,
            ),
            PerchButton.text(
              label: l10n.birdRegister_later,
              onPressed: onLater,
            ),
          ],
        ),
      ],
    );
  }
}
