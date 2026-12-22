import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../models/pet_birth.dart';
import '../../../theme/colors.dart';
import '../../../theme/spacing.dart';
import '../../../theme/typography.dart';
import '../../../utils/korean_particle.dart';
import '../../../view_models/pet/bird_registration_view_model.dart';
import '../../../widgets/bird_date_picker_sheet.dart';
import '../../../widgets/perch/perch.dart';
import '../../../widgets/pressable_scale.dart';
import 'option_tile.dart';

/// 나이와 가족이 된 날 (Figma N3, N3 대략 나이, O8).
class BirthStep extends ConsumerStatefulWidget {
  const BirthStep({super.key});

  @override
  ConsumerState<BirthStep> createState() => _BirthStepState();
}

class _BirthStepState extends ConsumerState<BirthStep> {
  /// 고를 수 있는 가장 오래된 해. 대형 앵무도 넘기 어려운 나이로 둔다.
  static const int _oldestYears = 80;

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
    final locale = AppLocalizations.of(context).localeName;
    final BirdRegistrationState(:birthday, :adoptionDate) =
        ref.read(birdRegistrationViewModelProvider);
    final fullDate = DateFormat.yMMMMd(locale);
    _birthText.text = switch (birthday?.precision) {
      null => '',
      BirthPrecision.day => fullDate.format(birthday!.latest),
      _ => DateFormat.yMMMM(locale).format(birthday!.latest),
    };
    _adoptionText.text =
        adoptionDate == null ? '' : fullDate.format(adoptionDate);
  }

  static PickedBirdDate _toPicked(DateTime d, {bool hasDay = true}) =>
      (year: d.year, month: d.month, day: hasDay ? d.day : null);

  Future<void> _pickBirthday(AppLocalizations l10n, PetBirth? current) async {
    final today = DateTime.now();
    final picked = await showBirdDatePicker(
      context,
      title: l10n.birdRegister_birthLabel,
      first: DateTime(today.year - _oldestYears),
      last: today,
      initial: current == null
          ? null
          : _toPicked(
              current.latest,
              hasDay: current.precision == BirthPrecision.day,
            ),
      dayOptional: true,
    );
    if (picked == null || !mounted) return;
    final (:year, :month, :day) = picked;
    _viewModel.setBirthday(
      day == null
          ? PetBirth.month(year, month)
          : PetBirth.day(DateTime(year, month, day)),
    );
    _showDates();
  }

  Future<void> _pickAdoptionDate(
    AppLocalizations l10n,
    DateTime? current,
  ) async {
    final today = DateTime.now();
    final picked = await showBirdDatePicker(
      context,
      title: l10n.birdRegister_adoptionTitle,
      first: DateTime(today.year - _oldestYears),
      last: today,
      initial: current == null ? null : _toPicked(current),
      clearLabel: l10n.birdRegister_adoptionNone,
      onClear: current == null
          ? null
          : () {
              _viewModel.setAdoptionDate(null);
              _showDates();
            },
    );
    if (picked == null || !mounted) return;
    _viewModel
        .setAdoptionDate(DateTime(picked.year, picked.month, picked.day!));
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
          onTap: () => _pickBirthday(l10n, state.birthday),
        ),
        Text(
          l10n.birdRegister_birthHelp,
          style: PerchText.caption.copyWith(color: AppColors.textSecondary),
        ),
        _TextLink(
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
          onTap: () => _pickAdoptionDate(l10n, state.adoptionDate),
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
        for (final (age, label) in [
          (ApproximateAge.underOne, l10n.birdRegister_roughUnderOne),
          (ApproximateAge.oneToThree, l10n.birdRegister_roughOneToThree),
          (ApproximateAge.threeOrMore, l10n.birdRegister_roughThreeOrMore),
        ])
          OptionTile(
            label: label,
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
        _TextLink(
          label: l10n.birdRegister_birthEnter,
          color: AppColors.textSecondary,
          onTap: () => _viewModel.useRoughAge(false),
        ),
      ],
    );
  }
}

class _TextLink extends StatelessWidget {
  const _TextLink({
    required this.label,
    required this.color,
    required this.onTap,
    this.showChevron = false,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        container: true,
        button: true,
        child: PressableScale(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpacing.xs,
              children: [
                Flexible(
                  child: Text(
                    label,
                    style: PerchText.label.copyWith(color: color),
                  ),
                ),
                if (showChevron)
                  const PerchIcon(
                    PerchIconData.chevronRight,
                    color: AppColors.textSecondary,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
