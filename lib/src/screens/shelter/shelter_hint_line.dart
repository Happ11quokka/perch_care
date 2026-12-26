import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/shelter/shelters_view_model.dart';
import '../../widgets/perch/perch.dart';
import 'shelter_reading_flow.dart';
import 'shelter_step_layout.dart';

/// 기록 탭의 쉼터 안내 한 줄 (Figma "DeviceHint", H9b).
class ShelterHintLine extends StatelessWidget {
  const ShelterHintLine(this.hint, {super.key, required this.onTap});

  final ShelterHint hint;

  /// 할 일이 없는 안내([ShelterNotYetHint])는 누를 수 없다.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hint = this.hint;
    final text = switch (hint) {
      ShelterIntroHint() => l10n.shelter_hintIntro,
      ShelterQuestionHint(:final question) => l10n.shelter_hintAsk(
        shelterQuestionText(context, question),
      ),
      ShelterDisconnectedHint() => l10n.shelter_hintDisconnected,
      ShelterLowBatteryHint(:final shelter) => l10n.shelter_hintBattery(
        shelter.batteryPercent!,
      ),
      ShelterMeasuredHint(:final record) => l10n.shelter_hintMeasured(
        shelterTime(context, record.recordedHour!, record.recordedMinute!),
        record.weight.toStringAsFixed(1),
      ),
      ShelterNotYetHint() => l10n.shelter_hintNotYet,
    };
    final onTap = hint is ShelterNotYetHint ? null : this.onTap;
    // 보호자가 할 일은 또렷하게 보인다.
    final needsAction =
        hint is ShelterQuestionHint ||
        hint is ShelterDisconnectedHint ||
        hint is ShelterLowBatteryHint;
    return Semantics(
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.radiusLg,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              spacing: AppSpacing.sm,
              children: [
                const PerchIcon(PerchIconData.shelter, size: 16),
                Expanded(
                  child: needsAction
                      ? Text(
                          text,
                          style: PerchText.label.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        )
                      : ShelterStepNote(text),
                ),
                if (onTap != null)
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
