import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../router/routes/shelter_routes.dart';
import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../view_models/shelter/shelters_view_model.dart';
import '../../widgets/perch/perch.dart';
import 'shelter_step_layout.dart';

/// 기록 탭의 쉼터 안내 한 줄 (Figma "DeviceHint", H9b).
class ShelterHintLine extends StatelessWidget {
  const ShelterHintLine(this.hint, {super.key});

  final ShelterHint hint;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (text, onTap) = switch (hint) {
      ShelterIntroHint() => (
        l10n.shelter_hintIntro,
        () => context.pushNamed(ShelterRouteNames.intro),
      ),
      // 누르면 그날 측정 시트가 열리는 것은 #43.
      ShelterMeasuredHint(:final record) => (
        l10n.shelter_hintMeasured(
          MaterialLocalizations.of(context).formatTimeOfDay(
            TimeOfDay(
              hour: record.recordedHour!,
              minute: record.recordedMinute!,
            ),
          ),
          record.weight.toStringAsFixed(1),
        ),
        null,
      ),
      ShelterNotYetHint() => (l10n.shelter_hintNotYet, null),
    };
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
                Expanded(child: ShelterStepNote(text)),
                if (onTap != null)
                  const PerchIcon(
                    PerchIconData.chevronRight,
                    color: AppColors.textPrimary,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
