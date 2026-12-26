import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';

/// 친구 자리의 새 그림. 새 사진은 주인의 휴대폰에만 있어 보여 줄 수 없다.
class FriendThumb extends StatelessWidget {
  const FriendThumb({super.key}) : _large = false;

  /// 친구 상세의 큰 그림.
  const FriendThumb.large({super.key}) : _large = true;

  final bool _large;

  @override
  Widget build(BuildContext context) => Container(
        width: _large ? 64 : 40,
        height: _large ? 64 : 40,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.surfaceSunken,
        ),
        child: PerchIcon(
          _large ? PerchIconData.birdThumb : PerchIconData.birdSmall,
          color: AppColors.textSecondary,
        ),
      );
}

/// 연속 기록 일수. 깃털과 `21일`.
class FriendStreak extends StatelessWidget {
  const FriendStreak(this.days, {super.key, this.style = PerchText.label});

  final int days;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      label: '${l10n.friend_streak} ${l10n.friend_days(days)}',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.xs,
        children: [
          const PerchIcon(
            PerchIconData.featherTiny,
            color: AppColors.textSecondary,
          ),
          Flexible(
            child: Text(
              l10n.friend_days(days),
              style: style.copyWith(color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

/// `변화 있음`. 주의색 점과 글자.
class FriendChanged extends StatelessWidget {
  const FriendChanged({super.key, this.style = PerchText.caption});

  final TextStyle style;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.xs,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.statusCaution,
            ),
            child: SizedBox.square(dimension: 6),
          ),
          Flexible(
            child: Text(
              AppLocalizations.of(context).friend_stateChanged,
              style: style.copyWith(color: AppColors.statusCaution),
            ),
          ),
        ],
      );
}
