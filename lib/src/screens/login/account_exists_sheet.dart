import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../repositories/auth_repository.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../utils/platform_support.dart';
import '../../widgets/perch/perch.dart';
import 'social_login_button.dart';

/// 안내 시트에서 고른 다음 행동.
enum AccountExistsChoice { google, apple, email, createPassword }

/// 같은 이메일로 이미 가입한 계정이 있을 때 원래 방법을 안내한다 (Figma O3x).
///
/// 여기서 계정을 연결하지 않는다. 연결은 로그인한 뒤 설정에서만 한다.
/// 계정에서 지워진 소셜 로그인이면 이메일 로그인을 안내한다.
/// '다른 방법 보기'나 바깥을 누르면 null.
Future<AccountExistsChoice?> showAccountExistsSheet(
  BuildContext context,
  LoginAccountExists account,
) {
  return showPerchBottomSheet<AccountExistsChoice>(
    context,
    builder: (_) => _AccountExistsSheet(account: account),
  );
}

class _AccountExistsSheet extends StatelessWidget {
  const _AccountExistsSheet({required this.account});

  final LoginAccountExists account;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void choose(AccountExistsChoice choice) => Navigator.pop(context, choice);

    if (account.unlinked) {
      return PerchBottomSheet(
        title: l10n.account_unlinked,
        actions: [
          PerchButton(
            label: l10n.login_continueEmail,
            onPressed: () => choose(AccountExistsChoice.email),
          ),
          PerchButton.text(
            label: l10n.account_otherMethods,
            onPressed: () => Navigator.pop(context),
          ),
        ],
        child: Text(
          l10n.account_unlinkedBody,
          style: PerchText.bodyS.copyWith(color: AppColors.textSecondary),
        ),
      );
    }

    final buttons = [
      for (final method in account.methods)
        switch (method) {
          LoginMethod.google => canStartGoogleSignIn
              ? SocialLoginButton.google(
                  label: l10n.account_continueGoogle,
                  onPressed: () => choose(AccountExistsChoice.google),
                )
              : null,
          // Android에서는 Apple 로그인을 시작할 수 없다.
          LoginMethod.apple => canStartAppleSignIn
              ? SocialLoginButton.apple(
                  label: l10n.account_continueApple,
                  onPressed: () => choose(AccountExistsChoice.apple),
                )
              : null,
          LoginMethod.email => PerchButton.secondary(
              label: l10n.login_continueEmail,
              onPressed: () => choose(AccountExistsChoice.email),
            ),
        },
    ].nonNulls.toList();

    return PerchBottomSheet(
      title: switch (account.methods) {
        [LoginMethod.google] => l10n.account_existsGoogle,
        [LoginMethod.apple] => l10n.account_existsApple,
        [LoginMethod.email] => l10n.account_existsEmail,
        _ => l10n.account_exists,
      },
      actions: [
        ...buttons,
        // 쓸 수 있는 방법이 없으면 메일로 코드를 받아 비밀번호를 만들게 한다.
        if (buttons.isEmpty)
          PerchButton(
            label: l10n.account_createPassword,
            onPressed: () => choose(AccountExistsChoice.createPassword),
          ),
        PerchButton.text(
          label: l10n.account_otherMethods,
          onPressed: () => Navigator.pop(context),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            buttons.isEmpty
                ? l10n.account_noMethodBody
                : l10n.account_existsBody,
            style: PerchText.bodyS.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            account.email,
            style: PerchText.bodyS.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
