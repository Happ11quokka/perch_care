import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/friend.dart';
import '../../repositories/friend_repository.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/large_text.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/friend/friends_view_model.dart';
import '../../widgets/perch/perch.dart';
import 'friend_code.dart';

/// 누르는 동안 잠그고 결과를 토스트로 알리는 버튼들의 공통 동작.
mixin _FriendAction<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  bool busy = false;

  /// [send]가 null을 돌려주면 그사이 친구가 아니게 된 것이고, 화면이 그렇게 바뀐다.
  Future<void> run(
    Future<Friend?> Function(FriendsViewModel friends) send, {
    String? done,
  }) async {
    final l10n = AppLocalizations.of(context);
    setState(() => busy = true);
    String? message;
    try {
      final friend = await send(ref.read(friendsViewModelProvider.notifier));
      if (friend != null) message = done;
    } on AlreadySentToday {
      message = l10n.friend_oncePerDay;
    } catch (_) {
      message = l10n.friend_actionFailed;
    }
    if (!mounted) return;
    setState(() => busy = false);
    if (message != null) {
      PerchToast.show(context, message, duration: AppDurations.snackBarDisplay);
    }
  }
}

/// 함께 연속 기록 카드: 시작하기, 답 기다리는 중, 받은 요청, 함께하는 중.
class TogetherCard extends ConsumerStatefulWidget {
  const TogetherCard(this.friend, {super.key});

  final Friend friend;

  @override
  ConsumerState<TogetherCard> createState() => _TogetherCardState();
}

class _TogetherCardState extends ConsumerState<TogetherCard>
    with _FriendAction {
  void _start(String done) =>
      run((friends) => friends.startTogether(widget.friend.id), done: done);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final friend = widget.friend;
    final name = personName(l10n, friend.name);
    return switch (friend.together) {
      FriendTogether.none => PerchCard(
          onTap: busy ? null : () => _start(l10n.friend_togetherAsked(name)),
          child: Row(
            children: [
              Expanded(child: _text(l10n, l10n.friend_togetherStart)),
              const PerchIcon(
                PerchIconData.chevronRight,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      FriendTogether.requested => Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: const BoxDecoration(
            color: AppColors.surfaceSunken,
            borderRadius: AppRadius.radiusLg,
          ),
          child: _text(
            l10n,
            l10n.friend_togetherWaiting,
            color: AppColors.textSecondary,
          ),
        ),
      FriendTogether.received => PerchCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [
              _text(l10n, l10n.friend_togetherReceived(name)),
              Row(
                spacing: AppSpacing.sm,
                children: [
                  Expanded(
                    child: PerchButton(
                      label: l10n.friend_accept,
                      size: PerchButtonSize.small,
                      onPressed: busy
                          ? null
                          : () => _start(l10n.friend_togetherStarted(name)),
                    ),
                  ),
                  Expanded(
                    child: PerchButton.secondary(
                      label: l10n.friend_decline,
                      size: PerchButtonSize.small,
                      onPressed: busy
                          ? null
                          : () => run(
                                (friends) => friends.declineTogether(friend.id),
                                done: l10n.friend_declined,
                              ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      FriendTogether.on => PerchCard(
          child: _text(
            l10n,
            friend.togetherDays == 0
                ? l10n.friend_togetherOn
                : l10n.friend_togetherDay(friend.togetherDays),
          ),
        ),
    };
  }

  static Widget _text(
    AppLocalizations l10n,
    String title, {
    Color color = AppColors.textPrimary,
  }) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.xs,
        children: [
          Text(
            title,
            style: PerchText.label.copyWith(color: color),
          ),
          Text(
            l10n.friend_togetherRule,
            style: PerchText.caption.copyWith(color: AppColors.textSecondary),
          ),
        ],
      );
}

/// 콕 찌르기와 응원. 친구의 새에게 변화가 있으면 안부 보내기가 더해진다.
///
/// 오늘 기록했는지 공유하지 않는 친구는 콕 찌를 수 없다.
class FriendActions extends ConsumerStatefulWidget {
  const FriendActions(this.friend, {super.key});

  final Friend friend;

  @override
  ConsumerState<FriendActions> createState() => _FriendActionsState();
}

class _FriendActionsState extends ConsumerState<FriendActions>
    with _FriendAction {
  Future<void> _greet(BuildContext button) =>
      shareText(button, AppLocalizations.of(button).friend_greetingText);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final friend = widget.friend;
    final canPoke = !busy && friend.recordedToday == false && !friend.poked;
    final canCheer = !busy && !friend.cheered;

    final poke = friend.recordedToday == null
        ? null
        : PerchButton.secondary(
      label: l10n.friend_poke,
      size: PerchButtonSize.small,
      icon: _icon(PerchIconData.poke, canPoke),
      onPressed: !canPoke
          ? null
          : () => run(
                (friends) => friends.poke(friend.id),
                done: l10n.friend_poked(personName(l10n, friend.name)),
              ),
    );
    final cheer = PerchButton.secondary(
      label: l10n.friend_cheer,
      size: PerchButtonSize.small,
      icon: _icon(PerchIconData.cheer, canCheer),
      onPressed: !canCheer
          ? null
          : () => run(
                (friends) => friends.cheer(friend.id),
                done: l10n.friend_cheered,
              ),
    );
    final greet = friend.state != FriendState.changed
        ? null
        : Builder(
            builder: (button) => PerchButton(
              label: l10n.friend_greeting,
              size: PerchButtonSize.small,
              icon: const PerchIcon(
                PerchIconData.greeting,
                color: AppColors.onBrandPrimary,
              ),
              onPressed: () => _greet(button),
            ),
          );
    // 글자가 커지면 세 버튼이 한 줄에 들어가지 않는다.
    final stacked = usesLargeText(context);
    final notes = [
      if (friend.recordedToday == null)
        l10n.friend_todayNotShared(personName(l10n, friend.name)),
      if (friend.recordedToday == true)
        l10n.friend_recordedToday(personName(l10n, friend.name)),
      if (friend.poked || friend.cheered) l10n.friend_oncePerDay,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        if (stacked) ...[
          ?poke,
          cheer,
          ?greet,
        ] else
          Row(
            spacing: AppSpacing.sm,
            children: greet == null
                ? [
                    if (poke != null) Expanded(child: poke),
                    Expanded(child: cheer),
                  ]
                : [?poke, cheer, Expanded(child: greet)],
          ),
        for (final note in notes)
          Text(
            note,
            style: PerchText.caption.copyWith(color: AppColors.textSecondary),
          ),
      ],
    );
  }

  static Widget _icon(PerchIconData icon, bool enabled) => PerchIcon(
        icon,
        color: enabled ? AppColors.textPrimary : AppColors.textDisabled,
      );
}
