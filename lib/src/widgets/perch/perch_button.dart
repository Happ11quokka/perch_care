import 'package:flutter/material.dart';

import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../pressable_scale.dart';

enum PerchButtonSize {
  /// 화면·시트 아래의 큰 버튼 (높이 56).
  large(56, AppRadius.radiusLg, AppSpacing.lg, AppSpacing.sm, PerchText.button),

  /// 카드의 주 버튼과 확인 창 버튼 (높이 44).
  medium(
      44, AppRadius.radiusMd, AppSpacing.xl, AppSpacing.xs, PerchText.button),

  /// 카드 안 행동 버튼 (높이 44, 작은 글씨).
  small(44, AppRadius.radiusMd, AppSpacing.md, AppSpacing.xs, PerchText.label);

  const PerchButtonSize(
    this._minHeight,
    this._radius,
    this._horizontal,
    this._gap,
    this._text,
  );

  final double _minHeight;
  final BorderRadius _radius;
  final double _horizontal;
  final double _gap;
  final TextStyle _text;
}

enum _Kind { primary, secondary, text }

/// 개편 공통 버튼.
///
/// - [PerchButton.new] 주 버튼: 주황 그라데이션에 흰 글씨. 한 화면에 하나만 쓴다.
/// - [PerchButton.secondary] 보조 버튼: 들어간 면.
/// - [PerchButton.text] 보조 글자 버튼: "나중에 할게요" 같은 건너뛰기.
///
/// 폭이 정해진 곳(Column, Expanded)에서는 가득 채우고 Row에 그대로 두면 글자에
/// 맞춘다. [onPressed]가 null이면 비활성 모양이 된다.
class PerchButton extends StatelessWidget {
  const PerchButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = PerchButtonSize.large,
    this.icon,
  })  : _kind = _Kind.primary,
        textStyle = null,
        destructive = false;

  const PerchButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.size = PerchButtonSize.large,
    this.icon,
    this.destructive = false,
  })  : _kind = _Kind.secondary,
        textStyle = null;

  const PerchButton.text({
    super.key,
    required this.label,
    required this.onPressed,
    this.textStyle,
  })  : _kind = _Kind.text,
        size = PerchButtonSize.small,
        icon = null,
        destructive = false;

  final String label;
  final VoidCallback? onPressed;
  final PerchButtonSize size;
  final Widget? icon;

  /// 지우기·탈퇴처럼 되돌릴 수 없는 행동이면 글자를 빨갛게 한다.
  final bool destructive;

  /// 글자 버튼의 글씨. 없으면 [PerchText.bodyS]이고, 색이 없으면 보조 글자색이다.
  final TextStyle? textStyle;

  final _Kind _kind;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final isText = _kind == _Kind.text;
    final gradient = enabled && _kind == _Kind.primary;

    final Color foreground;
    if (!enabled) {
      foreground = AppColors.textDisabled;
    } else {
      foreground = switch (_kind) {
        // 흰 글씨는 대비 기준보다 낮은 것을 알고 정한 값이다 (#5).
        _Kind.primary => AppColors.onBrandPrimary,
        _Kind.secondary =>
          destructive ? AppColors.statusDangerText : AppColors.textPrimary,
        _Kind.text => textStyle?.color ?? AppColors.textSecondary,
      };
    }

    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      child: PressableScale(
        onTap: onPressed,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: size._radius,
            gradient: gradient ? AppColors.brandGradient : null,
            color: gradient || isText ? null : AppColors.surfaceSunken,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: size._minHeight),
            child: Padding(
              // 큰 글씨로 줄이 늘어날 때만 위아래 여백이 보인다.
              padding: EdgeInsets.symmetric(
                horizontal: size._horizontal,
                vertical: AppSpacing.sm,
              ),
              child: Center(
                heightFactor: 1,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[icon!, SizedBox(width: size._gap)],
                    Flexible(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: (isText ? textStyle ?? PerchText.bodyS : size._text)
                            .copyWith(color: foreground),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
