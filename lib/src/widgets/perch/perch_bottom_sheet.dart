import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';

/// 개편 바텀 시트를 연다. [builder]는 보통 [PerchBottomSheet]를 돌려준다.
///
/// 하단 탭바까지 덮도록 최상위 Navigator에 띄운다.
Future<T?> showPerchBottomSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: AppColors.scrim,
    sheetAnimationStyle: AnimationStyle(
      duration: AppDurations.of(context, AppDurations.sheet),
      reverseDuration: AppDurations.of(context, AppDurations.quick),
      curve: AppCurves.enter,
    ),
    builder: builder,
  );
}

/// 공통 바텀 시트 틀: 손잡이 · 제목 · 내용 · 버튼.
///
/// 내용이 길거나 글자가 커서 화면을 넘으면 손잡이 아래가 스크롤된다.
/// 키보드가 올라오면 그만큼 위로 밀린다.
class PerchBottomSheet extends StatelessWidget {
  const PerchBottomSheet({
    super.key,
    this.title,
    required this.child,
    this.actions = const [],
  });

  final String? title;
  final Widget child;

  /// 아래에 세로로 쌓는 버튼. 보통 주 버튼 하나와 `PerchButton.text` 하나.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: Material(
        color: AppColors.surfaceCard,
        borderRadius: AppRadius.sheet,
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHandle(),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.xl,
                  AppSpacing.xl,
                  math.max(
                    AppSpacing.xxl,
                    media.padding.bottom + AppSpacing.lg,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (title != null) ...[
                      Semantics(
                        header: true,
                        child: Text(
                          title!,
                          style: PerchText.titleM
                              .copyWith(color: AppColors.textPrimary),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                    ],
                    child,
                    for (final (i, action) in actions.indexed) ...[
                      SizedBox(height: i == 0 ? AppSpacing.xl : AppSpacing.sm),
                      action,
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 시트 위 손잡이 (Figma "SheetHandle").
class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 20,
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.lineDefault,
            borderRadius: AppRadius.radiusFull,
          ),
          child: SizedBox(width: 36, height: 4),
        ),
      ),
    );
  }
}
