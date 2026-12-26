// 지난 대화 목록은 탭바와 함께, 대화는 탭바를 덮고 열린다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/router/app_router.dart';
import 'package:perch_care/src/router/route_helpers.dart';
import 'package:perch_care/src/router/route_paths.dart';
import 'package:perch_care/src/screens/angbaksa/ask_bar.dart';
import 'package:perch_care/src/screens/angbaksa/conversation_screen.dart';
import 'package:perch_care/src/screens/angbaksa/past_conversations_screen.dart';
import 'package:perch_care/src/widgets/perch/perch_tab_bar.dart';

import '../screens/layout/layout_harness.dart';
import '../support/fake_consultations.dart';

void main() {
  setUpAll(setUpLayoutTests);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  late LayoutWorld world;

  Future<void> start(WidgetTester tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844)
      ..padding = const FakeViewPadding(top: 44, bottom: 34)
      ..viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    addTearDown(tester.view.reset);
    world = LayoutWorld();
    world.consultations.stored
      ..clear()
      ..add(conversationJson(
        'c',
        {layoutPet.id: '콩이'},
        title: '재채기를 해요',
        messages: [questionJson('q', '재채기를 해요'), answerJson('r')],
      ));
    final router = GoRouter(
      navigatorKey: rootNavigatorKey,
      routes: AppRouter.router.configuration.routes,
      initialLocation: RoutePaths.angbaksa,
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(layoutApp(
      router,
      language: 'ko',
      scale: 1,
      container: layoutContainer(world),
    ));
    await layoutFrames(tester);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await layoutFrames(tester);
  }

  Future<void> tapTab(WidgetTester tester, String label) => tap(
        tester,
        find.descendant(
          of: find.byType(PerchTabBar),
          matching: find.text(label),
        ),
      );

  final tabBar = find.byType(PerchTabBar).hitTestable();
  final list = find.byType(PastConversationsScreen).hitTestable();
  final chat = find.byType(ConversationScreen).hitTestable();

  testWidgets('목록에는 탭바가 있고, 대화를 열었다가 뒤로 가면 목록이다', (tester) async {
    await start(tester);
    await tap(tester, find.byTooltip('지난 대화'));
    expect(list, findsOneWidget);
    expect(tabBar, findsOneWidget);

    await tap(tester, find.text('재채기를 해요'));
    expect(chat, findsOneWidget);
    expect(tabBar, findsNothing);

    await tap(tester, find.byTooltip('뒤로 가기').hitTestable());
    expect(chat, findsNothing);
    expect(list, findsOneWidget);
    expect(tabBar, findsOneWidget);

    // 대화의 지난 대화 버튼도 같은 목록으로 간다. 거기서 뒤로 가면 첫 화면이다.
    await tap(tester, find.text('재채기를 해요'));
    await tap(tester, find.byTooltip('지난 대화').hitTestable());
    expect(list, findsOneWidget);
    expect(tabBar, findsOneWidget);
    await tap(tester, find.byTooltip('뒤로 가기').hitTestable());
    expect(list, findsNothing);
    expect(tabBar, findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('목록에서 다른 탭에 다녀오면 그사이의 대화도 보인다', (tester) async {
    await start(tester);
    await tap(tester, find.byTooltip('지난 대화'));
    await tapTab(tester, '프로필');
    expect(list, findsNothing);

    world.consultations.stored.add(
      conversationJson('d', {layoutPet.id: '콩이'}, title: '깃털이 빠져요'),
    );
    await tapTab(tester, '앵박사');
    expect(list, findsOneWidget);
    expect(find.text('깃털이 빠져요'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('대화 입력창은 화면 아래 끝까지 이어지고, 키보드가 열리면 그 위에 있다',
      (tester) async {
    await start(tester);
    await tap(tester, find.byTooltip('지난 대화'));
    await tap(tester, find.text('재채기를 해요'));
    final bar = find.byType(AskBar).hitTestable();
    final send = find.bySemanticsLabel('메시지 보내기').hitTestable();
    expect(tester.getBottomLeft(bar).dy, 844);
    expect(tester.getBottomLeft(send).dy, lessThanOrEqualTo(844 - 34));

    tester.view
      ..viewInsets = const FakeViewPadding(bottom: 300)
      ..padding = const FakeViewPadding(top: 44);
    await layoutFrames(tester);
    expect(tester.getBottomLeft(bar).dy, 844 - 300);
    expect(tester.getBottomLeft(send).dy, greaterThan(844 - 300 - 20));
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 1));
  });
}
