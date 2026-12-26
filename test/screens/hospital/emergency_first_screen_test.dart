// 병원 찾기의 첫 화면. 급할 때 390×844에서 스크롤 없이 전화하고 나갈 수 있는지, 머리의
// 필터가 숨지 않는지 탭까지 포함한 실제 라우트로 확인한다.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/location_repository.dart';
import 'package:perch_care/src/router/app_router.dart';
import 'package:perch_care/src/router/route_helpers.dart';
import 'package:perch_care/src/router/route_paths.dart';
import 'package:perch_care/src/widgets/perch/perch.dart';

import '../layout/layout_harness.dart';

class _MockLocation extends Mock implements LocationRepository {}

void main() {
  const screen = Rect.fromLTRB(0, 44, 390, 824);
  late _MockLocation location;

  setUpAll(setUpLayoutTests);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    location = _MockLocation();
    when(() => location.isAllowed()).thenAnswer((_) async => false);
  });

  Future<void> open(
    WidgetTester tester,
    String language,
    String path, {
    double width = 390,
    double scale = 1,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = Size(width, 844)
      ..padding = const FakeViewPadding(top: 44, bottom: 20)
      ..viewPadding = const FakeViewPadding(top: 44, bottom: 20);
    addTearDown(tester.view.reset);
    final router = GoRouter(
      navigatorKey: rootNavigatorKey,
      routes: AppRouter.router.configuration.routes,
      initialLocation: path,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(layoutApp(
      router,
      language: language,
      scale: scale,
      container: layoutContainer(LayoutWorld(), [
        locationRepositoryProvider.overrideWithValue(location),
      ]),
    ));
    await layoutFrames(tester);
  }

  void expectOnScreen(WidgetTester tester, Finder finder) {
    final rect = tester.getRect(finder);
    expect(screen.expandToInclude(rect), screen, reason: '$rect');
    expect(finder.hitTestable(), findsOneWidget);
  }

  for (final language in ['ko', 'en', 'zh']) {
    final l10n = lookupAppLocalizations(Locale(language));
    final everywhere = l10n.hospital_regionChip(l10n.hospital_regionAll);
    final filters = [
      l10n.hospital_emergency,
      l10n.hospital_todayVisit,
      l10n.hospital_phoneConsult,
      l10n.hospital_nearMe,
      everywhere,
    ];

    testWidgets('$language: 필터는 옆으로 넘기는 한 줄이고, 병원 수와 받은 시각도 한 줄이다',
        (tester) async {
      await open(tester, language, '${RoutePaths.angbaksa}/hospitals');
      double middle(String text) => tester.getCenter(find.text(text)).dy;
      expect({for (final filter in filters) middle(filter)}, hasLength(1));
      expect(
        middle(l10n.hospital_sortName(3)),
        middle(l10n.hospital_listFrom(
          DateFormat.MMMd(language).add_jm().format(DateTime(2026, 12, 9, 9, 41)),
        )),
      );
      await tester.ensureVisible(find.text(everywhere));
      await layoutFrames(tester);
      expect(find.text(everywhere).hitTestable(), findsOneWidget);
    });

    for (final width in [320.0, 390.0]) {
      testWidgets('$language: 폭 ${width.toInt()}에서 켠 필터가 모두 화면에 남는다',
          (tester) async {
        await open(
          tester,
          language,
          '${RoutePaths.angbaksa}/hospitals',
          width: width,
        );
        await tester.ensureVisible(find.text(l10n.hospital_phoneConsult));
        await layoutFrames(tester);
        await tester.tap(find.text(l10n.hospital_phoneConsult));
        await layoutFrames(tester);
        await tester.ensureVisible(find.text(everywhere));
        await layoutFrames(tester);
        await tester.tap(find.text(everywhere));
        await layoutFrames(tester);
        final busan = l10n.hospital_region('busan');
        await tester.tap(find.text(l10n.hospital_regionCount(busan, '1')));
        await layoutFrames(tester);

        for (final on in [
          l10n.hospital_phoneConsult,
          l10n.hospital_regionChip(busan),
        ]) {
          final rect = tester.getRect(
            find.ancestor(of: find.text(on), matching: find.byType(PerchChip)),
          );
          expect(rect.left, greaterThanOrEqualTo(0), reason: on);
          expect(rect.right, lessThanOrEqualTo(width), reason: on);
        }
      });
    }

    testWidgets('$language: 큰 글씨에서는 필터를 넘기지 않아도 모두 보인다', (tester) async {
      await open(
        tester,
        language,
        '${RoutePaths.angbaksa}/hospitals',
        scale: 2,
      );
      for (final filter in filters) {
        expectOnScreen(tester, find.text(filter));
      }
    });

    testWidgets('$language: 위치 없이 연 응급 목록의 첫 화면에서 전화할 수 있다', (tester) async {
      await open(
        tester,
        language,
        '${RoutePaths.angbaksa}/hospitals?emergency=true',
      );
      final call = find.text(l10n.hospital_call).first;
      final locate = find.text(l10n.hospital_locationUse);
      expectOnScreen(tester, call);

      double top(Finder finder) => tester.getTopLeft(finder).dy;
      expect(
        top(find.text(l10n.hospital_emergencyNoneBody)),
        lessThan(top(locate)),
      );
      expect(top(locate), lessThan(top(call)));
      expect(find.text(l10n.hospital_visitSummary).hitTestable(), findsNothing);
      await tester.scrollUntilVisible(
        find.text(l10n.hospital_visitSummary),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(
        top(find.text(l10n.hospital_call).last),
        lessThan(top(find.text(l10n.hospital_visitSummary))),
      );
    });

    testWidgets('$language: 응급에서도 까닭을 알린 뒤에 위치를 묻고, 거부해도 전화가 첫 화면에 있다',
        (tester) async {
      when(() => location.current())
          .thenThrow(const LocationException(LocationProblem.blocked));
      await open(
        tester,
        language,
        '${RoutePaths.angbaksa}/hospitals?emergency=true',
      );
      expect(find.text(l10n.hospital_locationReason), findsNothing);
      await tester.tap(find.text(l10n.hospital_locationUse));
      await layoutFrames(tester);
      expect(find.text(l10n.hospital_locationReason), findsOneWidget);
      verifyNever(() => location.current());

      await tester.tap(find.text(l10n.hospital_locationUse).last);
      await layoutFrames(tester);
      verify(() => location.current()).called(1);
      expect(find.text(l10n.hospital_locationBlocked), findsOneWidget);
      expectOnScreen(tester, find.text(l10n.hospital_call).first);

      final seoul = l10n.hospital_region('seoul');
      await tester.tap(find.text(l10n.hospital_regionPick));
      await layoutFrames(tester);
      await tester.tap(find.text(l10n.hospital_regionCount(seoul, '1')));
      await layoutFrames(tester);
      expect(find.text(l10n.hospital_regionTitle), findsNothing);
      expect(find.text(l10n.hospital_regionChip(seoul)), findsOneWidget);
      expectOnScreen(tester, find.text(l10n.hospital_call).first);
    });

    testWidgets('$language: 위급 안내의 병원 찾기와 닫기가 바로 보이고, 내려도 닫기가 남는다',
        (tester) async {
      await open(tester, language, RoutePaths.angbaksa);
      await tester.tap(find.text(l10n.emergency_button));
      await layoutFrames(tester);
      final close = find.text(l10n.common_close);
      expectOnScreen(tester, find.text(l10n.angbaksa_findHospital));
      expectOnScreen(tester, close);

      final before = tester.getRect(close);
      final last = find.text(l10n.emergency_onTheWay.split('\n').last);
      await tester.ensureVisible(last);
      await layoutFrames(tester);
      expect(last.hitTestable(), findsOneWidget);
      expect(tester.getRect(close), before);

      await tester.tap(close);
      await layoutFrames(tester);
      expect(find.text(l10n.emergency_title), findsNothing);
    });
  }
}
