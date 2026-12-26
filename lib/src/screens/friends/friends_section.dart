import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/friend.dart';
import '../../repositories/friend_repository.dart';
import '../../router/routes/friend_routes.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/large_text.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/friend/friends_view_model.dart';
import '../../view_models/pet/active_pet_view_model.dart';
import '../../widgets/bird_art.dart';
import '../../widgets/perch/perch.dart';
import '../settings/settings_page.dart';
import 'friend_code.dart';
import 'friend_parts.dart';

/// 프로필의 친구 묶음 (Figma P1): 받은 요청, 친구 목록, 친구가 없을 때의 초대.
///
/// 보일 때만 위쪽에 묶음 사이 간격을 둔다. 좌우 여백은 프로필 화면이 준다.
class FriendsSection extends ConsumerStatefulWidget {
  const FriendsSection({super.key});

  @override
  ConsumerState<FriendsSection> createState() => _FriendsSectionState();
}

class _FriendsSectionState extends ConsumerState<FriendsSection> {
  late final AppLifecycleListener _lifecycle;
  bool _wasVisible = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 탭은 닫히지 않고 남으므로 다시 보일 때 새로 읽는다.
    final isVisible = TickerMode.valuesOf(context).enabled;
    if (isVisible && !_wasVisible) unawaited(_refresh());
    _wasVisible = isVisible;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    await ref.read(friendsViewModelProvider.notifier).refresh();
    if (mounted) ref.read(friendCodeViewModelProvider.notifier).retryIfFailed();
  }

  void _show(String message) {
    if (!mounted) return;
    PerchToast.show(context, message, duration: AppDurations.snackBarDisplay);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(friendsViewModelProvider);
    final all = state.valueOrNull;
    if (all == null && !state.hasError) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xxl,
        children: [
          if (all == null)
            SettingsGroup(
              title: l10n.friend_section,
              rows: [
                SettingsRow(
                  label: l10n.friend_loadFailed,
                  value: l10n.hc_retry,
                  onTap: () => ref.invalidate(friendsViewModelProvider),
                ),
              ],
            )
          else ...[
            if (all.requests.isNotEmpty)
              SettingsGroup(
                title: l10n.friend_requests,
                dividerInset: AppSpacing.lg,
                rows: [
                  for (final request in all.requests)
                    _RequestRow(
                      request,
                      key: ValueKey(request.id),
                      onAnswered: _show,
                    ),
                ],
              ),
            if (all.friends.isEmpty)
              const _Invite()
            else
              SettingsGroup(
                title: all.togetherCount == 0
                    ? l10n.friend_count(all.friends.length)
                    : l10n.friend_countTogether(
                        all.friends.length,
                        all.togetherCount,
                      ),
                dividerInset: AppSpacing.lg,
                rows: [for (final friend in all.friends) _FriendRow(friend)],
              ),
          ],
        ],
      ),
    );
  }
}

class _FriendRow extends StatelessWidget {
  const _FriendRow(this.friend);

  final Friend friend;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final together = switch (friend) {
      Friend(together: FriendTogether.received) =>
        l10n.friend_togetherReceivedShort,
      Friend(togetherDays: > 0) =>
        l10n.friend_togetherDays(friend.togetherDays),
      _ => null,
    };
    final stacked = usesLargeText(context);
    return Semantics(
      container: true,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => context.pushNamed(
          FriendRouteNames.detail,
          pathParameters: {'friendId': friend.id},
        ),
        child: Container(
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            spacing: AppSpacing.md,
            children: [
              const FriendThumb(),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.xs,
                  children: [
                    Text(
                      personName(l10n, friend.name),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: PerchText.label
                          .copyWith(color: AppColors.textPrimary),
                    ),
                    if (together != null)
                      Text(
                        together,
                        style: PerchText.caption
                            .copyWith(color: AppColors.textSecondary),
                      ),
                    // 안정은 표시하지 않는다. 알 수 없을 때도 같다.
                    if (friend.state == FriendState.changed)
                      const FriendChanged(),
                    if (stacked) FriendStreak(friend.streak),
                  ],
                ),
              ),
              if (!stacked) FriendStreak(friend.streak),
            ],
          ),
        ),
      ),
    );
  }
}

/// 받은 요청 하나. 알림함의 요청과 같은 것이고, 한쪽에서 답하면 둘 다 바뀐다.
class _RequestRow extends ConsumerStatefulWidget {
  const _RequestRow(this.request, {super.key, required this.onAnswered});

