import 'package:flutter/material.dart';

import '../../theme/colors.dart';
import '../../theme/durations.dart';
import 'perch_icon.dart';

/// 동의·체크리스트의 동그란 체크 표시 (24).
///
/// 모양만 그린다. 누르는 영역과 `Semantics(checked: …)`는 글자를 포함한 줄
/// 전체가 맡는다.
class PerchCheckCircle extends StatelessWidget {
  const PerchCheckCircle({super.key, required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: AppDurations.of(context, AppDurations.feedback),
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? AppColors.textPrimary : AppColors.surfaceCard,
        border: Border.all(
          color: selected ? AppColors.textPrimary : AppColors.lineDefault,
          width: 1.75,
        ),
      ),
      child: selected
          ? const PerchIcon(
              PerchIconData.check,
              size: 14,
              color: AppColors.white,
            )
          : null,
    );
  }
}
