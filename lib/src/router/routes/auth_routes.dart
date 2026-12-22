import 'package:go_router/go_router.dart';

import '../../data/terms_content.dart';
import '../../screens/forgot_password/forgot_password_code_screen.dart';
import '../../screens/forgot_password/forgot_password_method_screen.dart';
import '../../screens/forgot_password/forgot_password_reset_screen.dart';
import '../../screens/login/email_login_screen.dart';
import '../../screens/login/login_screen.dart';
import '../../screens/onboarding/onboarding_screen.dart';
import '../../screens/signup/signup_screen.dart';
import '../../screens/terms/terms_detail_screen.dart';
import '../route_helpers.dart';
import '../route_names.dart';
import '../route_paths.dart';

/// 인증 없이 접근 가능한 경로 목록. 로그인 전 화면을 더하면 여기에도 넣는다
const publicPaths = {
  RoutePaths.splash,
  RoutePaths.onboarding,
  RoutePaths.login,
  RoutePaths.signup,
  RoutePaths.emailLogin,
  RoutePaths.forgotPasswordMethod,
  RoutePaths.forgotPasswordCode,
  RoutePaths.forgotPasswordReset,
  RoutePaths.termsDetailPublic,
};

/// 로그인 전 화면. 탭 바깥이라 하단 탭바가 없다.
final List<RouteBase> authRoutes = [
  GoRoute(
    path: RoutePaths.onboarding,
    name: RouteNames.onboarding,
    // 스플래시 브랜드 연출이 온보딩으로 자연스럽게 디졸브되도록 페이드 전환
    pageBuilder: (context, state) =>
        fadePage(context, state, const OnboardingScreen()),
  ),
  GoRoute(
    path: RoutePaths.login,
    name: RouteNames.login,
    // 스플래시 → 로그인 하드컷 대신 페이드 디졸브
    pageBuilder: (context, state) =>
        fadePage(context, state, const LoginScreen()),
  ),
  GoRoute(
    path: RoutePaths.signup,
    name: RouteNames.signup,
    builder: (context, state) => const SignupScreen(),
  ),
  GoRoute(
    path: RoutePaths.emailLogin,
    name: RouteNames.emailLogin,
    builder: (context, state) => const EmailLoginScreen(),
  ),
  GoRoute(
    path: RoutePaths.forgotPasswordMethod,
    name: RouteNames.forgotPasswordMethod,
    builder: (context, state) => const ForgotPasswordMethodScreen(),
  ),
  GoRoute(
    path: RoutePaths.forgotPasswordCode,
    name: RouteNames.forgotPasswordCode,
    builder: (context, state) {
      final extra = state.extra;
      final map = extra is Map<String, dynamic> ? extra : null;
      return ForgotPasswordCodeScreen(
        method: map?['method'] ?? 'phone',
        destination: map?['destination'] ?? '',
      );
    },
  ),
  GoRoute(
    path: RoutePaths.forgotPasswordReset,
    name: RouteNames.forgotPasswordReset,
    builder: (context, state) {
      final extra = state.extra;
      final map = extra is Map<String, dynamic> ? extra : null;
      return ForgotPasswordResetScreen(
        identifier: map?['identifier'] ?? '',
        code: map?['code'] ?? '',
        method: map?['method'] ?? 'email',
      );
    },
  ),
  GoRoute(
    path: RoutePaths.termsDetailPublic,
    name: RouteNames.termsDetailPublic,
    builder: (context, state) {
      final termsType = state.extra is TermsType
          ? state.extra as TermsType
          : TermsType.termsOfService;
      return TermsDetailScreen(termsType: termsType);
    },
  ),
];
