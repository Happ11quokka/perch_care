import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/pressable_scale.dart';

/// Apple·Google 로그인 버튼. 색과 로고는 각 회사의 버튼 규칙을 따른다.
class SocialLoginButton extends StatelessWidget {
  const SocialLoginButton.apple({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  }) : _apple = true;

  const SocialLoginButton.google({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  }) : _apple = false;

  final String label;
  final VoidCallback? onPressed;

  /// 로고 자리에 진행 표시를 보인다.
  final bool loading;
  final bool _apple;

  @override
  Widget build(BuildContext context) {
    final foreground = _apple ? AppColors.white : const Color(0xFF191F28);
    return Semantics(
      container: true,
      button: true,
      enabled: onPressed != null,
      child: PressableScale(
        onTap: onPressed,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: _apple ? AppColors.black : AppColors.white,
            borderRadius: AppRadius.radiusLg,
            border: _apple ? null : Border.all(color: AppColors.lineDefault),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox.square(
                dimension: 18,
                child: loading
                    ? CircularProgressIndicator(
                        strokeWidth: 2,
                        color: foreground,
                      )
                    : SvgPicture.asset(
                        _apple
                            ? 'assets/images/btn_apple/logo_apple.svg'
                            : 'assets/images/btn_google/btn_google.svg',
                        excludeFromSemantics: true,
                      ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: PerchText.button.copyWith(color: foreground),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
