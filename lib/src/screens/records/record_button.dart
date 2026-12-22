import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/day_progress.dart';
import '../../models/pet.dart';
import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/records/daily_flow.dart';
import '../../widgets/perch/perch.dart';

/// 오늘 남은 일로 바뀌는 버튼 하나 (Figma "RecordButton").
///
/// 체중 → 사료 → 메모 → 아직 기록하지 않은 다음 새 → 완료.
class RecordButton extends StatelessWidget {
  const RecordButton({
    super.key,
    required this.pet,
    required this.flow,
    required this.onStep,
    required this.onNextBird,
  });

  final Pet pet;
  final DailyFlow flow;
  final ValueChanged<RecordStep> onStep;
  final ValueChanged<Pet> onNextBird;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (flow.step case final step?) {
      return PerchButton(
        label: switch (step) {
          RecordStep.weight => l10n.records_recordWeight,
          RecordStep.food => l10n.records_recordFood,
          RecordStep.memo => l10n.records_writeMemo,
        },
        onPressed: () => onStep(step),
      );
    }
    if (flow.nextBird case final bird?) {
      return PerchButton(
        label: l10n.records_recordNextBird(bird.name),
        onPressed: () => onNextBird(bird),
      );
    }
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        decoration: const BoxDecoration(
          color: AppColors.surfaceSunken,
          borderRadius: AppRadius.radiusLg,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: AppSpacing.sm,
          children: [
            const PerchIcon(
              PerchIconData.check,
              size: 18,
              color: AppColors.textSecondary,
            ),
            Flexible(
              child: Text(
                l10n.records_doneToday(pet.name),
                textAlign: TextAlign.center,
                style: PerchText.button.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
