import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../providers/pet_providers.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/streak/streak_view_model.dart';
import '../../widgets/perch/perch.dart';
import 'streak_sheet.dart';

/// 기록 탭 위의 연속 기록 배지 (Figma H1 "StreakBadge"). 누르면 시트가 열린다.
class StreakBadge extends ConsumerWidget {
  const StreakBadge({super.key, required this.streak, required this.showGain});

  final StreakState streak;

  /// 방금 하루가 늘었으면 `+1`을 보여 줄지.
  final bool showGain;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // 새 목록을 못 읽었으면 몇 마리 중 몇 마리인지 말하지 않는다.
    final birds = ref.watch(petListViewModelProvider).valueOrNull ?? const [];
    final done = birds.where((bird) => streak.weighedToday(bird.id)).length;
    final gained = showGain && streak.justCounted;

    return PerchCard(
      outlined: true,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      onTap: () {
        // 같은 시트를 먼저 봤으니 저절로 다시 열지 않는다.
        ref.read(streakViewModelProvider.notifier).celebrated();
        showStreakSheet(context);
      },
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          PerchIcon(
            PerchIconData.feather,
            size: 18,
            color: gained ? AppColors.brandPrimary : AppColors.textSecondary,
          ),
          Expanded(
            child: streak.current == 0
                ? Text(l10n.streak_start, style: _style)
                : TweenAnimationBuilder<double>(
                    key: ValueKey(gained),
                    tween: Tween(begin: gained ? 0 : 1, end: 1),
                    duration: AppDurations.of(
                      context,
                      AppDurations.rewardDelay + AppDurations.quick,
                    ),
                    curve: const Interval(0.6, 1),
                    builder: (_, shown, _) => Text.rich(
                      TextSpan(
                        text: l10n.streak_days(streak.current),
                        children: [
                          if (gained)
                            TextSpan(
                              text: ' ${l10n.streak_gained}',
                              style: TextStyle(
                                color: AppColors.brandTextOnLight
                                    .withValues(alpha: shown),
                              ),
                            ),
                          if (birds.isNotEmpty)
                            TextSpan(
                              text:
                                  ' · ${l10n.streak_birdsToday(birds.length, done)}',
                            ),
                        ],
                      ),
                      style: _style,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  static final _style = PerchText.label.copyWith(color: AppColors.textPrimary);
}
