import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_localizations.dart';
import '../../theme/colors.dart';
import '../../theme/large_text.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';

/// 질문을 쓰는 줄. 대화 첫 화면과 대화 화면이 함께 쓴다.
class AskBar extends StatelessWidget {
  const AskBar({
    super.key,
    required this.controller,
    required this.hint,
    required this.onSend,
    required this.onPhoto,
  });

  final TextEditingController controller;
  final String hint;
  final VoidCallback onSend;

  /// null이면 사진 버튼을 누를 수 없다.
  final VoidCallback? onPhoto;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ColoredBox(
      color: AppColors.surfaceCard,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: 6,
        ),
        child: Row(
          spacing: AppSpacing.sm,
          children: [
            _RoundButton(
              label: l10n.angbaksa_photo,
              icon: PerchIconData.camera,
              iconSize: 18,
              diameter: 44,
              onPressed: onPhoto,
            ),
            Expanded(
              // 글을 쓰면 안내 글이 사라져 무엇을 쓰는 칸인지 알 수 없다.
              child: Semantics(
                label: l10n.a11y_questionField,
                child: TextField(
                  controller: controller,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => onSend(),
                  inputFormatters: const [_QuestionLength()],
                  style: PerchText.bodyS.copyWith(color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    isDense: true,
                    filled: true,
                    fillColor: AppColors.surfaceSunken,
                    // 큰 글씨에서는 긴 안내가 대화를 가린다.
                    hintText: usesLargeText(context)
                        ? l10n.angbaksa_inputHintNoBird
                        : hint,
                    hintMaxLines: 4,
                    hintStyle: PerchText.bodyS
                        .copyWith(color: AppColors.textSecondary),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    border: _border,
                    enabledBorder: _border,
                    focusedBorder: _border,
                  ),
                ),
              ),
            ),
            _RoundButton(
              label: l10n.a11y_sendMessage,
              icon: PerchIconData.send,
              iconSize: 16,
              diameter: 36,
              onPressed: onSend,
            ),
          ],
        ),
      ),
    );
  }

  static const _border = OutlineInputBorder(
    borderRadius: AppRadius.radiusXxl,
    borderSide: BorderSide.none,
  );
}

/// 질문은 서버(`schemas/consultation.py`)가 받는 2000자까지만 쓸 수 있다. 서버처럼 이모지도
/// 코드 포인트로 센다.
class _QuestionLength extends TextInputFormatter {
  const _QuestionLength();

  static const _max = 2000;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.runes.length <= _max) return newValue;
    if (oldValue.text.runes.length >= _max) return oldValue;
    final text = String.fromCharCodes(newValue.text.runes.take(_max));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// 누르는 영역은 늘 44다.
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.label,
    required this.icon,
    required this.iconSize,
    required this.diameter,
    required this.onPressed,
  });

  final String label;
  final PerchIconData icon;
  final double iconSize;
  final double diameter;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      enabled: onPressed != null,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: SizedBox.square(
          dimension: 44,
          child: Center(
            child: Container(
              width: diameter,
              height: diameter,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surfaceSunken,
              ),
              child: PerchIcon(
                icon,
                size: iconSize,
                color: onPressed == null
                    ? AppColors.textDisabled
                    : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
