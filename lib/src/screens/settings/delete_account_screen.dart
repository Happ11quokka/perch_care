import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/app_feature.dart';
import '../../providers/pet_providers.dart';
import '../../router/route_paths.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/auth/auth_view_model.dart';
import '../../view_models/feature_switch/feature_switch_view_model.dart';
import '../../view_models/friend/friends_view_model.dart';
import '../../view_models/shelter/shelters_view_model.dart';
import '../../view_models/streak/streak_view_model.dart';
import '../../widgets/perch/perch.dart';
import 'settings_page.dart';

/// 회원 탈퇴 (Figma P6). 지워지는 것을 보여 주고, 확인했다고 체크해야 탈퇴할 수 있다.
///
/// 사용자 데이터를 새로 저장하게 되면 여기의 목록에도 더한다. 실제로 지우는 곳은
/// 서버의 `user_service.delete_user`와 앱의 `AccountLocalData`다.
class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  bool _understood = false;
  bool _deleting = false;

  Future<void> _delete() async {
    setState(() => _deleting = true);
    final l10n = AppLocalizations.of(context);
    try {
      await ref.read(authViewModelProvider.notifier).deleteAccount();
      if (!mounted) return;
      PerchToast.show(context, l10n.deleteAccount_done);
      context.go(RoutePaths.login);
    } catch (_) {
      if (!mounted) return;
      setState(() => _deleting = false);
      PerchToast.show(
        context,
        l10n.deleteAccount_failed,
        duration: const Duration(seconds: 3),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SettingsPage(
      title: l10n.profile_deleteAccount,
      canLeave: !_deleting,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xl,
            ),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.deleteAccount_heading,
                      style: PerchText.titleM
                          .copyWith(color: AppColors.textPrimary),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SettingsGroup(rows: _whatIsDeleted(l10n)),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    l10n.deleteAccount_note,
                    style: PerchText.bodyS
                        .copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _Understood(
                    label: l10n.deleteAccount_confirm,
                    checked: _understood,
                    onTap: _deleting
                        ? null
                        : () => setState(() => _understood = !_understood),
                  ),
                ],
              ),
            ),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: _deleting
                    ? const SizedBox.square(
                        dimension: 56,
                        child: Padding(
                          padding: EdgeInsets.all(AppSpacing.lg),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      )
                    : PerchButton.secondary(
                        label: l10n.deleteAccount_action,
                        destructive: true,
                        onPressed:
                            _understood ? () => unawaited(_delete()) : null,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 숫자는 실제 값이다. 모르거나 없는 것은 숫자를 지어내지 않고 뺀다.
  List<Widget> _whatIsDeleted(AppLocalizations l10n) {
    final birds = ref.watch(petListViewModelProvider).valueOrNull?.length ?? 0;
    final best = ref.watch(streakViewModelProvider).valueOrNull?.best ?? 0;
    final all = ref.watch(friendsViewModelProvider).valueOrNull;
    final friends = all?.friends.length ?? 0;
    final shelters = ref.watch(featureEnabledProvider(AppFeature.shelter))
        ? ref.watch(sheltersViewModelProvider).valueOrNull?.length ?? 0
        : 0;
    return [
      SettingsRow(
        label: l10n.deleteAccount_records(birds),
        value: l10n.deleteAccount_recordsDetail,
      ),
      if (friends > 0)
        SettingsRow(
          label: l10n.deleteAccount_friends(friends),
          value: all!.togetherCount > 0
              ? l10n.deleteAccount_friendsTogether
              : l10n.deleteAccount_friendsDetail,
        ),
      SettingsRow(
        label: l10n.deleteAccount_chats,
        value: l10n.deleteAccount_chatsDetail,
      ),
      if (best > 0)
        SettingsRow(
          label: l10n.deleteAccount_streak,
          value: l10n.deleteAccount_streakDetail(best),
        ),
      if (shelters > 0)
        SettingsRow(
          label: l10n.deleteAccount_shelter,
          value: l10n.deleteAccount_shelterDetail(shelters),
        ),
      SettingsRow(
        label: l10n.deleteAccount_account,
        value: l10n.deleteAccount_accountDetail,
      ),
    ];
  }
}

class _Understood extends StatelessWidget {
  const _Understood({
    required this.label,
    required this.checked,
    required this.onTap,
  });

  final String label;
  final bool checked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      checked: checked,
      enabled: onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: PerchCard(
          child: Row(
            children: [
              AnimatedContainer(
                duration: AppDurations.of(context, AppDurations.feedback),
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  color: checked ? AppColors.textPrimary : AppColors.surfaceCard,
                  border: Border.all(
                    color:
                        checked ? AppColors.textPrimary : AppColors.lineDefault,
                    width: 1.75,
                  ),
                ),
                child: checked
                    ? const PerchIcon(
                        PerchIconData.check,
                        size: 14,
                        color: AppColors.white,
                      )
                    : null,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  label,
                  style: PerchText.bodyS.copyWith(color: AppColors.textPrimary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
