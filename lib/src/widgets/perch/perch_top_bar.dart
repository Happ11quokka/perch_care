import 'package:flutter/material.dart';

import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';

/// 화면 머리의 제목. 버튼과 한 줄을 나눠 쓰므로 글자를 1.5배까지만 키운다.
/// 본문은 고른 크기 그대로 커진다.
class PerchBarTitle extends StatelessWidget {
  const PerchBarTitle(
    this.text, {
    super.key,
    this.textAlign,
    this.color = AppColors.textPrimary,
  });

  final String text;
  final TextAlign? textAlign;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.5,
      child: Semantics(
        header: true,
        child: Text(
          text,
          textAlign: textAlign,
          style: PerchText.titleS.copyWith(color: color),
        ),
      ),
    );
  }
}

/// 제목 오른쪽에 글자 있는 버튼까지 놓이는 화면 머리.
///
/// 한 줄에 다 들어가지 않으면 [actions]가 제목 아래 줄로 내려간다.
class PerchTopBar extends StatelessWidget {
  const PerchTopBar({
    super.key,
    this.leading,
    required this.title,
    required this.actions,
    this.padding = EdgeInsets.zero,
    this.color = AppColors.textPrimary,
  });

  final Widget? leading;
  final String title;
  final List<Widget> actions;
  final EdgeInsetsGeometry padding;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Align(
          heightFactor: 1,
          child: OverflowBar(
            alignment: MainAxisAlignment.spaceBetween,
            overflowAlignment: OverflowBarAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ?leading,
                  Flexible(child: PerchBarTitle(title, color: color)),
                  const SizedBox(width: AppSpacing.sm),
                ],
              ),
              Row(mainAxisSize: MainAxisSize.min, children: actions),
            ],
          ),
        ),
      ),
    );
  }
}
