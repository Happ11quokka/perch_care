// 320×568에 글자가 두 배일 때, 넘기지 않아도 보여야 하는 것이 첫 화면에 있는지 본다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/router/app_router.dart';
import 'package:perch_care/src/router/route_helpers.dart';
import 'package:perch_care/src/router/route_paths.dart';
import 'package:perch_care/src/widgets/perch/perch.dart';

import 'layout_harness.dart';

void main() {
  const screen = Rect.fromLTRB(0, 20, 320, 568);

  setUpAll(setUpLayoutTests);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> open(
    WidgetTester tester,
    String language,
    String path, {
    LayoutWorld? world,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(320, 568)
      ..padding = const FakeViewPadding(top: 20)
      ..viewPadding = const FakeViewPadding(top: 20);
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
      scale: 2,
      container: layoutContainer(world ?? LayoutWorld()),
    ));
    await layoutFrames(tester);
  }

  /// 화면과, 넘기는 곳 안이면 그 보이는 자리 안에 다 들어온다.
  void expectWholly(WidgetTester tester, Finder finder) {
    final rect = tester.getRect(finder);
    final around = find.ancestor(of: finder, matching: find.byType(Scrollable));
    var visible = screen;
    for (final scrollable in around.evaluate()) {
      visible = visible.intersect(
        tester.getRect(find.byElementPredicate((e) => e == scrollable)),
      );
    }
    expect(visible.expandToInclude(rect), visible, reason: '$rect');
  }

  for (final language in ['ko', 'en', 'zh']) {
    final l10n = lookupAppLocalizations(Locale(language));

    testWidgets('$language: 잠긴 캘린더의 체중 재기 버튼', (tester) async {
      await open(tester, language, RoutePaths.records);
      await tester.tap(find.text(l10n.calendar_title).last);
      await layoutFrames(tester);
      expectWholly(
        tester,
        find.ancestor(
          of: find.text(l10n.calendar_weigh),
          matching: find.byType(PerchButton),
        ),
      );
    });

    testWidgets('$language: 두 마리의 방문 요약과 공유 버튼', (tester) async {
      final world = LayoutWorld();
      world.pets.add(layoutPet.copyWith(id: 'layout-pet-2'));
      await open(tester, language, RoutePaths.vetSummary, world: world);
      expect(tester.takeException(), isNull);
      expectWholly(
        tester,
        find.ancestor(
          of: find.text(l10n.report_vetShareButton),
          matching: find.byType(PerchButton),
        ),
      );
      expectWholly(
        tester,
        find.text(l10n.visitSummary_period(
          language == 'ko' ? '12월 9일' : language == 'en' ? 'Dec 9' : '12月9日',
        )),
      );
      // 무엇이 보이는지는 요약의 끝에 있다.
      await tester.drag(find.byType(ListView), const Offset(0, -5000));
      await layoutFrames(tester);
      expect(
        tester.getBottomLeft(find.text(l10n.visitSummary_shareNotice)).dy,
        lessThan(tester.getTopLeft(find.byType(PerchButton).last).dy),
      );
    });

    testWidgets('$language: 성분표 촬영의 안내', (tester) async {
      await open(tester, language, '${RoutePaths.records}/food/new');
      await tester.ensureVisible(find.text(l10n.foodLabel_take));
      await layoutFrames(tester);
      await tester.tap(find.text(l10n.foodLabel_take));
      await layoutFrames(tester);
      expectWholly(tester, find.text(l10n.foodLabel_frameGuide));
    });

    testWidgets('$language: 친구 코드의 앞부분', (tester) async {
      await open(tester, language, '${RoutePaths.profile}/friends/find');
      for (final code in ['PERCH-4M9A', 'PERCH-MWMW']) {
        await tester.enterText(find.byType(EditableText).first, code);
        await layoutFrames(tester);
        final scroll = tester.state<ScrollableState>(find.descendant(
          of: find.byType(EditableText).first,
          matching: find.byType(Scrollable),
        ));
        expect(scroll.position.maxScrollExtent, 0, reason: code);
      }
    });
  }
}
