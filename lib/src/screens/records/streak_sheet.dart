import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/friend/friends_view_model.dart';
import '../../view_models/streak/streak_view_model.dart';
import '../../widgets/perch/perch.dart';

/// 연속 기록 시트 (Figma S7).
Future<void> showStreakSheet(BuildContext context) =>
    showPerchBottomSheet<void>(context, builder: (_) => const _StreakSheet());

class _StreakSheet extends ConsumerWidget {
  const _StreakSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final streak = ref.watch(streakViewModelProvider).valueOrNull;
    final together =
        ref.watch(friendsViewModelProvider).valueOrNull?.togetherCount ?? 0;
    final secondary = PerchText.bodyS.copyWith(color: AppColors.textSecondary);
    final note = PerchText.caption.copyWith(color: AppColors.textSecondary);

    return PerchBottomSheet(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (streak != null) ...[
            Semantics(
              header: true,
              child: streak.current == 0
                  ? Text(
                      l10n.streak_start,
                      style: PerchText.titleM
                          .copyWith(color: AppColors.textPrimary),
                    )
                  : Text(
                      l10n.streak_days(streak.current),
                      style: PerchText.displayNum
                          .copyWith(color: AppColors.textPrimary),
                    ),
            ),
            const SizedBox(height: AppSpacing.xs),
            if (streak.isMilestone) ...[
              Text(
                switch (streak.current) {
                  7 => l10n.streak_milestoneWeek,
                  30 => l10n.streak_milestoneMonth,
                  final days => l10n.streak_milestone(days),
                },
                style:
                    PerchText.bodyS.copyWith(color: AppColors.brandTextOnLight),
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
            if (streak.best > 0 || together > 0)
              Text(
                [
                  if (streak.best > 0) l10n.streak_best(streak.best),
                  if (together > 0) l10n.streak_togetherFriends(together),
                ].join(' · '),
                style: secondary,
              ),
            const SizedBox(height: AppSpacing.lg),
            _ThisWeek(streak),
            const SizedBox(height: AppSpacing.lg),
          ],
          Text(l10n.streak_rule, style: note),
          if (streak?.hasUncountedHistory ?? false) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(l10n.streak_startedAfterUpdate, style: note),
          ],
        ],
      ),
    );
  }
}

/// 월요일부터 일요일까지 이번 주에 기록한 날.
class _ThisWeek extends StatelessWidget {
  const _ThisWeek(this.streak);

  final StreakState streak;

  @override
  Widget build(BuildContext context) {
    final today = streak.today;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: const BoxDecoration(
        color: AppColors.surfaceSunken,
        borderRadius: AppRadius.radiusLg,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var weekday = 1; weekday <= 7; weekday++)
            Flexible(
              child: _day(
                context,
                DateTime(
                  today.year,
                  today.month,
                  today.day - today.weekday + weekday,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _day(BuildContext context, DateTime day) {
    final l10n = AppLocalizations.of(context);
    final dates = MaterialLocalizations.of(context);
    final isToday = DateUtils.isSameDay(day, streak.today);
    final isFuture = day.isAfter(streak.today);
    final counted = !isFuture && streak.countedOn(day);
    final name = dates.formatMediumDate(day);

    return Semantics(
      label: isFuture
          ? name
          : counted
          ? l10n.streak_dayCounted(name)
          : l10n.streak_dayNotCounted(name),
      excludeSemantics: true,
      child: Column(
        spacing: AppSpacing.xs,
        children: [
          Text(
            dates.narrowWeekdays[day.weekday % 7],
            style: PerchText.caption.copyWith(
              color: isToday ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: counted ? AppColors.textPrimary : AppColors.surfaceCard,
              border: switch ((isToday, counted)) {
                // 주황은 축하하는 날에만 쓴다.
                (true, true) when streak.isMilestone => Border.all(
                    color: AppColors.brandPrimary,
                    width: 2,
                  ),
                (true, false) => Border.all(
                    color: AppColors.textPrimary,
                    width: 1.5,
                  ),
                (_, true) => null,
                (_, false) => Border.all(color: AppColors.lineDefault),
              },
            ),
            child: counted
                ? const PerchIcon(PerchIconData.check, color: AppColors.white)
                : null,
          ),
        ],
      ),
    );
  }
}
