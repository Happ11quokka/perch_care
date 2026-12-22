import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/friend.dart';
import '../../router/navigation_extensions.dart';
import '../../router/route_paths.dart';
import '../../view_models/friend/friends_view_model.dart';
import '../../widgets/perch/perch.dart';
import 'friend_code.dart';

/// 친구 관리 시트 (Figma S9): 끊기와 차단.
///
/// 끊기만 하면 상대가 바로 다시 요청할 수 있어 차단을 함께 둔다. 끝나면 [screen]을 닫는다.
Future<void> manageFriend(
  BuildContext screen,
  WidgetRef ref,
  Friend friend,
) async {
  final l10n = AppLocalizations.of(screen);
  final name = personName(l10n, friend.name);
  final block = await showPerchBottomSheet<bool>(
    screen,
    builder: (sheet) => PerchBottomSheet(
      actions: [
        PerchButton.secondary(
          label: l10n.friend_block,
          onPressed: () => Navigator.of(sheet).pop(true),
        ),
        PerchButton.text(
          label: l10n.common_cancel,
          onPressed: () => Navigator.of(sheet).pop(),
        ),
      ],
      child: PerchButton.secondary(
        label: l10n.friend_unfriend,
        destructive: true,
        onPressed: () => Navigator.of(sheet).pop(false),
      ),
    ),
  );
  if (block == null || !screen.mounted) return;

  final confirmed = await showPerchConfirmDialog(
    screen,
    title:
        block ? l10n.friend_blockTitle(name) : l10n.friend_unfriendTitle(name),
    message: block
        ? l10n.friend_blockFriendBody
        : friend.together == FriendTogether.on
            ? l10n.friend_unfriendBodyTogether
            : l10n.friend_unfriendBody,
    confirmLabel: block ? l10n.friend_block : l10n.friend_unfriendConfirm,
  );
  if (!confirmed || !screen.mounted) return;

  final friends = ref.read(friendsViewModelProvider.notifier);
  String message;
  try {
    if (block) {
      message = await friends.blockFriend(friend.id)
          ? l10n.friend_blocked
          : l10n.friend_gone;
    } else {
      await friends.unfriend(friend.id);
      message = l10n.friend_unfriended;
    }
  } catch (_) {
    if (screen.mounted) PerchToast.show(screen, l10n.friend_actionFailed);
    return;
  }
  if (!screen.mounted) return;
  PerchToast.show(screen, message);
  screen.popOrGo(RoutePaths.profile);
}
