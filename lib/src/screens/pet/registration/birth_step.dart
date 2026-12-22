import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../models/pet_birth.dart';
import '../../../theme/colors.dart';
import '../../../theme/typography.dart';
import '../../../utils/korean_particle.dart';
import '../../../view_models/pet/bird_registration_view_model.dart';
import '../../../widgets/perch/perch.dart';
import 'birth_answers.dart';
import 'option_tile.dart';

/// 나이와 가족이 된 날 (Figma N3, N3 대략 나이, O8).
class BirthStep extends ConsumerStatefulWidget {
  const BirthStep({super.key});

  @override
  ConsumerState<BirthStep> createState() => _BirthStepState();
}

class _BirthStepState extends ConsumerState<BirthStep> {
  final _birthText = TextEditingController();
  final _adoptionText = TextEditingController();

  BirdRegistrationViewModel get _viewModel =>
      ref.read(birdRegistrationViewModelProvider.notifier);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _showDates();
  }

  @override
  void dispose() {
    _birthText.dispose();
    _adoptionText.dispose();
    super.dispose();
  }

  /// 고른 날짜를 입력란에 적는다.
  void _showDates() {
    final l10n = AppLocalizations.of(context);
    final BirdRegistrationState(:birthday, :adoptionDate) =
        ref.read(birdRegistrationViewModelProvider);
    _birthText.text = birthText(l10n, birthday) ?? '';
    _adoptionText.text = adoptionDate == null
        ? ''
        : DateFormat.yMMMMd(l10n.localeName).format(adoptionDate);
  }

  Future<void> _pickBirthday(PetBirth? current) async {
    final picked = await pickBirthday(context, current);
    if (picked == null || !mounted) return;
    _viewModel.setBirthday(picked);
    _showDates();
  }

  Future<void> _pickAdoptionDate(DateTime? current) async {
    final picked = await pickAdoptionDate(context, current);
    if (picked == null || !mounted) return;
    _viewModel.setAdoptionDate(picked.date);
    _showDates();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(birdRegistrationViewModelProvider);
    final conflict = state.adoptedBeforeBirth
        ? l10n.birdRegister_adoptionConflict(
            DateFormat.yMMMMd(l10n.localeName).format(state.adoptionDate!),
          )
        : null;
    return state.usesRoughAge
        ? _buildRoughAge(l10n, state, conflict)
        : _buildBirthday(l10n, state, conflict);
  }

  Widget _buildBirthday(
    AppLocalizations l10n,
    BirdRegistrationState state,
    String? conflict,
  ) {
    final name = state.trimmedName;
    return QuestionBody(
      title: l10n.birdRegister_birthTitle(
        l10n.localeName == 'ko' ? withParticle(name, '은', '는') : name,
      ),
      children: [
        PerchTextField(
          controller: _birthText,
          label: l10n.birdRegister_birthLabel,
          hint: l10n.birdRegister_birthHint,
          onTap: () => _pickBirthday(state.birthday),
        ),
        Text(
          l10n.birdRegister_birthHelp,
          style: PerchText.caption.copyWith(color: AppColors.textSecondary),
        ),
        QuestionLink(
          label: l10n.birdRegister_birthUnsure,
          color: AppColors.textPrimary,
          showChevron: true,
          onTap: () => _viewModel.useRoughAge(true),
        ),
        PerchTextField(
          controller: _adoptionText,
          label: l10n.birdRegister_adoptionLabel,
          hint: l10n.birdRegister_adoptionNone,
          errorText: conflict,
          onTap: () => _pickAdoptionDate(state.adoptionDate),
        ),
      ],
    );
  }

  Widget _buildRoughAge(
    AppLocalizations l10n,
    BirdRegistrationState state,
    String? conflict,
  ) {
    return QuestionBody(
      title: l10n.birdRegister_roughTitle,
      children: [
        for (final age in ApproximateAge.values)
          OptionTile(
            label: roughAgeText(l10n, age),
            selected: state.roughAge == age,
            onTap: () => _viewModel.selectRoughAge(age),
          ),
        if (conflict != null)
          Semantics(
            liveRegion: true,
            child: Text(
              conflict,
              style:
                  PerchText.caption.copyWith(color: AppColors.statusDangerText),
            ),
          ),
        QuestionLink(
          label: l10n.birdRegister_birthEnter,
          color: AppColors.textSecondary,
          onTap: () => _viewModel.useRoughAge(false),
        ),
      ],
    );
  }
}
