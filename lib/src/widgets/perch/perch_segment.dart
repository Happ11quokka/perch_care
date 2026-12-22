import 'package:flutter/material.dart';

import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';

/// 분할 버튼의 세 모양.
enum PerchSegmentStyle {
  /// 화면 머리의 큰 알약 — "기록 | 캘린더" (폭 220, 높이 40).
  header(
    minWidth: 220,
    minHeight: 40,
    inset: AppSpacing.xs,
    equalWidths: true,
    trackRadius: AppRadius.radiusFull,
    thumbRadius: AppRadius.radiusFull,
    selectedText: PerchText.label,
    unselectedText: PerchText.bodyS,
  ),

  /// 그래프 기간의 작은 알약 — "주 | 월 | 전체" (높이 32).
  period(
    minWidth: 0,
    minHeight: 32,
    inset: 2,
    equalWidths: false,
    trackRadius: AppRadius.radiusFull,
    thumbRadius: AppRadius.radiusFull,
    selectedText: PerchText.label,
    unselectedText: PerchText.caption,
  ),

  /// 보기 전환 — "지도 | 목록" (폭 108, 높이 52).
  view(
    minWidth: 108,
    minHeight: 52,
    inset: AppSpacing.xs,
    equalWidths: true,
    trackRadius: AppRadius.radiusMd,
    thumbRadius: AppRadius.radiusSm,
    selectedText: PerchText.caption,
    unselectedText: PerchText.caption,
  );

  const PerchSegmentStyle({
    required this.minWidth,
    required this.minHeight,
    required this.inset,
    required this.equalWidths,
    required this.trackRadius,
    required this.thumbRadius,
    required this.selectedText,
    required this.unselectedText,
  });

  final double minWidth;
  final double minHeight;

  /// 바탕과 칸 사이, 칸과 칸 사이 간격.
  final double inset;
  final bool equalWidths;
  final BorderRadius trackRadius;
  final BorderRadius thumbRadius;
  final TextStyle selectedText;
  final TextStyle unselectedText;
}

class PerchSegmentItem<T> {
  const PerchSegmentItem({
    required this.value,
    required this.label,
    this.trailing,
  });

  final T value;
  final String label;

  /// 글자 뒤 작은 아이콘 (캘린더 자물쇠).
  final Widget? trailing;
}

/// 여럿 중 하나를 고르는 분할 버튼.
class PerchSegment<T> extends StatelessWidget {
  const PerchSegment({
    super.key,
    required this.items,
    required this.selected,
    required this.onChanged,
    this.style = PerchSegmentStyle.header,
  });

  final List<PerchSegmentItem<T>> items;
  final T selected;
  final ValueChanged<T> onChanged;
  final PerchSegmentStyle style;

  @override
  Widget build(BuildContext context) {
    // 바탕이 44보다 낮으면 위아래로 투명한 터치 영역을 더한다.
    final touchInset =
        ((44 - style.minHeight) / 2).clamp(0.0, double.infinity);
    final segment = ConstrainedBox(
      constraints: BoxConstraints(minWidth: style.minWidth),
      child: IntrinsicWidth(
        child: Stack(
          children: [
            Positioned.fill(
              top: touchInset,
              bottom: touchInset,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surfaceSunken,
                  borderRadius: style.trackRadius,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: style.inset / 2),
              child: Row(
                children: [
                  for (final item in items)
                    if (style.equalWidths)
                      Expanded(child: _segment(context, item, touchInset))
                    else
                      _segment(context, item, touchInset),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    // 칸마다 폭이 다른 모양은 칸 안에서 줄일 수 없어 넘칠 때 통째로 줄인다.
    return style.equalWidths
        ? segment
        : FittedBox(fit: BoxFit.scaleDown, child: segment);
  }

  Widget _segment(
    BuildContext context,
    PerchSegmentItem<T> item,
    double touchInset,
  ) {
    final isSelected = item.value == selected;
    return Semantics(
      container: true,
      button: true,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: isSelected ? null : () => onChanged(item.value),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: style.inset / 2,
            vertical: touchInset + style.inset,
          ),
          child: AnimatedContainer(
            duration: AppDurations.of(context, AppDurations.quick),
            curve: Curves.easeOut,
            constraints: BoxConstraints(
              minWidth: 44 - style.inset,
              minHeight: style.minHeight - style.inset * 2,
            ),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.surfaceCard
                  : AppColors.surfaceCard.withValues(alpha: 0),
              borderRadius: style.thumbRadius,
            ),
            child: Center(
              heightFactor: 1,
              widthFactor: style.equalWidths ? null : 1,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        // 선택 글씨 폭을 미리 잡아 고를 때 칸이 흔들리지 않는다.
                        ExcludeSemantics(
                          child: Opacity(
                            opacity: 0,
                            child: Text(item.label, style: style.selectedText),
                          ),
                        ),
                        Text(
                          item.label,
                          style: isSelected
                              ? style.selectedText
                                  .copyWith(color: AppColors.textPrimary)
                              : style.unselectedText
                                  .copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                    if (item.trailing != null) ...[
                      const SizedBox(width: AppSpacing.xs),
                      item.trailing!,
                    ],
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
