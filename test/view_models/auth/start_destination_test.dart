import 'package:flutter_test/flutter_test.dart';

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
}
