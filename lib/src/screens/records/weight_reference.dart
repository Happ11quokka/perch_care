import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/body_shape.dart';
import '../../models/pet.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/pet/breed_name.dart';
import '../../widgets/perch/perch.dart';
import '../../widgets/pressable_scale.dart';
import 'body_shape_panel.dart' show trimmedWeight;

/// 품종의 성체 참고 체중. 누르면 설명(S10)을 연다. 보여 줄 수 없으면 까닭을 말한다.
///
/// 보여 줄지는 체형 단계와 같은 서버 규칙(`body_shape.py`)이 정한다. 자라는 새, 품종을
/// 모르는 새, 표를 검토 중인 품종에는 범위가 오지 않는다.
class WeightReferenceRow extends StatelessWidget {
  const WeightReferenceRow({super.key, required this.pet, required this.shape});

  final Pet pet;
  final BodyShape shape;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = PerchText.caption.copyWith(color: AppColors.textSecondary);
    final reference = shape.reference;
    if (reference == null) {
      final reason = switch (shape.unavailable) {
        BodyShapeUnavailable.growing => l10n.graph_referenceGrowing,
        BodyShapeUnavailable.noReference => l10n.graph_referenceNone,
        BodyShapeUnavailable.referenceUnderReview => l10n.graph_referenceReview,
        BodyShapeUnavailable.ageUnknown => l10n.graph_referenceAge,
        BodyShapeUnavailable.noRecentWeight || null => null,
      };
      return reason == null
          ? const SizedBox.shrink()
          : Text(reason, style: style);
    }

    final range = l10n.bodyShape_range(
      trimmedWeight(reference.idealMin),
      trimmedWeight(reference.idealMax),
    );
    return Semantics(
      container: true,
      button: true,
      child: PressableScale(
        onTap: () => _showReferenceSheet(context, pet, range),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            spacing: AppSpacing.sm,
            children: [
              Expanded(child: Text(l10n.graph_reference(range), style: style)),
              const PerchIcon(
                PerchIconData.chevronRight,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 참고 범위 설명 (S10).
Future<void> _showReferenceSheet(BuildContext context, Pet pet, String range) {
  final l10n = AppLocalizations.of(context);
  return showPerchBottomSheet<void>(
    context,
    builder: (context) => Consumer(
      builder: (context, ref, child) => PerchBottomSheet(
        title: l10n.graph_referenceTitle(
            ref.watchBreedName(pet) ?? l10n.graph_thisBreed),
        actions: [
          PerchButton.secondary(
            label: l10n.common_confirm,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
        child: Text(
          l10n.graph_referenceBody(range),
          style: PerchText.bodyS.copyWith(color: AppColors.textSecondary),
        ),
      ),
    ),
  );
}
