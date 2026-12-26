import '../../models/first_use.dart';

/// 스플래시나 로그인이 끝난 뒤 처음 보여 줄 화면. home은 시작 탭이다.
enum StartDestination { home, firstUse, reagree, records, login, intro }

/// 로그인된 사용자는 소개를 본 적이 없어도(새 기기, 재설치 뒤 토큰 유지 등) 다시 보지 않는다.
///
/// 첫 사용 흐름이 남았으면 이어서 한다. 새를 등록한 뒤의 단계는 기록 탭에서 한다.
/// [hasBird]는 기기가 아는 새가 있는지다. 새가 있으면 등록 전 단계로 보내지 않는다.
/// 바뀐 약관에 다시 동의하는 일은 새가 있어도 먼저 한다.
StartDestination startDestination({
  required bool isLoggedIn,
  bool hasSeenIntro = false,
  FirstUseStep? firstUseStep,
  bool hasBird = false,
}) {
  if (!isLoggedIn) {
    return hasSeenIntro ? StartDestination.login : StartDestination.intro;
  }
  if (firstUseStep == null) return StartDestination.home;
  if (firstUseStep == FirstUseStep.reagree) return StartDestination.reagree;
  return firstUseStep.isBeforeBird && !hasBird
      ? StartDestination.firstUse
      : StartDestination.records;
}
