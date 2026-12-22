/// 스플래시가 끝난 뒤 처음 보여 줄 화면.
enum StartDestination { home, login, intro }

/// 로그인된 사용자는 소개를 본 적이 없어도(새 기기, 재설치 뒤 토큰 유지 등) 바로 홈으로 간다.
StartDestination startDestination({
  required bool isLoggedIn,
  required bool hasSeenIntro,
}) {
  if (isLoggedIn) return StartDestination.home;
  return hasSeenIntro ? StartDestination.login : StartDestination.intro;
}
