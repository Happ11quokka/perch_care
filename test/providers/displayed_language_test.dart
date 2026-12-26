import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:perch_care/src/providers/locale_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 서버가 만드는 글(진료용 요약, 내보내기, 알림)도 이 언어로 받는다.
void main() {
  testWidgets('고르지 않았으면 기기 언어, 지원하지 않는 언어면 한국어다', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final device = tester.binding.platformDispatcher;
    addTearDown(device.clearLocaleTestValue);

    for (final (locale, shown) in [
      (const Locale('ja', 'JP'), 'ko'),
      (const Locale('en', 'GB'), 'en'),
      (const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'), 'zh'),
    ]) {
      device.localeTestValue = locale;
      expect(LocaleProvider.instance.displayedLanguageCode, shown);
    }
  });
}
