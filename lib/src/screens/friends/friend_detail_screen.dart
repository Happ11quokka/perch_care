import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/friend.dart';
import '../../theme/colors.dart';
import '../../theme/large_text.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/friend/friends_view_model.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/perch/perch.dart';
import '../settings/settings_page.dart';
import 'friend_actions.dart';
import 'friend_code.dart';
import 'friend_manage.dart';
import 'friend_parts.dart';

/// 친구 상세 (Figma F3). 알림에서 바로 열릴 수 있어 목록에 없을 때도 다룬다.
class FriendDetailScreen extends ConsumerStatefulWidget {
  const FriendDetailScreen({super.key, required this.friendId});

  final String friendId;

  @override
  ConsumerState<FriendDetailScreen> createState() => _FriendDetailScreenState();
}

class _FriendDetailScreenState extends ConsumerState<FriendDetailScreen> {
  /// 방금 친구가 됐으면 아직 목록에 없다. 새로 받기 전에는 없다고 하지 않는다.
  bool _refreshed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_refresh());
  }

  Future<void> _refresh() async {
    await ref.read(friendsViewModelProvider.notifier).refresh();
    if (mounted) setState(() => _refreshed = true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(friendsViewModelProvider);
    final friend = state.valueOrNull?.friend(widget.friendId);

    final Widget body;
    if (friend != null) {
      body = _Detail(friend);
    } else if (state.isLoading || !_refreshed) {
      body = AppLoading.fullPage();
    } else if (!state.hasValue) {
      body = SettingsLoadFailed(
        message: l10n.friend_loadFailed,
        onRetry: () => ref.invalidate(friendsViewModelProvider),
      );
    } else {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Text(
            l10n.friend_gone,
            textAlign: TextAlign.center,
            style: PerchText.body.copyWith(color: AppColors.textSecondary),
          ),
        ),
      );
    }
    return SettingsPage(
      titleAtStart: true,
      action: friend == null
          ? null
          : IconButton(
              tooltip: l10n.friend_more,
              onPressed: () => manageFriend(context, ref, friend),
              icon: const PerchIcon(PerchIconData.more),
            ),
      title:
          friend == null ? l10n.friend_section : personName(l10n, friend.name),
      child: body,
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail(this.friend);

  final Friend friend;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final streak = _Value(
      l10n.friend_streak,
      FriendStreak(friend.streak, style: PerchText.titleS),
    );
    final state = _Value(
      l10n.friend_state,
      switch (friend.state) {
        FriendState.changed => const FriendChanged(style: PerchText.titleS),
        FriendState.stable => _text(
            l10n.friend_stateStable,
            PerchText.titleS,
            AppColors.textPrimary,
          ),
        null => _text(
            l10n.friend_stateUnknown,
            PerchText.bodyS,
            AppColors.textSecondary,
          ),
      },
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      children: [
        PerchCard(
          child: Column(
            spacing: AppSpacing.md,
            children: [
              const FriendThumb(size: 64, iconSize: 28),
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.surfaceDivider,
              ),
              if (usesLargeText(context)) ...[
                streak,
                state,
              ] else
                IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(child: streak),
                      const VerticalDivider(
                        width: 1,
                        thickness: 1,
                        indent: AppSpacing.md,
                        endIndent: AppSpacing.md,
                        color: AppColors.surfaceDivider,
                      ),
                      Expanded(child: state),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        TogetherCard(friend),
        const SizedBox(height: AppSpacing.xl),
        FriendActions(friend),
        const SizedBox(height: AppSpacing.xl),
        Text(
          l10n.friend_shareNotice,
          style: PerchText.caption.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }

  static Widget _text(String text, TextStyle style, Color color) => Text(
        text,
        textAlign: TextAlign.center,
        style: style.copyWith(color: color),
      );
}

class _Value extends StatelessWidget {
  const _Value(this.label, this.value);

  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: MergeSemantics(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: AppSpacing.xs,
            children: [
              Text(
                label,
                style:
                    PerchText.caption.copyWith(color: AppColors.textSecondary),
              ),
              value,
            ],
          ),
        ),
      );
}
