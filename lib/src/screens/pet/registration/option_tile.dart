import 'package:flutter/material.dart';

import '../../../theme/colors.dart';
import '../../../theme/radius.dart';
import '../../../theme/spacing.dart';
import '../../../theme/typography.dart';
import '../../../widgets/perch/perch.dart';
import '../../../widgets/pressable_scale.dart';

/// 질문 하나와 답 (Figma "BirdRegisterBody").
class QuestionBody extends StatelessWidget {
  const QuestionBody({super.key, required this.title, required this.children});

  final String title;

  /// 사이 간격은 16.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.lg,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: PerchText.titleL.copyWith(color: AppColors.textPrimary),
          ),
        ),
        ...children,
      ],
    );
  }
}

/// 여러 답 중 하나를 고르는 넓은 칸 (성별, 대략 나이).
class OptionTile extends StatelessWidget {
  const OptionTile({
    super.key,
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
          constraints: const BoxConstraints(minHeight: 52),
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: selected ? AppColors.surfaceCard : AppColors.surfaceSunken,
            borderRadius: AppRadius.radiusLg,
            border: Border.all(
              color: selected ? AppColors.textPrimary : AppColors.surfaceSunken,
              width: 1.5,
            ),
          ),
          child: Text(
            label,
            style: PerchText.body.copyWith(
              color: AppColors.textPrimary,
              fontWeight: selected ? FontWeight.w600 : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// 다른 답으로 넘어가는 글자 버튼 ("정확히 몰라요").
class QuestionLink extends StatelessWidget {
  const QuestionLink({
    super.key,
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
