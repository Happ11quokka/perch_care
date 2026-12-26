import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../../theme/colors.dart';
import '../../theme/large_text.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';

/// 입력란. 바탕 위에서는 흰 칸에 옅은 테두리, 시트 위([onSheet])에서는 들어간
/// 면으로 그린다. [maxLines]가 1이 아니면 메모처럼 여러 줄을 받는다.
///
/// 날짜처럼 고르는 값은 [onTap]을 주면 키보드 없이 누르기만 받는다.
class PerchTextField extends StatelessWidget {
  const PerchTextField({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.errorText,
    this.autofocus = false,
    this.onSheet = false,
    this.maxLines = 1,
    this.maxLength,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.focusNode,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.leading,
    this.trailing,
    this.code = false,
  });

  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final String? errorText;
  final bool autofocus;
  final bool onSheet;
  final int? maxLines;

  /// 이보다 길게는 입력되지 않는다. 글자 수는 화면에 보이지 않는다.
  final int? maxLength;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;

  /// 입력란 안 왼쪽의 아이콘.
  final Widget? leading;

  /// 입력란 안 오른쪽의 버튼 (44x44).
  final Widget? trailing;

  /// 대문자와 숫자로 된 코드. 자동 고침이 바꾸지 않게 하고 글자를 크고 진하게 쓴다.
  final bool code;

  bool get _multiline => maxLines != 1;

  OutlineInputBorder _border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: AppRadius.radiusLg,
        borderSide: BorderSide(color: color, width: width),
      );

  @override
  Widget build(BuildContext context) {
    final resting =
        _border(onSheet ? AppColors.surfaceSunken : AppColors.lineDefault);
    Widget field = TextField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      // 칸의 색은 글이 있는 줄까지만 칠해진다. 세 줄이면 디자인의 높이 112가 된다.
      minLines: _multiline ? min(3, maxLines ?? 3) : null,
      maxLines: maxLines,
      inputFormatters: [
        if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
      ],
      textAlignVertical: _multiline ? TextAlignVertical.top : null,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textCapitalization: code
          ? TextCapitalization.characters
          : TextCapitalization.none,
      autocorrect: !code,
      enableSuggestions: !code,
      autofillHints: autofillHints,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      onTap: onTap,
      readOnly: onTap != null,
      cursorColor: AppColors.textPrimary,
      // 글자를 키운 휴대폰에서는 본문 크기로도 크다.
      style: (code && !usesLargeText(context)
              ? PerchText.titleS
              : PerchText.body)
          .copyWith(color: AppColors.textPrimary),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: onSheet ? AppColors.surfaceSunken : AppColors.surfaceCard,
        constraints: BoxConstraints(minHeight: _multiline ? 112 : 48),
        contentPadding: _multiline
            ? const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.xxl,
              )
            : const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
        prefixIcon: leading == null
            ? null
            : Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: AppSpacing.lg,
                  end: AppSpacing.sm,
                ),
                child: leading,
              ),
        prefixIconConstraints: const BoxConstraints(),
        suffixIcon: trailing,
        suffixIconConstraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        hintText: hint,
        // Figma는 text/tertiary지만 안내 글은 대비 규칙대로 textSecondary를 쓴다.
        hintStyle: PerchText.body.copyWith(color: AppColors.textSecondary),
        hintMaxLines: _multiline ? null : 3,
        errorText: errorText,
        errorStyle:
            PerchText.caption.copyWith(color: AppColors.statusDangerText),
        errorMaxLines: 8,
        border: resting,
        enabledBorder: resting,
        disabledBorder: resting,
        focusedBorder: _border(AppColors.textPrimary, 1.5),
        errorBorder: _border(AppColors.statusDanger),
        focusedErrorBorder: _border(AppColors.statusDanger, 1.5),
      ),
    );
    if (code && MediaQuery.sizeOf(context).width < 360) {
      // 좁은 화면에서 더 키우면 코드의 앞이 칸 밖으로 밀려 잘린다.
      field = MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.7,
        child: field,
      );
    }
    if (label == null) return _SpokenError(errorText, child: field);
    return _SpokenError(
      errorText,
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label!,
              style: PerchText.label.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.sm),
            field,
          ],
        ),
      ),
    );
  }
}

/// 새로 나타난 오류를 화면 읽기로 읽는다.
///
/// iOS에서는 [Form] 밖의 오류 글을 Flutter가 알리지 않는다. 알릴 수 없는 기기에서는
/// 오류 글이 스스로 읽힌다.
class _SpokenError extends StatefulWidget {
  const _SpokenError(this.errorText, {required this.child});

  final String? errorText;
  final Widget child;

  @override
  State<_SpokenError> createState() => _SpokenErrorState();
}

class _SpokenErrorState extends State<_SpokenError> {
  @override
  void didUpdateWidget(_SpokenError old) {
    super.didUpdateWidget(old);
    final error = widget.errorText;
    if (error == null || error == old.errorText) return;
    if (!MediaQuery.supportsAnnounceOf(context)) return;
    SemanticsService.sendAnnouncement(
      View.of(context),
      error,
      Directionality.of(context),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
