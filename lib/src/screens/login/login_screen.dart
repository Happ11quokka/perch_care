import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemNavigator;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../repositories/auth_repository.dart';
import '../../router/route_names.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../utils/error_handler.dart';
import '../../utils/platform_support.dart';
import '../../view_models/auth/auth_view_model.dart';
import '../../view_models/auth/session_view_model.dart';
import '../../widgets/perch/perch.dart';
import 'account_exists_sheet.dart';
import 'auth_page.dart';
import 'social_login_button.dart';

/// 로그인 첫 화면 (Figma O3): Apple · Google · 이메일.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  /// 진행 중인 방법. 하나가 끝날 때까지 다른 버튼도 막는다.
  LoginMethod? _busy;

  @override
  void initState() {
    super.initState();
    if (!ref.read(sessionViewModelProvider)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showAuthError(
        context,
        AppLocalizations.of(context).login_sessionExpired,
      );
    });
  }

  Future<void> _signIn(LoginMethod method) async {
    if (_busy != null) return;
    final l10n = AppLocalizations.of(context);
    final viewModel = ref.read(authViewModelProvider.notifier);

    LoginOutcome? outcome;
    setState(() => _busy = method);
    try {
      outcome = method == LoginMethod.apple
          ? await viewModel.loginWithApple()
          : await viewModel.loginWithGoogle();
    } catch (e, stackTrace) {
      if (kDebugMode) debugPrint('[${method.name}] $e\n$stackTrace');
      if (!mounted) return;
      showAuthError(
        context,
        ErrorHandler.getUserMessage(e, l10n, context: ErrorContext.socialLogin),
      );
    } finally {
      if (mounted) setState(() => _busy = null);
    }
    if (!mounted) return;

    switch (outcome) {
      case null: // 사용자가 취소했거나 위에서 오류를 보여 줬다
        return;
      case LoginAuthenticated():
        goAfterLogin(context, outcome);
      case LoginAccountExists():
        await _continueWithExisting(outcome);
      case LoginSignupRequired():
        showAuthError(context, l10n.error_unexpected);
    }
  }

  Future<void> _continueWithExisting(LoginAccountExists account) async {
    final choice = await showAccountExistsSheet(context, account);
    if (!mounted) return;
    switch (choice) {
      case null:
        return;
      case AccountExistsChoice.google:
        await _signIn(LoginMethod.google);
      case AccountExistsChoice.apple:
        await _signIn(LoginMethod.apple);
      case AccountExistsChoice.email when account.unlinked:
        context.pushNamed(RouteNames.emailLogin);
      case AccountExistsChoice.email:
        context.pushNamed(RouteNames.emailPassword, extra: account.email);
      case AccountExistsChoice.createPassword:
        await _createPassword(account.email);
    }
  }

  Future<void> _createPassword(String email) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = LoginMethod.email);
    try {
      await ref.read(authViewModelProvider.notifier).sendResetCode(email);
    } catch (e) {
      if (!mounted) return;
      showAuthError(
        context,
        ErrorHandler.getUserMessage(
          e,
          l10n,
          context: ErrorContext.forgotPassword,
        ),
      );
      return;
    } finally {
      if (mounted) setState(() => _busy = null);
    }
    if (!mounted) return;
    final changed = await context.pushNamed<bool>(
      RouteNames.forgotPasswordReset,
      extra: email,
    );
    if (changed == true && mounted) {
      context.pushNamed(RouteNames.emailPassword, extra: email);
    }
  }

  void _openEmailLogin() => context.pushNamed(RouteNames.emailLogin);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final idle = _busy == null;
    return PopScope(
      // 로그인이 풀려 덮은 화면은 다시 로그인해야 보인다. 뒤로 가면 앱을 나간다.
      canPop: !Navigator.canPop(context),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) SystemNavigator.pop();
      },
      child: Scaffold(
        backgroundColor: AppColors.surfacePage,
        body: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 96, 24, 32),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SvgPicture.asset(
                        'assets/images/logo_perch.svg',
                        width: 56,
                        height: 56,
                        excludeFromSemantics: true,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Semantics(
                        header: true,
                        child: Text(
                          l10n.login_headline,
                          style: PerchText.titleL
                              .copyWith(color: AppColors.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    0,
                    AppSpacing.xl,
                    AppSpacing.massive,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Apple 로그인은 Apple 플랫폼에서만 동작한다 (감사 F10).
                      if (canStartAppleSignIn) ...[
                        SocialLoginButton.apple(
                          label: l10n.login_apple,
                          loading: _busy == LoginMethod.apple,
                          onPressed:
                              idle ? () => _signIn(LoginMethod.apple) : null,
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (canStartGoogleSignIn) ...[
                        SocialLoginButton.google(
                          label: l10n.login_google,
                          loading: _busy == LoginMethod.google,
                          onPressed:
                              idle ? () => _signIn(LoginMethod.google) : null,
                        ),
                        const SizedBox(height: 10),
                        PerchButton.text(
                          label: l10n.login_continueEmail,
                          onPressed: idle ? _openEmailLogin : null,
                        ),
                      ] else
                        // 소셜 버튼이 없으면 이메일이 으뜸 버튼이다.
                        PerchButton(
                          label: l10n.login_continueEmail,
                          onPressed: idle ? _openEmailLogin : null,
                        ),
                      if (!canStartAppleSignIn) ...[
                        const SizedBox(height: 10),
                        Text(
                          canStartGoogleSignIn
                              ? l10n.login_appleElsewhere
                              : l10n.login_appleElsewhereEmail,
                          textAlign: TextAlign.center,
                          style: PerchText.caption
                              .copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
