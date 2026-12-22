import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_localizations.dart';
import '../../router/app_tab.dart';
import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import 'perch_icon.dart';

/// 하단 탭바. 선택한 탭은 색 대신 검은 굵은 글씨로 구분한다.
class PerchTabBar extends StatelessWidget {
  const PerchTabBar({
    super.key,
    required this.current,
    required this.onSelected,
  });

  final AppTab current;
  final ValueChanged<AppTab> onSelected;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surfaceCard,
        border: Border(top: BorderSide(color: AppColors.surfaceDivider)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (final tab in AppTab.values)
              Expanded(
                child: _TabItem(
                  tab: tab,
                  selected: tab == current,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onSelected(tab);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final AppTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final color = selected ? AppColors.textPrimary : AppColors.textSecondary;
    final label = switch (tab) {
      AppTab.angbaksa => l10n.bottomNav_angbaksa,
      AppTab.records => l10n.bottomNav_records,
      AppTab.profile => l10n.bottomNav_profile,
    };

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                switch (tab) {
                  AppTab.angbaksa => _AngbaksaIcon(selected: selected),
                  AppTab.records => PerchIcon(
                    PerchIconData.feather,
                    color: color,
                  ),
                  AppTab.profile => PerchIcon(
                    PerchIconData.profile,
                    color: color,
                  ),
                },
                const SizedBox(height: AppSpacing.xs),
                // 칸이 좁아 줄을 바꿀 수 없다. 잘리지 않게 줄인다.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: (selected ? PerchText.label : PerchText.caption)
                        .copyWith(color: color),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AngbaksaIcon extends StatelessWidget {
  const _AngbaksaIcon({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: selected ? 1 : 0.5,
      child: Container(
        width: 24,
        height: 24,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: AppRadius.radiusFull,
          color: selected ? null : AppColors.textSecondary,
          gradient: selected ? AppColors.brandGradient : null,
        ),
        child: const PerchIcon(
          PerchIconData.angbaksaFace,
          color: AppColors.onBrandPrimary,
        ),
      ),
    );
  }
}
