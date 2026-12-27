// 어두운 촬영 화면을 지나 밝은 화면으로 돌아오면 시계와 배터리가 다시 어두워져야 한다.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/main.dart';
import 'package:perch_care/src/router/app_router.dart';
import 'package:perch_care/src/router/route_helpers.dart';
import 'package:perch_care/src/router/route_paths.dart';
import 'package:perch_care/src/widgets/photo_steps.dart';

void main() {
  testWidgets('촬영 화면에서만 밝다', (tester) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    AppRouter.router.go(RoutePaths.componentGallery);
    await tester.pumpWidget(const ProviderScope(child: MyApp()));
    await tester.pump();
    Brightness? icons() => SystemChrome.latestStyle?.statusBarIconBrightness;
    expect(icons(), Brightness.dark);

    final navigator = rootNavigatorKey.currentState!;
    navigator.push(
      PageRouteBuilder<void>(
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (_, _, _) => PhotoCaptureView(
          title: '사진',
          guide: '안내',
          badge: '알약',
          accessDenied: false,
          pickFailed: false,
          onPick: (_) {},
          onClose: () {},
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(icons(), Brightness.light);

    navigator.pop();
    await tester.pump();
    await tester.pump();
    expect(icons(), Brightness.dark);
    await tester.pumpWidget(const SizedBox());
  });
}
