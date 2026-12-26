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
    this.centered = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// 옆으로 나란한 좁은 칸에서 글자를 가운데에 둔다.
  final bool centered;

  static const _padding = AppSpacing.lg;
  static const _border = 1.5;
  static final _selectedStyle =
      PerchText.body.copyWith(fontWeight: FontWeight.w600);

  /// 폭이 [width]인 칸에 답이 한 줄로 들어가는지. 고른 답은 굵어서 더 넓다.
  static bool fits(BuildContext context, String label, double width) {
    final text = TextPainter(
      text: TextSpan(text: label, style: _selectedStyle),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: Directionality.of(context),
      locale: Localizations.localeOf(context),
    )..layout();
    final needed = text.width + 2 * (_padding + _border);
    text.dispose();
    return needed <= width;
  }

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
          alignment: centered ? Alignment.center : Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(
            horizontal: _padding,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: selected ? AppColors.surfaceCard : AppColors.surfaceSunken,
            borderRadius: AppRadius.radiusLg,
            border: Border.all(
              color: selected ? AppColors.textPrimary : AppColors.surfaceSunken,
              width: _border,
            ),
          ),
          child: Text(
            label,
            textAlign: centered ? TextAlign.center : null,
            style: (selected ? _selectedStyle : PerchText.body)
                .copyWith(color: AppColors.textPrimary),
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