  final PersonName request;

  /// 결과 문구를 보인다. 답하면 이 줄이 사라지므로 묶음이 대신한다.
  final ValueChanged<String> onAnswered;

  @override
  ConsumerState<_RequestRow> createState() => _RequestRowState();
}

class _RequestRowState extends ConsumerState<_RequestRow> {
  bool _busy = false;

  String _name(AppLocalizations l10n) => personName(l10n, widget.request.name);

  Future<void> _run(
    Future<String> Function(FriendsViewModel friends, AppLocalizations l10n)
        send,
  ) async {
    final l10n = AppLocalizations.of(context);
    final show = widget.onAnswered;
    setState(() => _busy = true);
    String message;
    try {
      message = await send(ref.read(friendsViewModelProvider.notifier), l10n);
    } on FriendsFull {
      message = l10n.friend_limit;
    } catch (_) {
      message = l10n.friend_actionFailed;
    }
    if (mounted) setState(() => _busy = false);
    show(message);
  }

  void _accept() => _run((friends, l10n) async {
        final friend = await friends.accept(widget.request.id);
        return friend == null
            ? l10n.friend_requestGone
            : l10n.friend_accepted(_name(l10n));
      });

  void _decline() => _run((friends, l10n) async {
        await friends.decline(widget.request.id);
        return l10n.friend_declined;
      });

  Future<void> _block() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showPerchConfirmDialog(
      context,
      title: l10n.friend_blockTitle(_name(l10n)),
      message: l10n.friend_blockBody,
      confirmLabel: l10n.friend_block,
    );
    if (!confirmed || !mounted) return;
    await _run((friends, l10n) async =>
        await friends.block(widget.request.id)
            ? l10n.friend_blocked
            : l10n.friend_requestGone);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // 이름을 묶지 않으면 화면 읽기가 제목보다 먼저 읽는다.
    return Semantics(
      container: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.friend_requestReceived(_name(l10n)),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style:
                        PerchText.bodyS.copyWith(color: AppColors.textPrimary),
                  ),
                ),
                PerchButton.text(
                  label: l10n.friend_block,
                  onPressed: _busy ? null : _block,
                ),
              ],
            ),
            Text(
              l10n.friend_acceptNotice,
              style: PerchText.caption.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              spacing: AppSpacing.sm,
              children: [
                Expanded(
                  child: PerchButton(
                    label: l10n.friend_accept,
                    size: PerchButtonSize.small,
                    onPressed: _busy ? null : _accept,
                  ),
                ),
                Expanded(
                  child: PerchButton.secondary(
                    label: l10n.friend_decline,
                    size: PerchButtonSize.small,
                    onPressed: _busy ? null : _decline,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 친구가 한 명도 없을 때.
class _Invite extends ConsumerWidget {
  const _Invite();

  Future<void> _share(BuildContext button, WidgetRef ref) async {
    try {
      final code = await ref.read(friendCodeViewModelProvider.future);
      if (code != null && button.mounted) await shareFriendCode(button, code);
    } catch (_) {
      ref.invalidate(friendCodeViewModelProvider); // 다음에 누르면 다시 받는다
      if (!button.mounted) return;
      PerchToast.show(
        button,
        AppLocalizations.of(button).friend_codeLoadFailed,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.friend_section,
            style: PerchText.label.copyWith(color: AppColors.textSecondary),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Center(
          child: BirdArt(
            breedKey: ref.watch(activePetViewModelProvider).valueOrNull?.breedKey,
            width: 130,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          l10n.friend_emptyTitle,
          textAlign: TextAlign.center,
          style: PerchText.titleM.copyWith(color: AppColors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          l10n.friend_emptyBody,
          textAlign: TextAlign.center,
          style: PerchText.bodyS.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        Builder(
          builder: (button) => PerchButton(
            label: l10n.friend_invite,
            icon: const PerchIcon(
              PerchIconData.share,
              color: AppColors.onBrandPrimary,
            ),
            onPressed: () => _share(button, ref),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        PerchButton.secondary(
          label: l10n.friend_find,
          icon: const PerchIcon(PerchIconData.search, size: 16),
          onPressed: () => context.pushNamed(FriendRouteNames.find),
        ),
      ],
    );
  }
}
