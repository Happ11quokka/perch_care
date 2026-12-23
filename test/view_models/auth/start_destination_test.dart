import 'package:flutter_test/flutter_test.dart';

import 'package:perch_care/src/models/first_use.dart';
import 'package:perch_care/src/view_models/auth/start_destination.dart';

void main() {
  test('로그인된 사용자는 소개를 본 적이 없어도 홈으로 간다', () {
    for (final seen in [true, false]) {
      expect(
        startDestination(isLoggedIn: true, hasSeenIntro: seen),
        StartDestination.home,
      );
    }
  });

  test('로그인 전에는 소개를 한 번만 보여 준다', () {
    expect(
      startDestination(isLoggedIn: false, hasSeenIntro: false),
      StartDestination.intro,
    );
    expect(
      startDestination(isLoggedIn: false, hasSeenIntro: true),
      StartDestination.login,
    );
  });

  test('첫 사용 흐름은 남은 단계에서 이어지고, 새가 있으면 등록 전으로 가지 않는다', () {
    StartDestination go(FirstUseStep step, {bool hasBird = false}) =>
        startDestination(
          isLoggedIn: true,
          firstUseStep: step,
          hasBird: hasBird,
        );
    for (final step in [
      FirstUseStep.terms,
      FirstUseStep.nickname,
      FirstUseStep.bird,
    ]) {
      expect(go(step), StartDestination.firstUse);
      expect(go(step, hasBird: true), StartDestination.records);
    }
    for (final hasBird in [true, false]) {
      expect(go(FirstUseStep.reagree, hasBird: hasBird), StartDestination.reagree);
    }
    expect(go(FirstUseStep.weight), StartDestination.records);
    expect(go(FirstUseStep.reminder), StartDestination.records);
  });
}
