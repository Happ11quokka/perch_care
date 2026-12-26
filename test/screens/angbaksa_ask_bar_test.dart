// 질문을 쓰는 줄: 두 마리를 골라도 한 줄이고, 글이 없으면 보낼 수 없다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/screens/angbaksa/ask_bar.dart';

import 'layout/layout_harness.dart';

void main() {
  setUpAll(setUpLayoutTests);

  late TextEditingController input;
  late int sent;

  Future<void> open(WidgetTester tester, String Function(AppLocalizations) hint,
      {double bottomInset = 0}) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844)
      ..padding = FakeViewPadding(bottom: bottomInset);
    addTearDown(tester.view.reset);
    input = TextEditingController();
    addTearDown(input.dispose);
    sent = 0;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: AskBar(
                controller: input,
                hint: hint(AppLocalizations.of(context)),
                onSend: () => sent++,
                onPhoto: () {},
              ),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(layoutApp(
      router,
      language: 'ko',
      scale: 1,
      container: layoutContainer(LayoutWorld()),
    ));
    await tester.pump();
  }

  testWidgets('두 마리를 골라도 입력 안내가 한 줄이라 칸이 커지지 않는다', (tester) async {
    await open(tester, (l10n) => l10n.angbaksa_inputHint('콩이'));
    final one = tester.getSize(find.byType(TextField)).height;
    await tester.pumpWidget(const SizedBox.shrink());

    await open(tester, (l10n) => l10n.angbaksa_inputHint('콩이 · 보리'));
    expect(tester.getSize(find.byType(TextField)).height, one);
  });

  testWidgets('글이 없으면 보낼 수 없다고 알리고, 쓰면 보낸다', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester, (l10n) => l10n.angbaksa_inputHintNoBird);
    final send = find.bySemanticsLabel('메시지 보내기');
    expect(tester.getSize(send), const Size.square(44));
    expect(tester.getSemantics(send),
        isSemantics(hasEnabledState: true, isEnabled: false));
    await tester.tap(send);
    expect(sent, 0);

    await tester.enterText(find.byType(TextField), '  ');
    await tester.pump();
    await tester.tap(send);
    expect(sent, 0);

    await tester.enterText(find.byType(TextField), '재채기를 해요');
    await tester.pump();
    expect(tester.getSemantics(send),
        isSemantics(hasEnabledState: true, isEnabled: true));
    await tester.tap(send);
    expect(sent, 1);
    semantics.dispose();
  });

  testWidgets('흰 바탕은 화면 아래 끝까지, 버튼은 홈 표시줄 위에 있다', (tester) async {
    await open(tester, (l10n) => l10n.angbaksa_inputHintNoBird,
        bottomInset: 34);
    expect(tester.getBottomLeft(find.byType(AskBar)).dy, 844);
    expect(
      tester.getBottomLeft(find.bySemanticsLabel('메시지 보내기')).dy,
      lessThanOrEqualTo(844 - 34),
    );
  });
}
