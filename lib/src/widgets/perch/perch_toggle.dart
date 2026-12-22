import 'package:flutter/material.dart';

import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/radius.dart';

/// 켜고 끄는 스위치. 켜짐은 검정이다(주황은 주 버튼에만 쓴다).
class PerchToggle extends StatelessWidget {
  const PerchToggle({
    super.key,
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
  });

  final bool value;

  /// null이면 누를 수 없다.
  final ValueChanged<bool>? onChanged;

  /// 화면 읽기 프로그램이 읽을 이름 (옆에 적힌 설정 이름).
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final duration = AppDurations.of(context, AppDurations.quick);
    final onTap = onChanged == null ? null : () => onChanged!(!value);
    return Semantics(
      container: true,
      toggled: value,
      enabled: onChanged != null,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 46,
          height: 44,
          child: Center(
            child: Opacity(
              opacity: onChanged == null ? 0.5 : 1,
              child: AnimatedContainer(
                duration: duration,
                curve: Curves.easeOut,
                width: 46,
                height: 26,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color:
                      value ? AppColors.textPrimary : AppColors.surfaceSunken,
                  borderRadius: AppRadius.radiusFull,
                ),
                child: AnimatedAlign(
                  duration: duration,
                  curve: Curves.easeOut,
                  alignment:
                      value ? Alignment.centerRight : Alignment.centerLeft,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      shape: BoxShape.circle,
                    ),
                    child: SizedBox.square(dimension: 20),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
