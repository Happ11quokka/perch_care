import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/pet.dart';
import '../../models/shelter_reading.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../utils/korean_particle.dart';
import '../../view_models/pet/active_pet_view_model.dart';
import '../../view_models/pet/breed_name.dart';
import '../../widgets/perch/perch.dart';
import 'shelter_reading_flow.dart';
import 'shelter_step_layout.dart';

/// [petId]가 null이면 어느 새도 아니다.
typedef ShelterAnswer = ({List<String> readingIds, String? petId});

/// 쉼터에 오른 새가 누구였는지 고른다 (Figma H22).
///
/// 비슷한 무게가 여러 번이면 한 번에 답하고, 섞였으면 골라서 나누어 답한다.
class ShelterQuestionSheet extends ConsumerStatefulWidget {
  const ShelterQuestionSheet({
    super.key,
    required this.question,
    required this.pets,
  });

  final ShelterQuestion question;
  final List<Pet> pets;

  @override
  ConsumerState<ShelterQuestionSheet> createState() => _ShelterQuestionSheetState();
}

class _ShelterQuestionSheetState extends ConsumerState<ShelterQuestionSheet> {
  late final Set<String> _selected = {
    for (final reading in widget.question.readings) reading.id,
  };

  void _toggle(String id) => setState(() {
    if (!_selected.remove(id)) _selected.add(id);
  });

  /// "콩이와 보리", "콩이, 보리와 초코"
  String _joined(AppLocalizations l10n, List<String> names) {
    final first = [
      ...names.take(names.length - 2),
      l10n.localeName == 'ko'
          ? withParticle(names[names.length - 2], '과', '와')
          : names[names.length - 2],
    ].join(l10n.localeName == 'zh' ? '、' : ', ');
    return l10n.shelter_twoBirds(first, names.last);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final question = widget.question;
    final what = shelterQuestionText(context, question);
    final unlike = question.unlike(
      ref.watch(activePetViewModelProvider).valueOrNull?.id,
    );
    final unlikePet = widget.pets
        .where((pet) => pet.id == unlike?.petId)
        .firstOrNull;
    final alike = [
      for (final id in question.alike)
        ?widget.pets.where((pet) => pet.id == id).firstOrNull?.name,
    ];
    VoidCallback? answer(String? petId) => _selected.isEmpty
        ? null
        : () => Navigator.of(
            context,
          ).pop((readingIds: _selected.toList(), petId: petId));

    return PerchBottomSheet(
      title: l10n.shelter_askTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            unlike != null && unlikePet != null
                ? l10n.shelter_askUnlike(
                    what,
                    unlikePet.name,
                    unlike.weight.toStringAsFixed(1),
                  )
                : alike.length > 1
                    ? l10n.shelter_askAlike(what, _joined(l10n, alike))
                    : what,
            style: PerchText.bodyS.copyWith(color: AppColors.textSecondary),
          ),
          if (question.readings.length > 1) ...[
            const SizedBox(height: AppSpacing.sm),
            ShelterStepNote(l10n.shelter_askPick),
            for (final reading in question.readings)
              ShelterRow(
                title: shelterGrams(reading.weight),
                subtitle: shelterTime(context, reading.hour, reading.minute),
                checked: _selected.contains(reading.id),
                onTap: () => _toggle(reading.id),
              ),
          ],
          const SizedBox(height: AppSpacing.md),
          for (final bird in question.birds)
            if (widget.pets.where((pet) => pet.id == bird.petId).firstOrNull
                case final pet?) ...[
              ShelterRow(
                title: pet.name,
                subtitle: [
                  ?ref.watchBreedName(pet),
                  switch (bird.recentWeight) {
                    final weight? => l10n.shelter_usualWeight(
                      weight.toStringAsFixed(1),
                    ),
                    null => l10n.shelter_noRecentWeight,
                  },
                ].join(' · '),
                onTap: answer(pet.id),
              ),
              const Divider(height: 1, color: AppColors.surfaceDivider),
            ],
          ShelterRow(
            title: l10n.shelter_askNone,
            subtitle: l10n.shelter_askNoneBody,
            muted: true,
            onTap: answer(null),
          ),
        ],
      ),
    );
  }
}
