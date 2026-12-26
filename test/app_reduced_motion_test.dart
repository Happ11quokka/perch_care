// iPhone은 "동작 줄이기"를 reduceMotion으로만 알린다. 앱 전체에서 움직임이 줄어야 한다.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/main.dart';
import 'package:perch_care/src/router/app_router.dart';
import 'package:perch_care/src/router/route_helpers.dart';
import 'package:perch_care/src/router/route_paths.dart';
import 'package:perch_care/src/theme/durations.dart';

void main() {
  testWidgets('켜고 끄는 대로 바로 따른다', (tester) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    AppRouter.router.go(RoutePaths.componentGallery);
    await tester.pumpWidget(const ProviderScope(child: MyApp()));
    await tester.pump();

    const normal = Duration(milliseconds: 300);
    Duration used() => AppDurations.of(rootNavigatorKey.currentContext!, normal);
    expect(used(), normal);

    final dispatcher = tester.platformDispatcher;
    addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
    dispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    await tester.pump();
    expect(used(), Duration.zero);

    dispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures();
    await tester.pump();
    expect(used(), normal);
    await tester.pumpWidget(const SizedBox());
  });
}
