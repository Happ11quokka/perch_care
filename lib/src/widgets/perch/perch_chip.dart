import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../pressable_scale.dart';
import 'perch_icon.dart';

/// 선택 칩 (Figma "Chip · 선택"). 여러 개는 `Wrap`에 둔다.
class PerchChip extends StatelessWidget {
  const PerchChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.onSheet = false,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  /// 흰 시트·카드 위에서는 선택된 칩이 묻히지 않게 테두리를 더한다.
  final bool onSheet;

  /// 글자 앞의 아이콘.
  final PerchIconData? icon;

  @override
  Widget build(BuildContext context) {
    return _ChipPill(
      selected: selected,
      outlined: selected && onSheet,
      onTap: onTap,
      children: [
        if (icon != null) ...[
          PerchIcon(icon!, color: AppColors.textSecondary),
          const SizedBox(width: AppSpacing.xs),
        ],
        _ChipLabel(label, selected: selected, maxLines: 3),
      ],
    );
  }
}

/// 새 선택 칩 (Figma "Chip · 새").
class BirdChip extends StatelessWidget {
  const BirdChip({
    super.key,
    required this.name,
    required this.selected,
    required this.onTap,
    this.recordedToday = false,
  });

  final String name;
  final bool selected;
  final VoidCallback? onTap;

  /// 오늘 기록을 마쳤으면 이름 뒤에 체크를 보여 준다.
  final bool recordedToday;

  @override
  Widget build(BuildContext context) {
    return _ChipPill(
      selected: selected,
      startPadding: AppSpacing.sm,
      onTap: onTap,
      children: [
        ExcludeSemantics(
          child: Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color:
                  selected ? AppColors.surfaceSunken : AppColors.surfaceCard,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: _ChipLabel(
                name.characters.take(1).toString(),
                selected: selected,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        _ChipLabel(name, selected: selected),
        if (recordedToday) ...[
          const SizedBox(width: AppSpacing.xs),
          Semantics(
            label: AppLocalizations.of(context).a11y_recordedToday,
            child: const PerchIcon(
              PerchIconData.checkSmall,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

/// 새 칩 줄 끝의 "+" 칩 (Figma "Chip · 새", state=새 추가).
class AddBirdChip extends StatelessWidget {
  const AddBirdChip({super.key, required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: AppLocalizations.of(context).a11y_addBird,
      child: PressableScale(
        onTap: onTap,
        child: const SizedBox.square(
          dimension: 44,
          child: Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surfaceSunken,
              ),
              child: SizedBox.square(
                dimension: 36,
                child: Center(child: PerchIcon(PerchIconData.plus)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChipLabel extends StatelessWidget {
  const _ChipLabel(this.text, {required this.selected, this.maxLines = 1});

  final String text;
  final bool selected;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: selected
          ? PerchText.label.copyWith(color: AppColors.textPrimary)
          // 줄 높이를 맞춰 큰 글씨에서도 선택할 때 칩 높이가 변하지 않는다.
          : PerchText.bodyS.copyWith(
              color: AppColors.textSecondary,
              height: PerchText.label.height,
            ),
    );
  }
}

/// 높이 36 알약을 44 터치 영역 가운데에 둔다. 글자가 커지면 함께 자란다.
class _ChipPill extends StatelessWidget {
  const _ChipPill({
    required this.selected,
    required this.onTap,
    required this.children,
    this.outlined = false,
    this.startPadding = AppSpacing.md,
  });

  final bool selected;
  final bool outlined;
  final double startPadding;
  final VoidCallback? onTap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      child: PressableScale(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: AnimatedContainer(
            duration: AppDurations.of(context, AppDurations.feedback),
            constraints: const BoxConstraints(minHeight: 36),
            padding: EdgeInsetsDirectional.only(
              start: startPadding,
              end: AppSpacing.md,
              top: AppSpacing.xs,
              bottom: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color:
                  selected ? AppColors.surfaceCard : AppColors.surfaceSunken,
              borderRadius: AppRadius.radiusFull,
            ),
            // 테두리는 덧그려서 선택해도 칩 크기가 변하지 않는다.
            foregroundDecoration: outlined
                ? BoxDecoration(
                    borderRadius: AppRadius.radiusFull,
                    border: Border.all(color: AppColors.lineDefault),
                  )
                : null,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final child in children)
                  child is _ChipLabel ? Flexible(child: child) : child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
