import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/account.dart';
import '../../models/pet.dart';
import '../../providers/pet_providers.dart';
import '../../providers/today_provider.dart';
import '../../router/route_names.dart';
import '../../router/routes/bird_routes.dart';
import '../../router/routes/friend_routes.dart';
import '../../router/routes/settings_routes.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/account/account_view_model.dart';
import '../../view_models/friend/friends_view_model.dart';
import '../../view_models/streak/streak_view_model.dart';
import '../../widgets/perch/perch.dart';
import '../friends/friend_code.dart';
import '../friends/friends_section.dart';
import '../settings/settings_page.dart';
import '../shelter/my_shelters_section.dart';
import 'bird_age_text.dart';
import 'profile_avatar.dart';

/// 프로필 탭 (Figma P1).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _refresh(WidgetRef ref) {
    ref.read(friendCodeViewModelProvider.notifier).retryIfFailed();
    return Future.wait([
      ref.read(accountViewModelProvider.notifier).refresh(),
      ref.read(petListViewModelProvider.notifier).refresh(),
      ref.read(streakViewModelProvider.notifier).refresh(),
      ref.read(friendsViewModelProvider.notifier).refresh(),
    ]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      body: SafeArea(
        child: Column(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          l10n.profile_title,
                          style: PerchText.titleL
                              .copyWith(color: AppColors.textPrimary),
                        ),
                      ),
                    ),
                    SizedBox.square(
                      dimension: 44,
                      child: IconButton(
                        tooltip: l10n.settings_title,
                        onPressed: () =>
                            context.pushNamed(SettingsRouteNames.settings),
                        icon: const PerchIcon(PerchIconData.settings),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => _refresh(ref),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    AppSpacing.xxl,
                  ),
                  children: const [
                    _ProfileCard(),
                    SizedBox(height: AppSpacing.xxl),
                    _Birds(),
                    MySheltersSection(),
                    FriendsSection(),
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

class _ProfileCard extends ConsumerWidget {
  const _ProfileCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final accountState = ref.watch(accountViewModelProvider);
    final account = accountState.valueOrNull;
    if (account == null) {
      return PerchCard(
        child: accountState.hasError
            ? SettingsLoadFailed(
                message: l10n.profile_accountLoadFailed,
                onRetry: () => ref.invalidate(accountViewModelProvider),
              )
            // 이름이 오면 카드가 이만큼 커진다.
            : const SizedBox(height: 142),
      );
    }
    return PerchCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.md,
        children: [
          _Name(account),
          const _Streak(),
          Row(
            spacing: AppSpacing.sm,
            children: [
              Expanded(
                child: PerchButton.secondary(
                  label: l10n.profileEdit_title,
                  size: PerchButtonSize.small,
                  onPressed: () => context.pushNamed(RouteNames.profileSetup),
                ),
              ),
              Expanded(
                child: PerchButton.secondary(
                  label: l10n.friend_add,
                  size: PerchButtonSize.small,
                  onPressed: () => context.pushNamed(FriendRouteNames.find),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Name extends ConsumerWidget {
  const _Name(this.account);

  final Account account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final name = account.nickname?.trim() ?? '';
    final code = ref.watch(friendCodeViewModelProvider).valueOrNull;
    return Row(
      spacing: AppSpacing.md,
      children: [
        ProfileAvatar(account: account, size: 56),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name.isEmpty ? l10n.profile_noNickname : name,
                style: PerchText.titleM.copyWith(color: AppColors.textPrimary),
              ),
              if (code != null)
                Text(
                  l10n.friend_myCode(code),
                  style: PerchText.caption
                      .copyWith(color: AppColors.textSecondary),
                ),
            ],
          ),
        ),
        if (code != null)
          Semantics(
            label: l10n.friend_copyCode,
            excludeSemantics: true,
            button: true,
            onTap: () => copyFriendCode(context, code),
            child: PerchButton.secondary(
              label: l10n.friend_copy,
              size: PerchButtonSize.small,
              onPressed: () => copyFriendCode(context, code),
            ),
          ),
      ],
    );
  }
}

/// 연속 기록. 아직 모르면 숨기고 숫자를 지어내지 않는다.
class _Streak extends ConsumerWidget {
  const _Streak();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final streak = ref.watch(streakViewModelProvider).valueOrNull;
    if (streak == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return Text(
      streak.current > 0
          ? l10n.profile_streak(streak.current, streak.best)
          : [
              l10n.streak_start,
              if (streak.best > 0) l10n.streak_best(streak.best),
            ].join('\n'),
      style: PerchText.caption.copyWith(color: AppColors.textSecondary),
    );
  }
}

class _Birds extends ConsumerWidget {
  const _Birds();

  /// 새 프로필은 보고 있는 새를 보여 주므로 먼저 이 새로 바꾼다.
  /// 자리: #31의 새 프로필이 새 ID를 받으면 바꾸지 않고 바로 연다.
  void _open(BuildContext context, WidgetRef ref, Pet bird) {
    unawaited(ref.read(activePetViewModelProvider.notifier).switchPet(bird.id));
    // 앞서 누른 새로 바꾸는 중이면 바뀌지 않는다. 다른 새의 프로필을 열지 않는다.
    if (ref.read(activePetViewModelProvider).valueOrNull?.id != bird.id) return;
    context.pushNamed(RouteNames.petProfileDetail);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final birds = ref.watch(petListViewModelProvider);
    final today = ref.watch(todayProvider);
    return SettingsGroup(
      title: l10n.profile_birds,
      rows: [
        for (final bird in birds.valueOrNull ?? const <Pet>[])
          SettingsRow(
            label: [bird.name, ?bird.breed].join(' · '),
            value: birdAgeText(l10n, bird.birth, today),
            onTap: () => _open(context, ref, bird),
          ),
        if (birds.hasError && !birds.hasValue)
          SettingsRow(
            label: l10n.profile_birdsLoadFailed,
            value: l10n.hc_retry,
            onTap: () => ref.invalidate(petListViewModelProvider),
          ),
        SettingsRow(
          label: l10n.profile_addBird,
          leading: const PerchIcon(
            PerchIconData.plus,
            color: AppColors.textSecondary,
          ),
          trailing: const SizedBox.shrink(),
          onTap: () => context.pushNamed(BirdRouteNames.register),
        ),
      ],
    );
  }
}
