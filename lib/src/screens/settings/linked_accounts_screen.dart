import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/account.dart';
import '../../repositories/auth_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../utils/error_handler.dart';
import '../../utils/platform_support.dart';
import '../../view_models/account/account_view_model.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/perch/perch.dart';
import 'settings_page.dart';

/// 연결된 계정 (Figma P4). 이메일과 Apple·Google만 보인다.
class LinkedAccountsScreen extends ConsumerStatefulWidget {
  const LinkedAccountsScreen({super.key});

  @override
  ConsumerState<LinkedAccountsScreen> createState() =>
      _LinkedAccountsScreenState();
}

class _LinkedAccountsScreenState extends ConsumerState<LinkedAccountsScreen> {
  /// 연결하거나 끊는 중인지. 겹쳐 누르면 마지막 방법까지 끊으려 할 수 있다.
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // 다른 기기에서 바꿨을 수 있어 열 때마다 맞춘다.
    unawaited(Future(() {
      if (mounted) ref.read(accountViewModelProvider.notifier).refresh();
    }));
  }

  /// [action]이 돌려준 문구를 알린다. null이면 사용자가 그만둔 것이다.
  Future<void> _run(Future<String?> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    final l10n = AppLocalizations.of(context);
    String? message;
    try {
      message = await action();
    } on LastLoginMethod {
      message = l10n.linkedAccounts_lastMethod;
    } catch (e) {
      message = ErrorHandler.getUserMessage(
        e,
        l10n,
        context: ErrorContext.socialLogin,
      );
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (message != null) {
      PerchToast.show(context, message, duration: const Duration(seconds: 3));
    }
  }

  Future<void> _link(SocialProvider provider) => _run(() async {
        final l10n = AppLocalizations.of(context);
        try {
          final linked =
              await ref.read(accountViewModelProvider.notifier).link(provider);
          return linked ? l10n.linkedAccounts_linkDone(provider.label) : null;
        } on LinkedToAnotherUser {
          return l10n.linkedAccounts_otherUser(provider.label);
        }
      });

  Future<void> _unlink(LinkedAccount account) => _run(() async {
        final l10n = AppLocalizations.of(context);
        final name = account.provider.label;
        final confirmed = await showPerchConfirmDialog(
          context,
          title: l10n.linkedAccounts_unlinkTitle(name),
          message: l10n.linkedAccounts_unlinkMessage(name),
          confirmLabel: l10n.linkedAccounts_unlink,
        );
        if (!confirmed || !mounted) return null;
        await ref.read(accountViewModelProvider.notifier).unlink(account);
        return l10n.linkedAccounts_unlinkDone(name);
      });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(accountViewModelProvider);
    final account = state.valueOrNull;
    return SettingsPage(
      title: l10n.linkedAccounts_title,
      child: account != null
          ? _list(l10n, account)
          : state.hasError
              ? SettingsLoadFailed(
                  message: l10n.profile_accountLoadFailed,
                  onRetry: () => ref.invalidate(accountViewModelProvider),
                )
              : AppLoading.fullPage(),
    );
  }

  Widget _list(AppLocalizations l10n, Account account) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      children: [
        SettingsGroup(
          rows: [
            if (account.hasPassword)
              SettingsRow(
                label: l10n.linkedAccounts_email,
                hint: account.email,
                value: l10n.linkedAccounts_linked,
              ),
            for (final provider in SocialProvider.values)
              ..._rowsFor(l10n, account, provider),
          ],
        ),
        if (!account.canUnlink) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            account.cannotLogInAgain
                ? l10n.linkedAccounts_none
                : l10n.linkedAccounts_lastMethod,
            style: PerchText.caption.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ],
    );
  }

  /// 연결된 계정마다 한 줄. 옛 앱에서는 같은 곳의 계정을 둘 이상 연결할 수 있었다.
  Iterable<Widget> _rowsFor(
    AppLocalizations l10n,
    Account account,
    SocialProvider provider,
  ) {
    final linked = account.linked.where((a) => a.provider == provider);
    if (linked.isEmpty) {
      // 안드로이드에서는 애플 로그인을 시작할 수 없다. 연결된 것을 끊을 수는 있다.
      if (provider == SocialProvider.apple && !canStartAppleSignIn) return [];
      if (provider == SocialProvider.google && !canStartGoogleSignIn) return [];
      return [
        SettingsRow(
          label: provider.label,
          trailing: _Action(
            label: l10n.linkedAccounts_link,
            semanticLabel: '${provider.label} ${l10n.linkedAccounts_link}',
            onPressed: _busy ? null : () => _link(provider),
          ),
        ),
      ];
    }
    return [
      for (final each in linked)
        SettingsRow(
          label: provider.label,
          hint: each.email,
          value: account.canUnlink ? null : l10n.linkedAccounts_linked,
          trailing: account.canUnlink
              ? _Action(
                  label: l10n.linkedAccounts_unlink,
                  semanticLabel:
                      '${provider.label} ${l10n.linkedAccounts_unlink}',
                  onPressed: _busy ? null : () => _unlink(each),
                )
              : null,
        ),
    ];
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.label,
    required this.semanticLabel,
    required this.onPressed,
  });

  final String label;
  final String semanticLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      enabled: onPressed != null,
      label: semanticLabel,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          child: Align(
            widthFactor: 1,
            heightFactor: 1,
            alignment: Alignment.centerRight,
            child: Text(
              label,
              style: PerchText.label.copyWith(
                color: onPressed == null
                    ? AppColors.textDisabled
                    : AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
