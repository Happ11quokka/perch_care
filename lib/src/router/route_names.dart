/// 앱의 라우트 이름 상수.
///
/// 새 화면의 이름과 경로는 여기 대신 `routes/`의 분야별 파일에 둔다.
class RouteNames {
  RouteNames._();

  static const String splash = 'splash';
  static const String onboarding = 'onboarding';
  static const String login = 'login';
  static const String signup = 'signup';
  // 탭 첫 화면
  static const String angbaksa = 'angbaksa';
  static const String records = 'records';
  static const String profile = 'profile';
  // 탭 안의 화면
  static const String weightDetail = 'weight-detail';
  static const String weightRecord = 'weight-record';
  static const String weightAddToday = 'weight-add-today';
  static const String weightAdd = 'weight-add';
  static const String petAdd = 'pet-add';
  static const String petProfileDetail = 'pet-profile-detail';
  static const String notification = 'notification';
  static const String wciIndex = 'wci-index';
  static const String bhiDetail = 'bhi-detail';
  static const String foodRecord = 'food-record';
  static const String emailLogin = 'email-login';
  static const String forgotPasswordMethod = 'forgot-password-method';
  static const String forgotPasswordCode = 'forgot-password-code';
  static const String forgotPasswordReset = 'forgot-password-reset';
  static const String profileSetup = 'profile-setup';
  static const String profileSetupComplete = 'profile-setup-complete';
  static const String termsDetail = 'terms-detail';
  static const String faq = 'faq';
  static const String termsDetailPublic = 'terms-detail-public';
  // 건강체크
  static const String healthCheck = 'health-check';
  static const String healthCheckCapture = 'health-check-capture';
  static const String healthCheckAnalyzing = 'health-check-analyzing';
  static const String healthCheckResult = 'health-check-result';
  static const String healthCheckHistory = 'health-check-history';
  static const String vetSummary = 'vet-summary';
  // 디자인 부품 견본 (디버그 빌드에만 등록)
  static const String componentGallery = 'component-gallery';
}
