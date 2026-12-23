import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/friend.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/friend/friend_sharing_view_model.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/perch/perch.dart';
import '../settings/settings_page.dart';

/// 친구에게 보이는 것. 디자인에 없는 화면이라 알림 설정의 모양을 따른다.
class FriendSharingScreen extends ConsumerWidget {
  const FriendSharingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return SettingsPage(
      title: l10n.friendSharing_title,
      child: ref.watch(friendSharingViewModelProvider).when(
            skipLoadingOnRefresh: false,
            loading: AppLoading.fullPage,
            error: (_, __) => SettingsLoadFailed(
              message: l10n.friendSharing_loadFailed,
              onRetry: () => ref.invalidate(friendSharingViewModelProvider),
            ),
            data: _Sharing.new,
          ),
    );
  }
}

class _Sharing extends ConsumerWidget {
  const _Sharing(this.sharing);

  final FriendSharing sharing;

  Future<void> _change(BuildContext context, Future<void> saving) async {
    final failed = AppLocalizations.of(context).notificationSettings_saveFailed;
    try {
      await saving;
    } catch (_) {
      if (context.mounted) PerchToast.show(context, failed);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    FriendSharingViewModel edit() =>
        ref.read(friendSharingViewModelProvider.notifier);
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      children: [
        SettingsGroup(rows: [
          SettingsToggleRow(
            label: l10n.friendSharing_state,
            hint: l10n.friendSharing_stateHint,
            value: sharing.state,
            onChanged: (on) => _change(context, edit().setState(on)),
          ),
          SettingsToggleRow(
            label: l10n.friendSharing_today,
            hint: l10n.friendSharing_todayHint,
            value: sharing.recordedToday,
            onChanged: (on) => _change(context, edit().setRecordedToday(on)),
          ),
        ]),
        const SizedBox(height: AppSpacing.md),
        Text(
          l10n.friendSharing_notice,
          style: PerchText.caption.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
