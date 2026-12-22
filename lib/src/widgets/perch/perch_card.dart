import 'package:flutter/material.dart';

import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../pressable_scale.dart';

/// 흰 카드. 그림자 없이 바탕(`surfacePage`)과 명도로 구분한다.
class PerchCard extends StatelessWidget {
  const PerchCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.outlined = false,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  /// 흰 면 위에 놓이거나 강조가 필요할 때 옅은 테두리를 더한다.
  final bool outlined;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppRadius.radiusLg,
        border: outlined ? Border.all(color: AppColors.lineDefault) : null,
      ),
      child: child,
    );
    if (onTap == null) return card;
    return Semantics(
      container: true,
      button: true,
      child: PressableScale(onTap: onTap, child: card),
    );
  }
}
