import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../theme/colors.dart';
import '../../router/app_tab.dart';
import '../../router/route_names.dart';
import '../../router/route_paths.dart';
import '../../repositories/auth_repository.dart';
import '../../utils/error_handler.dart';
import '../../utils/platform_support.dart';
import '../../view_models/auth/auth_view_model.dart';
import '../../view_models/auth/post_login_destination.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/app_snack_bar.dart';
import '../../widgets/pressable_scale.dart';
import '../../../l10n/app_localizations.dart';

/// 로그인 화면 - Figma 디자인 기반
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  bool _isGoogleLoading = false;
  bool _isAppleLoading = false;

  bool _hasNavigatedAfterLogin = false;

  /// 인증 성공 후 라우팅. [hasPets] tri-state → 목적지 결정.
  /// 재진입 가드로 중복 네비게이션을 막는다.
  void _navigateAfterLogin(bool? hasPets) {
    if (!mounted || _hasNavigatedAfterLogin) return;
    _hasNavigatedAfterLogin = true;

    switch (destinationForHasPets(hasPets)) {
      case PostLoginDestination.onboarding:
        context.goNamed(RouteNames.profileSetup);
      case PostLoginDestination.home:
        context.go(AppTab.start.path);
    }
  }

  /// 소셜 로그인 결과 처리
  void _handleSocialLoginResult(LoginOutcome outcome) {
    switch (outcome) {
      case LoginAuthenticated(:final hasPets):
        _navigateAfterLogin(hasPets);
      case LoginSignupRequired():
        final l10n = AppLocalizations.of(context);
        AppSnackBar.error(context, message: l10n.error_socialAccountConflict);
    }
  }

  Future<void> _handleGoogleLogin() async {
    if (_isGoogleLoading) return;
    setState(() => _isGoogleLoading = true);
    final l10n = AppLocalizations.of(context);
    try {
      final outcome = await ref.read(authViewModelProvider.notifier).loginWithGoogle();
      if (!mounted) return;
      if (outcome == null) return; // 사용자 취소 — 에러 없이 조용히 종료
      _handleSocialLoginResult(outcome);
    } catch (e, stackTrace) {
      if (kDebugMode) debugPrint('[Google] Error: $e');
      if (kDebugMode) debugPrint('[Google] StackTrace: $stackTrace');
      if (!mounted) return;
      final msg = ErrorHandler.getUserMessage(e, l10n, context: ErrorContext.socialLogin);
      AppSnackBar.error(context, message: msg);
    } finally {
      if (mounted) setState(() => _isGoogleLoading = false);
    }
  }

  Future<void> _handleAppleLogin() async {
    if (_isAppleLoading) return;
    setState(() => _isAppleLoading = true);
    final l10n = AppLocalizations.of(context);
    try {
      final outcome = await ref.read(authViewModelProvider.notifier).loginWithApple();
      if (!mounted) return;
      if (outcome == null) return; // 사용자 취소 — 에러 없이 조용히 종료
      _handleSocialLoginResult(outcome);
    } catch (e) {
      if (!mounted) return;
      if (kDebugMode) debugPrint('[Apple] Error: $e');
      final msg = ErrorHandler.getUserMessage(e, l10n, context: ErrorContext.socialLogin);
      AppSnackBar.error(context, message: msg);
    } finally {
      if (mounted) setState(() => _isAppleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.nearBlack),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(RoutePaths.onboarding);
            }
          },
        ),
        centerTitle: true,
        title: Text(
          l10n.login_title,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w500,
            color: AppColors.nearBlack,
            letterSpacing: -0.5,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    children: [
                      const SizedBox(height: 100),
                      // Social Login Buttons
                      _buildSocialLoginButton(
                        icon: _buildGoogleIcon(),
                        label: l10n.login_google,
                        onTap: _handleGoogleLogin,
                        isLoading: _isGoogleLoading,
                      ),
                      // Apple 로그인은 Apple 플랫폼에서만 동작한다 (감사 F10).
                      if (canStartAppleSignIn) ...[
                        const SizedBox(height: 12),
                        _buildSocialLoginButton(
                          icon: SvgPicture.asset(
                            'assets/images/btn_apple/btn_apple.svg',
                            width: 20,
                            height: 20,
                            colorFilter: const ColorFilter.mode(
                              Colors.white,
                              BlendMode.srcIn,
                            ),
                          ),
                          label: l10n.login_apple,
                          onTap: _handleAppleLogin,
                          isLoading: _isAppleLoading,
                          backgroundColor: Colors.black,
                          textColor: Colors.white,
                          borderColor: Colors.black,
                        ),
                      ],
                      const SizedBox(height: 12),
                      _buildSocialLoginButton(
                        icon: const Icon(
                          Icons.email_outlined,
                          size: 20,
                          color: AppColors.brandDark,
                        ),
                        label: l10n.login_email,
                        onTap: () => context.pushNamed(RouteNames.emailLogin),
                        isLoading: false,
                        borderColor: AppColors.brandPrimary,
                        textColor: AppColors.brandDark,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Bottom Sign Up Section
            Padding(
              padding: const EdgeInsets.only(bottom: 50),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    l10n.login_notMember,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: AppColors.textSecondary,
                      letterSpacing: -0.35,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Semantics(
                    button: true,
                    label: l10n.login_signup,
                    child: GestureDetector(
                    onTap: () => context.pushNamed(RouteNames.signup),
                    child: Text(
                      l10n.login_signup,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.brandTextOnLight,
                        letterSpacing: -0.35,
                        decoration: TextDecoration.underline,
                        decorationColor: AppColors.brandPrimary,
                      ),
                    ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSocialLoginButton({
    required Widget icon,
    required String label,
    required VoidCallback onTap,
    required bool isLoading,
    Color backgroundColor = Colors.white,
    Color textColor = const Color(0xFF1F1F1F),
    Color borderColor = const Color(0xFF747775),
  }) {
    return Semantics(
      button: true,
      label: label,
      child: PressableScale(
        onTap: isLoading ? null : onTap,
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            color: backgroundColor,
            border: Border.all(color: borderColor, width: 1),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLoading)
                AppLoading.button()
              else
                icon,
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGoogleIcon() {
    return SvgPicture.asset(
      'assets/images/btn_google/btn_google.svg',
      width: 20,
      height: 20,
    );
  }
}
