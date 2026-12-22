import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_localizations.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';

/// 1g 단위 세로 휠 (Figma "Picker · 사료"). 끌거나 위아래를 눌러 바꾼다.
class GramWheel extends StatelessWidget {
  const GramWheel({
    super.key,
    required this.controller,
    required this.value,
    required this.onChanged,
  });

  /// 자리 번호가 곧 g이다.
  final FixedExtentScrollController controller;
  final int value;
  final ValueChanged<int> onChanged;

  static const int max = 300;
  static const double _height = 200;
  static const double _itemExtent = 40;

  void _move(BuildContext context, int grams) {
    final to = (value + grams).clamp(0, max);
    final duration = AppDurations.of(context, AppDurations.quick);
    if (duration == Duration.zero) {
      controller.jumpToItem(to);
    } else {
      controller.animateToItem(to, duration: duration, curve: AppCurves.enter);
    }
  }

  @override
  Widget build(BuildContext context) {
    String grams(int g) => '${g.clamp(0, max)}g';
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: SizedBox(
        height: _height,
        child: Semantics(
          container: true,
          slider: true,
          label: AppLocalizations.of(context).a11y_foodWheel,
          value: grams(value),
          increasedValue: grams(value + 1),
          decreasedValue: grams(value - 1),
          onIncrease: () => _move(context, 1),
          onDecrease: () => _move(context, -1),
          excludeSemantics: true,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                height: 48,
                alignment: AlignmentDirectional.centerEnd,
                padding: const EdgeInsetsDirectional.only(end: AppSpacing.xl),
                decoration: const BoxDecoration(
                  color: AppColors.surfaceSunken,
                  borderRadius: AppRadius.radiusMd,
                ),
                child: Text(
                  'g',
                  style: PerchText.pickerUnit.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (tap) => _move(
                  context,
                  ((tap.localPosition.dy - _height / 2) / _itemExtent).round(),
                ),
                child: ListWheelScrollView.useDelegate(
                  controller: controller,
                  itemExtent: _itemExtent,
                  // 디자인은 원통이 아니라 평평한 목록이다.
                  diameterRatio: 100,
                  physics: const FixedExtentScrollPhysics(),
                  onSelectedItemChanged: (grams) {
                    HapticFeedback.selectionClick();
                    onChanged(grams);
                  },
                  childDelegate: ListWheelChildBuilderDelegate(
                    childCount: max + 1,
                    builder: (_, grams) =>
                        _GramItem(controller: controller, grams: grams),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 가운데에 가까울수록 크고 진하다.
class _GramItem extends StatelessWidget {
  const _GramItem({required this.controller, required this.grams});

  final FixedExtentScrollController controller;
  final int grams;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (_, _) {
        final center = controller.position.hasContentDimensions
            ? controller.offset / GramWheel._itemExtent
            : controller.initialItem.toDouble();
        final distance = (grams - center).abs();
        final (style, opacity) = distance < 0.5
            ? (PerchText.pickerNumLg.copyWith(color: AppColors.textPrimary), 1.0)
            : (
                distance < 1.5
                    ? PerchText.pickerNumMd.copyWith(
                        color: AppColors.textSecondary,
                      )
                    : PerchText.pickerNumSm.copyWith(
                        color: AppColors.textSecondary,
                      ),
                (0.95 - distance * 0.35).clamp(0.0, 1.0),
              );
        return OverflowBox(
          minHeight: 0,
          maxHeight: double.infinity,
          child: Text(
            '$grams',
            style: style.copyWith(
              color: style.color!.withValues(alpha: opacity),
            ),
          ),
        );
      },
    );
  }
}
