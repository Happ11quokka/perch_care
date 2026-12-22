/// 앱의 라우트 경로 상수
class RoutePaths {
  RoutePaths._();

  // 인증 관련 (Shell 바깥)
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String emailLogin = '/email-login';
  static const String forgotPasswordMethod = '/forgot-password/method';
  static const String forgotPasswordCode = '/forgot-password/code';
  static const String forgotPasswordReset = '/forgot-password/reset';
  static const String termsDetailPublic = '/terms/detail';

  // 탭 첫 화면
  static const String angbaksa = '/angbaksa';
  static const String records = '/records';
  static const String profile = '/profile';

  // 앵박사 탭 하위 경로 (가입 직후 설정은 시작 탭 아래에 둔다)
  static const String petAdd = '/angbaksa/pet/add';
  static const String profileSetup = '/angbaksa/profile/setup';
  static const String profileSetupComplete = '/angbaksa/profile/setup/complete';

  // 기록 탭 하위 경로
  static const String notification = '/records/notification';
  static const String foodRecord = '/records/food/record';
  static const String wciIndex = '/records/wci/index';
  static const String bhiDetail = '/records/bhi/detail';
  static const String weightDetail = '/records/weight-detail';
  static const String weightRecord = '/records/weight-detail/record';
  static const String weightAddToday = '/records/weight-detail/add/today';
  static const String weightAdd = '/records/weight-detail/add/:date';
  static const String healthCheck = '/records/health-check';
  static const String healthCheckCapture = '/records/health-check/capture';
  static const String healthCheckAnalyzing = '/records/health-check/analyzing';
  static const String healthCheckResult = '/records/health-check/result';
  static const String healthCheckHistory = '/records/health-check/history';
  static const String vetSummary = '/records/health-check/vet-summary';

  // 프로필 탭 하위 경로
  static const String petProfileDetail = '/profile/pet/detail';
  static const String termsDetail = '/profile/terms/detail';
  static const String faq = '/profile/faq';

  // 디자인 부품 견본 (디버그 빌드에만 등록)
  static const String componentGallery = '/debug/components';
}
