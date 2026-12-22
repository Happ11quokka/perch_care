import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/notification_settings.dart';
import '../../repositories/notification_settings_repository.dart';
import '../../router/navigation_extensions.dart';
import '../../router/route_paths.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/notification/notification_settings_view_model.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/perch/perch.dart';
import 'reminder_time_sheet.dart';

/// 알림 설정 (Figma P3).
class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(notificationSettingsViewModelProvider);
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
                    SizedBox.square(
                      dimension: 44,
                      child: IconButton(
                        tooltip: l10n.a11y_goBack,
                        onPressed: () => context.popOrGo(RoutePaths.profile),
                        icon: const PerchIcon(PerchIconData.back),
                      ),
                    ),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          l10n.notificationSettings_title,
                          textAlign: TextAlign.center,
                          style: PerchText.titleS
                              .copyWith(color: AppColors.textPrimary),
                        ),
                      ),
                    ),
                    const SizedBox(width: 44),
                  ],
                ),
              ),
            ),
            Expanded(
              child: settings.when(
                skipLoadingOnRefresh: false,
                loading: AppLoading.fullPage,
                error: (_, __) => const _LoadFailed(),
                data: (settings) => _Settings(settings),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Settings extends ConsumerWidget {
  const _Settings(this.settings);

  final NotificationSettings settings;

  Future<void> _change(
    BuildContext context,
    Future<void> saving, {
    String? savedMessage,
  }) async {
    final l10n = AppLocalizations.of(context);
    String? message = savedMessage;
    try {
      await saving;
    } catch (_) {
      message = l10n.notificationSettings_saveFailed;
    }
    if (message != null && context.mounted) PerchToast.show(context, message);
  }

  Future<void> _chooseTime(BuildContext context, WidgetRef ref) async {
    final time =
        await showReminderTimeSheet(context, initial: settings.reminderTime);
    if (time == null || !context.mounted) return;
    await _change(
      context,
      ref
          .read(notificationSettingsViewModelProvider.notifier)
          .setReminderTime(time),
      savedMessage: AppLocalizations.of(context)
          .reminderSheet_saved(time.format(context)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final reminderOn = settings.isOn(NotificationToggle.recordReminder);

    Widget toggle(NotificationToggle toggle, String label, [String? hint]) =>
        _Row(
          label: label,
          hint: hint,
          trailing: PerchToggle(
            value: settings.isOn(toggle),
            semanticLabel: label,
            onChanged: (on) => _change(
              context,
              ref
                  .read(notificationSettingsViewModelProvider.notifier)
                  .setToggle(toggle, on),
            ),
          ),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      children: [
        const _PermissionGuide(),
        _Group([
          toggle(
            NotificationToggle.recordReminder,
            l10n.notificationSettings_recordReminder,
            l10n.notificationSettings_recordReminderHint,
          ),
          _TimeRow(
            time: settings.reminderTime,
            onTap: reminderOn ? () => _chooseTime(context, ref) : null,
          ),
        ]),
        const SizedBox(height: 14),
        _Group([
          toggle(
            NotificationToggle.friendNews,
            l10n.notificationSettings_friendNews,
            l10n.notificationSettings_friendNewsHint,
          ),
          toggle(
            NotificationToggle.togetherStreak,
            l10n.notificationSettings_togetherStreak,
          ),
          toggle(
            NotificationToggle.answerArrived,
            l10n.notificationSettings_answerArrived,
          ),
          toggle(
            NotificationToggle.weeklySummary,
            l10n.notificationSettings_weeklySummary,
            l10n.notificationSettings_weeklySummaryHint,
          ),
        ]),
        const SizedBox(height: 14),
        _Group([
          toggle(
            NotificationToggle.marketing,
            l10n.notificationSettings_marketing,
          ),
        ]),
      ],
    );
  }
}

/// 휴대폰에서 알림을 막아 두면 설정을 켜도 오지 않으므로 먼저 알린다.
class _PermissionGuide extends ConsumerWidget {
  const _PermissionGuide();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permission = ref.watch(pushPermissionViewModelProvider).valueOrNull;
    if (permission == null || permission == PushPermission.granted) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final denied = permission == PushPermission.denied;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: PerchCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              denied
                  ? l10n.notificationPermission_deniedTitle
                  : l10n.notificationPermission_notAskedTitle,
              style: PerchText.label.copyWith(color: AppColors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              denied
                  ? l10n.notificationPermission_deniedBody
                  : l10n.notificationPermission_notAskedBody,
              style: PerchText.bodyS.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.md),
            PerchButton.secondary(
              label: denied
                  ? l10n.notificationPermission_openSettings
                  : l10n.notificationPermission_allow,
              size: PerchButtonSize.small,
              onPressed: () => unawaited(
                ref.read(pushPermissionViewModelProvider.notifier).turnOn(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadFailed extends ConsumerWidget {
  const _LoadFailed();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          children: [
            Text(
              l10n.notificationSettings_loadFailed,
              textAlign: TextAlign.center,
              style: PerchText.body.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.lg),
            PerchButton.secondary(
              label: l10n.hc_retry,
              size: PerchButtonSize.small,
              onPressed: () =>
                  ref.invalidate(notificationSettingsViewModelProvider),
            ),
          ],
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group(this.rows);

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    return PerchCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (final (i, row) in rows.indexed) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.surfaceDivider,
              ),
            row,
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, this.hint, required this.trailing});

  final String label;
  final String? hint;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 이름은 스위치가 읽으므로 두 번 읽지 않게 한다.
                ExcludeSemantics(
                  child: Text(
                    label,
                    style: PerchText.bodyS
                        .copyWith(color: AppColors.textPrimary),
                  ),
                ),
                if (hint case final hint?)
                  Text(
                    hint,
                    style: PerchText.caption
                        .copyWith(color: AppColors.textSecondary),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          trailing,
        ],
      ),
    );
  }
}

class _TimeRow extends StatelessWidget {
  const _TimeRow({required this.time, required this.onTap});

  final TimeOfDay time;

  /// 기록 알림이 꺼져 있으면 null.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final color = onTap == null ? AppColors.textDisabled : AppColors.textPrimary;
    final style = PerchText.bodyS.copyWith(color: color);
    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            children: [
              Flexible(
                child: Text(l10n.notificationSettings_reminderTime, style: style),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l10n.notificationSettings_everyDayAt(time.format(context)),
                  textAlign: TextAlign.end,
                  style: style,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              PerchIcon(
                PerchIconData.chevronRight,
                color: onTap == null ? color : AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
