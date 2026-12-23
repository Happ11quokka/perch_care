// 화면 읽기로 새의 상태, 다이얼, 오늘 단계, 답과 오류를 알 수 있는지 확인한다.
// 이름이 없거나 작은 버튼은 이 폴더의 다른 두 검사가 모든 화면에서 찾는다.
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/models/weight_record.dart';
import 'package:perch_care/src/router/app_router.dart';
import 'package:perch_care/src/router/route_helpers.dart';
import 'package:perch_care/src/router/route_paths.dart';

import '../../support/fake_consultations.dart';
import 'layout_harness.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('ko'));

  setUpAll(setUpLayoutTests);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> open(WidgetTester tester, String path, LayoutWorld world) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 1600);
    addTearDown(tester.view.reset);
    final router = GoRouter(
      navigatorKey: rootNavigatorKey,
      routes: AppRouter.router.configuration.routes,
      initialLocation: path,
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

  /// 화면 읽기가 차례로 읽는 이름.
  List<String> spoken(WidgetTester tester) => [
        for (final node in tester.semantics.simulatedAccessibilityTraversal())
          node.getSemanticsData().label,
      ];

  Future<void> finish(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 10));
  }

  testWidgets('새를 고르면 오늘 상태를 새로 읽고, 잠긴 캘린더는 잠겼다고 읽는다', (tester) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final world = LayoutWorld();
    await open(tester, RoutePaths.records, world);
    expect(
      tester.getSemantics(find.text(l10n.records_weightNone)),
      isSemantics(isButton: true, isLiveRegion: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.text('Bird layout-pet').first),
      isSemantics(isButton: true, isSelected: true),
    );
    expect(
      find.bySemanticsLabel(RegExp('^${l10n.calendar_title}\\n${l10n.calendar_locked}\$')),
      findsOneWidget,
    );
    await finish(tester);

    world.weights.add(WeightRecord(
      id: 'w',
      petId: layoutPet.id,
      date: today,
      weight: 38.6,
      createdAt: today,
    ));
    await open(tester, RoutePaths.records, world);
    expect(find.bySemanticsLabel(RegExp(l10n.calendar_locked)), findsNothing);
    await finish(tester);
  });

  testWidgets('체중 다이얼을 화면 읽기의 올리기와 내리기로 맞춘다', (tester) async {
    await open(tester, RoutePaths.records, LayoutWorld());
    await tester.tap(find.text(l10n.records_recordWeight));
    await layoutFrames(tester);
    final dial = find.semantics.byLabel(l10n.a11y_weightDial);
    expect(dial, isSemantics(isSlider: true, value: '50.0g'));

    tester.semantics.performAction(dial, SemanticsAction.increase);
    await tester.pump();
    expect(dial, isSemantics(value: '50.1g', increasedValue: '50.2g'));
    tester.semantics.performAction(dial, SemanticsAction.decrease);
    tester.semantics.performAction(dial, SemanticsAction.decrease);
    await tester.pump();
    expect(dial, isSemantics(value: '49.9g'));

    // 숫자로 쓸 때도 무엇을 쓰는지 읽는다.
    await tester.tap(find.text('49.9'));
    await layoutFrames(tester);
    expect(
      tester.getSemantics(find.byType(EditableText)),
      isSemantics(isTextField: true, label: l10n.dayDetail_weight),
    );
    await finish(tester);
  });

  testWidgets('받은 친구 요청은 제목 다음에 누구의 요청인지, 그다음에 답을 읽는다', (tester) async {
    await open(tester, RoutePaths.profile, LayoutWorld());
    final read = spoken(tester);
    int at(String text) => read.indexWhere((label) => label.startsWith(text));
    final order = [
      at(l10n.friend_requests),
      at(l10n.friend_requestReceived('Mina')),
      at(l10n.friend_accept),
      at(l10n.friend_decline),
    ];
    expect(order, isNot(contains(-1)));
    expect(order, [...order]..sort());
    await finish(tester);
  });

  testWidgets('친구의 연속 기록은 숫자만 읽지 않는다', (tester) async {
    await open(tester, RoutePaths.profile, LayoutWorld());
    expect(
      find.bySemanticsLabel(RegExp('${l10n.friend_streak} ${l10n.friend_days(128)}')),
      findsOneWidget,
    );
    await finish(tester);
  });

  testWidgets('질문하는 칸은 글을 쓴 뒤에도 이름이 있고, 기다리는 중과 답을 알린다',
      (tester) async {
    final world = LayoutWorld();
    world.consultations.answer = (id, text) async {
      await Future<void>.delayed(const Duration(seconds: 1));
      return answeredJson(
        conversationJson('new', {layoutPet.id: layoutPet.name}),
        questionJson(id, text),
        answerJson('answer', text: '따뜻하게 해 주세요'),
      );
    };
    await open(
      tester,
      '${RoutePaths.angbaksa}/chat?bird=${layoutPet.id}',
      world,
    );
    await tester.enterText(find.byType(TextField), '재채기를 해요');
    await layoutFrames(tester);
    expect(
      tester.getSemantics(find.byType(EditableText)),
      isSemantics(
        isTextField: true,
        label: l10n.a11y_questionField,
        value: '재채기를 해요',
      ),
    );

    tester.takeAnnouncements();
    await tester.tap(find.bySemanticsLabel(l10n.a11y_sendMessage));
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      tester.getSemantics(find.text(l10n.chatbot_preparingAnswer)),
      isSemantics(isLiveRegion: true),
    );
    await layoutFrames(tester, 15);
    expect(tester.takeAnnouncements(), isNotEmpty);
    await finish(tester);
  });

  testWidgets('첫 화면, 답, 사진 결과, 방문 요약은 AI가 만들었다고 읽는다', (tester) async {
    /// AI라는 말이 든 이름. 화면 끝까지 내려가며 읽는다.
    Future<List<String>> aboutAi(String path, [LayoutWorld? world]) async {
      await open(tester, path, world ?? LayoutWorld());
      final scroll = find.byType(Scrollable);
      if (scroll.evaluate().isNotEmpty) {
        await tester.drag(scroll.first, const Offset(0, -2000), warnIfMissed: false);
        await layoutFrames(tester);
      }
      return [
        for (final label in spoken(tester))
          if (label.contains('AI')) label,
      ];
    }

    expect(
      await aboutAi(RoutePaths.angbaksa),
      contains(contains(l10n.angbaksa_aiNotice)),
    );
    await finish(tester);

    // 질문을 다 써도 남는다.
    expect(
      await aboutAi(RoutePaths.angbaksa, LayoutWorld(questionsLeft: 0)),
      contains(contains(l10n.angbaksa_aiNotice)),
    );
    await finish(tester);

    final world = LayoutWorld();
    world.consultations.stored.add(
      conversationJson('two', {layoutPet.id: layoutPet.name}, messages: [
        questionJson('q1', '첫 질문', photo: photoJson('p', birdId: layoutPet.id)),
        answerJson('a1', text: '따뜻하게 해 주세요'),
        questionJson('q2', '다음 질문'),
        answerJson('a2', text: '물을 바꿔 주세요'),
      ]),
    );
    final conversation =
        await aboutAi('${RoutePaths.angbaksa}/chat?conversation=two', world);
    // 답마다, 그리고 붙인 사진 결과에.
    expect(
      conversation.where((label) => label.contains(l10n.angbaksa_aiAnswer)),
      hasLength(2),
    );
    expect(
      conversation,
      contains(contains(l10n.photo_checkedAs('droppings'))),
    );
    await finish(tester);

    await open(
      tester,
      '${RoutePaths.records}/photo-check?petId=layout-pet',
      LayoutWorld(),
    );
    await tester.tap(find.bySemanticsLabel(l10n.photo_shutter));
    await layoutFrames(tester);
    expect(spoken(tester), contains(contains(l10n.photo_disclaimer)));
    expect(l10n.photo_disclaimer, contains('AI'));
    await finish(tester);

    for (final path in [
      '${RoutePaths.profile}/bird/layout-pet/photos?open=check-1',
      '${RoutePaths.records}/vet-summary?petId=layout-pet',
    ]) {
      expect(
        await aboutAi(path),
        contains(contains(l10n.photo_disclaimer)),
        reason: path,
      );
      await finish(tester);
    }
  });

  test('AI가 만들었다는 말은 세 언어에 모두 있다', () {
    for (final language in ['ko', 'en', 'zh']) {
      final l10n = lookupAppLocalizations(Locale(language));
      for (final text in [
        l10n.angbaksa_aiNotice,
        l10n.angbaksa_aiAnswer,
        l10n.photo_checkedAs('eye'),
        l10n.photo_disclaimer,
      ]) {
        expect(text, contains('AI'), reason: language);
      }
    }
  });

  testWidgets('새로 나타난 입력 오류를 읽는다', (tester) async {
    await open(tester, '${RoutePaths.records}/food/new/manual', LayoutWorld());
    tester.takeAnnouncements();
    await tester.tap(find.text(l10n.common_save));
    await layoutFrames(tester);
    expect(
      tester.takeAnnouncements().map((a) => a.message),
      contains(l10n.foodForm_nameRequired),
    );
    await finish(tester);
  });
}
