import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../models/breed_standard.dart';
import '../../../theme/colors.dart';
import '../../../theme/radius.dart';
import '../../../theme/spacing.dart';
import '../../../theme/typography.dart';
import '../../../utils/credential_rules.dart';
import '../../../utils/korean_particle.dart';
import '../../../view_models/pet/bird_registration_view_model.dart';
import '../../../widgets/perch/perch.dart';
import '../../../widgets/pressable_scale.dart';
import 'option_tile.dart';

/// 종 고르기 (Figma N2, O7).
class SpeciesStep extends ConsumerWidget {
  const SpeciesStep({super.key, required this.query});

  /// 검색어. 단계를 오가도 남도록 화면이 갖는다.
  final TextEditingController query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(birdRegistrationViewModelProvider);
    final name = state.trimmedName;
    return QuestionBody(
      title: l10n.birdRegister_speciesTitle(
        l10n.localeName == 'ko' ? withParticle(name, '은', '는') : name,
      ),
      children: [
        SpeciesPicker(
          query: query,
          selected: state.species,
          onSelect: ref
              .read(birdRegistrationViewModelProvider.notifier)
              .selectSpecies,
        ),
      ],
    );
  }
}

/// 검색란과 종 목록. 표에 없는 종은 적은 이름 그대로 쓸 수 있다.
class SpeciesPicker extends ConsumerWidget {
  const SpeciesPicker({
    super.key,
    required this.query,
    required this.selected,
    required this.onSelect,
    this.onSheet = false,
  });

  final TextEditingController query;
  final SpeciesAnswer? selected;
  final ValueChanged<SpeciesAnswer> onSelect;
  final bool onSheet;

  static String _label(BreedStandard breed, AppLocalizations l10n) =>
      switch (breed.breedVariant) {
        'standard' => breed.baseName,
        'exhibition' => l10n.birdRegister_speciesExhibition(breed.baseName),
        _ => breed.displayName,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final breeds = ref.watch(breedListProvider);

    _SpeciesRow row(String label, SpeciesAnswer answer) => _SpeciesRow(
          label: label,
          selected: selected == answer,
          onTap: () {
            FocusScope.of(context).unfocus();
            onSelect(answer);
          },
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        PerchTextField(
          controller: query,
          hint: l10n.birdRegister_speciesSearch,
          maxLength: maxNameLength,
          onSheet: onSheet,
          textInputAction: TextInputAction.search,
        ),
        ValueListenableBuilder(
          valueListenable: query,
          builder: (context, value, _) {
            final typed = value.text.trim();
            final known = breeds.valueOrNull ?? const <BreedStandard>[];
            return PerchCard(
              padding: EdgeInsets.symmetric(
                horizontal: onSheet ? 0 : AppSpacing.md,
                vertical: onSheet ? 0 : AppSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (breeds.isLoading)
                    const _Loading()
                  else if (breeds.hasError)
                    _LoadError(onRetry: () => ref.invalidate(breedListProvider))
                  else
                    for (final breed in searchBreeds(known, typed))
                      row(
                        _label(breed, l10n),
                        KnownBreed(breed.id, _label(breed, l10n)),
                      ),
                  if (typed.isNotEmpty &&
                      !breeds.isLoading &&
                      !hasExactBreed(known, typed))
                    row(
                      l10n.birdRegister_speciesCustom(typed),
                      TypedSpecies(typed),
                    ),
                  row(l10n.birdRegister_speciesUnknown, const UnknownSpecies()),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _SpeciesRow extends StatelessWidget {
  const _SpeciesRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: PressableScale(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: selected ? AppColors.surfaceSunken : AppColors.surfaceCard,
            borderRadius: AppRadius.radiusMd,
          ),
          child: Text(
            label,
            style: selected
                ? PerchText.label.copyWith(color: AppColors.textPrimary)
                : PerchText.bodyS.copyWith(color: AppColors.textSecondary),
          ),
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 88,
      child: Center(
        child: SizedBox.square(
          dimension: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Text(
            l10n.birdRegister_speciesLoadError,
            style: PerchText.bodyS.copyWith(color: AppColors.textPrimary),
          ),
          PerchButton.secondary(
            label: l10n.hc_retry,
            size: PerchButtonSize.small,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}
