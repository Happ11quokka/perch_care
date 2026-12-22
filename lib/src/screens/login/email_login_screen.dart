import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../router/navigation_extensions.dart';
import '../../router/app_tab.dart';
import '../../router/route_names.dart';
import '../../router/route_paths.dart';
import '../../repositories/auth_repository.dart';
import '../../utils/error_handler.dart';
import '../../utils/platform_support.dart';
import '../../view_models/auth/auth_view_model.dart';
import '../../view_models/auth/post_login_destination.dart';
import '../../widgets/app_snack_bar.dart';
import '../../widgets/pressable_scale.dart';
import '../../../l10n/app_localizations.dart';

/// 이메일 로그인 화면 - Figma 디자인 기반
class EmailLoginScreen extends ConsumerStatefulWidget {
  const EmailLoginScreen({super.key});

  @override
  ConsumerState<EmailLoginScreen> createState() => _EmailLoginScreenState();
}

class _EmailLoginScreenState extends ConsumerState<EmailLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocusNode = FocusNode();
  final _passwordFocusNode = FocusNode();

  bool _isLoading = false;
  bool _isGoogleLoading = false;
  bool _isAppleLoading = false;

  bool _saveId = false;
  bool _obscurePassword = true;
  bool _emailHasFocus = false;
  bool _passwordHasFocus = false;
  bool _hasNavigatedAfterLogin = false;

  // 아이콘 에셋 경로
  static const String _emailIconPath = 'assets/images/signup_vector/email.svg';
  static const String _lockIconPath = 'assets/images/signup_vector/password.svg';
  static const String _checkIconPath =
      'assets/images/b54717784f94f4ef1b3ab356fb0d4011afe42f97.svg';
  static const String _checkIconGrayPath = 'assets/images/check_gray_icon.svg';
  static const String _eyeOffIconPath =
      'assets/images/f0ffc30923267d4d3ce1de841633a20fc519ce41.svg';

  @override
  void initState() {
    super.initState();
    _emailFocusNode.addListener(_onEmailFocusChange);
    _passwordFocusNode.addListener(_onPasswordFocusChange);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocusNode.removeListener(_onEmailFocusChange);
    _passwordFocusNode.removeListener(_onPasswordFocusChange);
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    super.dispose();
  }

  void _onEmailFocusChange() {
    setState(() {
      _emailHasFocus = _emailFocusNode.hasFocus;
    });
  }

  void _onPasswordFocusChange() {
    setState(() {
      _passwordHasFocus = _passwordFocusNode.hasFocus;
    });
  }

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

  bool get _emailHasValue => _emailController.text.isNotEmpty;
  bool get _passwordHasValue => _passwordController.text.isNotEmpty;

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
          onPressed: () => context.popOrGo(RoutePaths.login),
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
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.opaque,
        child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 43),
                        // 이메일 필드
                        _buildInputField(
                          label: l10n.input_email,
                          controller: _emailController,
                          focusNode: _emailFocusNode,
                          hintText: l10n.input_email_hint,
                          iconPath: _emailIconPath,
                          hasFocus: _emailHasFocus,
                          hasValue: _emailHasValue,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 20),
                        // 비밀번호 필드
                        _buildInputField(
                          label: l10n.input_password,
                          controller: _passwordController,
                          focusNode: _passwordFocusNode,
                          hintText: l10n.input_password_hint,
                          iconPath: _lockIconPath,
                          hasFocus: _passwordHasFocus,
                          hasValue: _passwordHasValue,
                          obscureText: _obscurePassword,
                          showPasswordToggle: true,
                        ),
                        const SizedBox(height: 16),
                        // 아이디 저장 & 아이디/비밀번호 찾기
                        _buildOptionsRow(),
                        const SizedBox(height: 50),
                        // 로그인 버튼
                        _buildLoginButton(),
                        const SizedBox(height: 40),
                        // 소셜 로그인 아이콘들
                        _buildSocialLoginRow(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // 하단 회원가입 안내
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
      ),
    );
  }

  Widget _buildInputField({
    required String label,
    required TextEditingController controller,
    required FocusNode focusNode,
    required String hintText,
    required String iconPath,
    required bool hasFocus,
    required bool hasValue,
    TextInputType? keyboardType,
    bool obscureText = false,
    bool showPasswordToggle = false,
  }) {
    // 활성 상태: 포커스가 있거나 값이 있을 때
    final isActive = hasFocus || hasValue;
    final borderColor = isActive ? AppColors.brandPrimary : AppColors.warmGray;
    final bgColor = (hasFocus && hasValue)
        ? AppColors.brandPrimary.withValues(alpha: 0.1)
        : Colors.transparent;
    final iconColor = isActive ? AppColors.brandPrimary : AppColors.warmGray;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: AppColors.textSecondary,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        AnimatedContainer(
          duration: AppDurations.of(context, AppDurations.quick),
          curve: AppCurves.enter,
          height: 64,
          decoration: BoxDecoration(
            color: bgColor,
            border: Border.all(color: borderColor, width: 1),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              const SizedBox(width: 20),
              SvgPicture.asset(
                iconPath,
                width: 20,
                height: 20,
                colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  keyboardType: keyboardType,
                  obscureText: obscureText,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: AppColors.nearBlack,
                    letterSpacing: 0.07,
                  ),
                  decoration: InputDecoration(
                    hintText: hintText,
                    hintStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      color: AppColors.textSecondary,
                      letterSpacing: 0.07,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false, // 테마 기본 배경색 제거
                    fillColor: Colors.transparent,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              if (showPasswordToggle)
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(right: 20),
                    child: SvgPicture.asset(
                      _eyeOffIconPath,
                      width: 20,
                      height: 17,
                      colorFilter: const ColorFilter.mode(
                        AppColors.warmGray,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                )
              else
                const SizedBox(width: 20),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOptionsRow() {
    final l10n = AppLocalizations.of(context);
    // 큰 글자 크기에서 두 항목이 한 줄에 안 들어가면 다음 줄로 내린다
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: [
        // 아이디 저장 체크박스
        Semantics(
          button: true,
          label: l10n.login_saveId,
          child: GestureDetector(
          onTap: () {
            setState(() {
              _saveId = !_saveId;
            });
          },
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: _saveId ? AppColors.brandPrimary : Colors.transparent,
                  border: Border.all(
                    color: _saveId ? AppColors.brandPrimary : AppColors.warmGray,
                    width: 1,
                  ),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: _saveId
                    ? Padding(
                        padding: const EdgeInsets.all(3),
                        child: SvgPicture.asset(
                          _checkIconPath,
                          width: 16,
                          height: 16,
                        ),
                      )
                    : Padding(
                        padding: const EdgeInsets.all(3),
                        child: SvgPicture.asset(
                          _checkIconGrayPath,
                          width: 16,
                          height: 16,
                        ),
                      ),
              ),
              const SizedBox(width: 8),
              Text(
                l10n.login_saveId,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.07,
                ),
              ),
            ],
          ),
        ),
        ),
        // 아이디/비밀번호 찾기
        Semantics(
          button: true,
          label: l10n.login_findIdPassword,
          child: GestureDetector(
          onTap: () {
            context.pushNamed(RouteNames.forgotPasswordMethod);
          },
          child: Text(
            l10n.login_findIdPassword,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: AppColors.textSecondary,
              letterSpacing: 0.07,
            ),
          ),
        ),
        ),
      ],
    );
  }

  Widget _buildLoginButton() {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      button: true,
      label: l10n.login_button,
      child: PressableScale(
      onTap: _isLoading ? null : _handleLogin,
      child: Container(
        height: 60,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [AppColors.brandPrimary, AppColors.brandDark],
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Center(
          child: AnimatedSwitcher(
            duration: AppDurations.of(context, AppDurations.feedback),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.9, end: 1.0).animate(animation),
                child: child,
              ),
            ),
            child: _isLoading
                ? const SizedBox(
                    key: ValueKey('login_loading'),
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Text(
                    l10n.login_button,
                    key: const ValueKey('login_label'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      letterSpacing: -0.45,
                    ),
                  ),
          ),
        ),
      ),
    ),
    );
  }

  Widget _buildSocialLoginRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // 구글
        _buildSocialLoginButton(
          onTap: _handleGoogleLogin,
          isLoading: _isGoogleLoading,
          borderColor: const Color(0xFF747775),
          semanticsLabel: 'Sign in with Google',
          child: SvgPicture.asset(
            'assets/images/btn_google/btn_google.svg',
            width: 24,
            height: 24,
          ),
        ),
        // Apple 로그인은 Apple 플랫폼에서만 동작한다 (감사 F10).
        if (canStartAppleSignIn) ...[
          const SizedBox(width: 8),
          _buildSocialLoginButton(
            onTap: _handleAppleLogin,
            isLoading: _isAppleLoading,
            backgroundColor: Colors.black,
            borderColor: Colors.black,
            loadingColor: Colors.white,
            semanticsLabel: 'Sign in with Apple',
            child: SvgPicture.asset(
              'assets/images/btn_apple/apple_logo_white.svg',
              width: 60,
              height: 60,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSocialLoginButton({
    required VoidCallback onTap,
    required bool isLoading,
    required Widget child,
    Color? backgroundColor,
    Color? borderColor,
    Color? loadingColor,
    String? semanticsLabel,
  }) {
    return Semantics(
      button: true,
      label: semanticsLabel,
      child: PressableScale(
      onTap: isLoading ? null : onTap,
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          color: backgroundColor,
          border: Border.all(color: borderColor ?? AppColors.gray300, width: 1),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Center(
          child: isLoading
              ? SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: loadingColor,
                  ),
                )
              : child,
        ),
      ),
    ),
    );
  }

  Future<void> _handleLogin() async {
    FocusScope.of(context).unfocus();
    final l10n = AppLocalizations.of(context);

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty) {
      AppSnackBar.warning(context, message: l10n.validation_enterEmail);
      return;
    }

    if (password.isEmpty) {
      AppSnackBar.warning(context, message: l10n.validation_enterPassword);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final outcome = await ref.read(authViewModelProvider.notifier).signInWithEmail(
            email: email,
            password: password,
          );
      if (!mounted) return;
      // 이메일 로그인은 항상 LoginAuthenticated를 반환한다.
      if (outcome is LoginAuthenticated) {
        _navigateAfterLogin(outcome.hasPets);
      }
    } catch (e) {
      if (!mounted) return;
      final msg = ErrorHandler.getUserMessage(e, l10n, context: ErrorContext.login);
      AppSnackBar.error(context, message: msg);
    } finally {
      if (mounted) setState(() => _isLoading = false);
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

}
