import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../l10n/app_localizations.dart';
import '../../data/terms_content.dart';
import '../../models/account.dart';
import '../../providers/locale_provider.dart';
import '../../providers/service_providers.dart';
import '../../router/hospital_navigation.dart';
import '../../router/route_names.dart';
import '../../router/route_paths.dart';
import '../../router/routes/settings_routes.dart';
import '../../services/analytics/analytics_service.dart';
import '../../theme/colors.dart';
import '../../theme/large_text.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../utils/error_handler.dart';
import '../../view_models/account/account_view_model.dart';
import '../../view_models/auth/auth_view_model.dart';
import '../../view_models/usage_stats/usage_stats_view_model.dart';
import '../../widgets/perch/perch.dart';
import '../export/record_export_sheet.dart';
import 'language_sheet.dart';
import 'settings_page.dart';

/// 설정 (Figma P2).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  /// 약관에 적힌 연락처와 같다 (`terms_content.dart`).
  static const _supportEmail = 'support@perchcare.com';

  Future<void> _contact(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    var opened = false;
    try {
      opened = await launchUrl(Uri(scheme: 'mailto', path: _supportEmail));
    } catch (_) {
      // 메일 앱이 없으면 예외가 나는 기기가 있다.
    }
    if (opened) return;
    await Clipboard.setData(const ClipboardData(text: _supportEmail));
    if (!context.mounted) return;
    PerchToast.show(
      context,
      l10n.settings_contactCopied(_supportEmail),
      duration: const Duration(seconds: 3),
    );
  }

  Future<void> _setUsageStats(
    BuildContext context,
    WidgetRef ref,
    bool on,
  ) async {
    final l10n = AppLocalizations.of(context);
    try {
      await ref.read(usageStatsViewModelProvider.notifier).setEnabled(on);
    } catch (_) {
      if (!context.mounted) return;
      PerchToast.show(context, l10n.notificationSettings_saveFailed);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final account = ref.watch(accountViewModelProvider).valueOrNull;
    final usageStats = ref.watch(usageStatsViewModelProvider);
    void open(String route, {Object? extra}) =>
        context.pushNamed(route, extra: extra);

    final groups = [
      SettingsGroup(
        title: l10n.settings_groupAccount,
        rows: [
          SettingsRow(
            label: l10n.profileEdit_title,
            onTap: () => open(RouteNames.profileSetup),
          ),
          SettingsRow(
            label: l10n.linkedAccounts_title,
            value: account == null ? null : _loginMethods(l10n, account),
            onTap: () => open(SettingsRouteNames.linkedAccounts),
          ),
        ],
      ),
      SettingsGroup(
        title: l10n.settings_groupNotifications,
        rows: [
          SettingsRow(
            label: l10n.notificationSettings_title,
            onTap: () => open(notificationSettingsRoute),
          ),
        ],
      ),
      SettingsGroup(
        title: l10n.friend_section,
        rows: [
          SettingsRow(
            label: l10n.friendSharing_title,
            onTap: () => open(SettingsRouteNames.friendSharing),
          ),
        ],
      ),
      SettingsGroup(
        title: l10n.settings_groupRecords,
        rows: [
          SettingsRow(
            label: l10n.export_title,
            onTap: () => showRecordExportSheet(context),
          ),
        ],
      ),
      SettingsGroup(
        title: l10n.settings_groupApp,
        rows: [
          SettingsRow(
            label: l10n.settings_language,
            value: languageName(l10n, ref.watch(localeNotifierProvider)),
            onTap: () => showLanguageSheet(context),
          ),
          // 동의하기 전에는 모으지 않으므로 끌 것도 없다.
          if (usageStats.consented)
            SettingsToggleRow(
              label: l10n.settings_usageStats,
              hint: l10n.settings_usageStatsHint,
              value: usageStats.enabled,
              onChanged: (on) => _setUsageStats(context, ref, on),
            ),
        ],
      ),
      SettingsGroup(
        title: l10n.settings_groupHelp,
        rows: [
          SettingsRow(
            label: l10n.hospital_find,
            onTap: () => openHospitalSearch(context),
          ),
          SettingsRow(
            label: l10n.faq_title,
            onTap: () => open(RouteNames.faq),
          ),
          SettingsRow(
            label: l10n.settings_contact,
            onTap: () => _contact(context),
          ),
          SettingsRow(
            label: l10n.profile_rateApp,
            onTap: () => AnalyticsService.instance.openStoreListing(),
          ),
        ],
      ),
      SettingsGroup(
        title: l10n.settings_groupLegal,
        rows: [
          SettingsRow(
            label: l10n.terms_termsOfService,
            onTap: () => open(
              RouteNames.termsDetail,
              extra: TermsType.termsOfService,
            ),
          ),
          SettingsRow(
            label: l10n.terms_privacyPolicy,
            onTap: () => open(
              RouteNames.termsDetail,
              extra: TermsType.privacyPolicy,
            ),
          ),
          SettingsRow(
            label: l10n.settings_version,
            value: ref.watch(appVersionProvider).valueOrNull,
          ),
        ],
      ),
    ];

    return SettingsPage(
      title: l10n.settings_title,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        children: [
          for (final group in groups) ...[
            group,
            const SizedBox(height: 14),
          ],
          Flex(
            direction:
                usesLargeText(context) ? Axis.vertical : Axis.horizontal,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const _LogoutButton(),
              PerchButton.text(
                label: l10n.profile_deleteAccount,
                textStyle: PerchText.caption,
                onPressed: () => open(SettingsRouteNames.deleteAccount),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// "이메일 · Apple"처럼 지금 로그인할 수 있는 방법.
  static String _loginMethods(AppLocalizations l10n, Account account) => {
        if (account.hasPassword) l10n.linkedAccounts_email,
        for (final linked in account.linked) linked.provider.label,
      }.join(' · ');
}

class _LogoutButton extends ConsumerStatefulWidget {
  const _LogoutButton();

  @override
  ConsumerState<_LogoutButton> createState() => _LogoutButtonState();
}

class _LogoutButtonState extends ConsumerState<_LogoutButton> {
  bool _busy = false;

  Future<void> _logout() async {
    setState(() => _busy = true);
    final l10n = AppLocalizations.of(context);
    final auth = ref.read(authViewModelProvider.notifier);
    try {
      // 보낼 수 있는 것은 먼저 보내고, 그래도 남은 것만 알린다.
      final unsent = await auth.sendUnsentRecords();
      if (!mounted) return;
      setState(() => _busy = false); // 묻는 동안에는 뒤에서 돌지 않는다
      final account = ref.read(accountViewModelProvider).valueOrNull;
      final confirmed = await showPerchConfirmDialog(
        context,
        title: l10n.logout_title,
        message: [
          if (account?.cannotLogInAgain ?? false)
            l10n.logout_noWayBack
          else if (unsent == 0)
            l10n.logout_message,
          if (unsent > 0) l10n.logout_unsent(unsent),
        ].join('\n\n'),
        confirmLabel: l10n.profile_logout,
      );
      if (!confirmed || !mounted) return;
      setState(() => _busy = true);
      await auth.logout();
      if (mounted) context.go(RoutePaths.login);
    } catch (e) {
      if (!mounted) return;
      PerchToast.show(context, ErrorHandler.getUserMessage(e, l10n));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_busy) {
      return const SizedBox(
        width: 72,
        height: 44,
        child: Center(
          child: SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      );
    }
    return PerchButton.text(
      label: AppLocalizations.of(context).profile_logout,
      textStyle: PerchText.caption,
      onPressed: () => unawaited(_logout()),
    );
  }
}
