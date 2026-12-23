import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../data/terms_content.dart';
import '../../screens/forgot_password/forgot_password_reset_screen.dart';
import '../../screens/login/email_login_screen.dart';
import '../../screens/login/email_password_screen.dart';
import '../../screens/login/login_screen.dart';
import '../../screens/onboarding/onboarding_screen.dart';
import '../../screens/signup/signup_code_screen.dart';
import '../../screens/signup/signup_screen.dart';
import '../../screens/terms/terms_detail_screen.dart';
import '../route_helpers.dart';
import '../route_names.dart';
import '../route_paths.dart';
import 'hospital_routes.dart';

/// 가입할 이메일로 받은 코드 확인. `extra`로 [SignupDraft]를 받는다.
const signupCodePath = '/signup/code';

/// 인증 없이 접근 가능한 경로 목록. 로그인 전 화면을 더하면 여기에도 넣는다
const publicPaths = {
  RoutePaths.splash,
  RoutePaths.onboarding,
  RoutePaths.login,
  RoutePaths.signup,
  signupCodePath,
  RoutePaths.emailLogin,
  RoutePaths.emailPassword,
  RoutePaths.forgotPasswordReset,
  RoutePaths.termsDetailPublic,
};

/// 로그인하지 않았어도 열 수 있는 위치인지. 병원 찾기는 로그인이 풀려도 휴대폰에 있는
/// 목록으로 볼 수 있어야 한다.
bool isPublicPath(String path) =>
    publicPaths.contains(path) ||
    path == hospitalSearchPath ||
    path.startsWith('$hospitalSearchPath/');

/// 이메일을 `extra`로 받는 화면. 앱이 다시 시작돼 값이 없으면 이메일부터 받는다.
Widget _withEmail(GoRouterState state, Widget Function(String email) build) {
  final email = state.extra;
  return email is String && email.isNotEmpty
      ? build(email)
      : const EmailLoginScreen();
}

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
    builder: (context, state) =>
        _withEmail(state, (email) => SignupScreen(email: email)),
  ),
  GoRoute(
    path: signupCodePath,
    builder: (context, state) {
      final draft = state.extra;
      return draft is SignupDraft
          ? SignupCodeScreen(draft: draft)
          : const EmailLoginScreen();
    },
  ),
  GoRoute(
    path: RoutePaths.emailLogin,
    name: RouteNames.emailLogin,
    builder: (context, state) => const EmailLoginScreen(),
  ),
  GoRoute(
    path: RoutePaths.emailPassword,
    name: RouteNames.emailPassword,
    builder: (context, state) =>
        _withEmail(state, (email) => EmailPasswordScreen(email: email)),
  ),
  GoRoute(
    path: RoutePaths.forgotPasswordReset,
    name: RouteNames.forgotPasswordReset,
    builder: (context, state) => _withEmail(
      state,
      (email) => ForgotPasswordResetScreen(email: email),
    ),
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
