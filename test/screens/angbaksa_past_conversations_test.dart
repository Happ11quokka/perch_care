// 지난 대화 화면: 목록에서 골라 열고, 이어서 묻고, 지운다.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/providers/today_provider.dart';
import 'package:perch_care/src/repositories/ai_quota_repository.dart';
import 'package:perch_care/src/router/chat_navigation.dart';
import 'package:perch_care/src/router/route_helpers.dart';
import 'package:perch_care/src/router/routes/chat_routes.dart';
import 'package:perch_care/src/screens/angbaksa/ask_bar.dart';
import 'package:perch_care/src/view_models/angbaksa/consult_birds_view_model.dart';
import 'package:perch_care/src/view_models/angbaksa/conversation_view_model.dart';
import 'package:perch_care/src/view_models/pet/pet_list_view_model.dart';
import 'package:perch_care/src/widgets/perch/perch.dart';

import '../support/fake_consultations.dart';

class _Quota extends Mock implements AiQuotaRepository {}

class _ConsultBirds extends ConsultBirdsViewModel {
  @override
  ConsultBirds build() => const ConsultBirds();
}

class _Birds extends PetListViewModel {
  @override
  Future<List<Pet>> build() async => [];
}

void main() {
  late FakeConsultations server;

  setUp(() => server = FakeConsultations());

  Future<void> open(WidgetTester tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final quota = _Quota();
    when(quota.fetch).thenThrow(Exception('offline'));
    final router = GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: '/angbaksa',
      routes: [
        GoRoute(
          path: '/angbaksa',
          builder: (context, _) => TextButton(
            onPressed: () => unawaited(openPastChats(context)),
            child: const Text('첫 화면'),
          ),
          routes: chatRoutes,
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          consultationRepositoryProvider.overrideWithValue(server),
          aiQuotaRepositoryProvider.overrideWithValue(quota),
          consultBirdsViewModelProvider.overrideWith(_ConsultBirds.new),
          petListViewModelProvider.overrideWith(_Birds.new),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 23)),
        ],
        child: MaterialApp.router(
          locale: const Locale('ko'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          routerConfig: router,
        ),
      ),
    );
    await tester.tap(find.text('첫 화면'));
    await tester.pumpAndSettle();
  }

  testWidgets('새 대화와 지운 새의 옛 대화를 보고, 옛 대화에서는 새 대화로 묻는다', (tester) async {
    server.stored.addAll([
      conversationJson(
        '새 대화',
        {'a': '콩이', 'b': '보리'},
        title: '둘 다 재채기를 해요',
        messages: [questionJson('q', '둘 다 재채기를 해요'), answerJson('r')],
      ),
      conversationJson(
        '옛 대화',
        {null: '초코'},
        title: '털이 빠져요',
        at: '2025-03-05T01:00:00Z',
        canContinue: false,
        messages: [questionJson('q2', '털이 빠져요'), answerJson('r2', text: '정상입니다')],
      ),
    ]);
    await open(tester);
    expect(find.text('콩이 · 보리'), findsOneWidget);
    expect(find.text('12월 9일'), findsOneWidget);
    expect(find.text('초코'), findsOneWidget);
    expect(find.text('2025년 3월 5일'), findsOneWidget);

    await tester.tap(find.text('털이 빠져요'));
    await tester.pumpAndSettle();
    expect(find.text('정상입니다'), findsOneWidget);
    expect(find.text('지운 새'), findsOneWidget);
    expect(find.text('병원에 보여줄 요약'), findsNothing);
    expect(find.byType(AskBar), findsNothing);

    await tester.tap(find.widgetWithText(PerchButton, '이어서 묻기'));
    await tester.pumpAndSettle();
    expect(find.text('정상입니다'), findsNothing);
    server.answer = (_, _) async => limitReachedJson;
    await tester.enterText(find.byType(TextField), '지금은요?');
    await tester.tap(find.bySemanticsLabel('메시지 보내기'));
    await tester.pumpAndSettle();
    expect(server.asked.single.conversation, isNot('옛 대화'));
    expect(server.asked.single.birds, isEmpty);

    // 대화에서 목록으로 가면 대화가 뒤에 쌓이지 않는다.
    await tester.tap(find.byTooltip('지난 대화'));
    await tester.pumpAndSettle();
    expect(find.text('둘 다 재채기를 해요'), findsOneWidget);
    await tester.tap(find.byTooltip('뒤로 가기'));
    await tester.pumpAndSettle();
    expect(find.text('첫 화면'), findsOneWidget);
  });

  testWidgets('서버에 이름이 남지 않은 지운 새도 빈칸으로 두지 않는다', (tester) async {
    server.stored.add(
      conversationJson('옛 대화', {null: ''}, title: '털이 빠져요', canContinue: false),
    );
    await open(tester);
    expect(find.text('지운 새'), findsOneWidget);

    await tester.tap(find.text('털이 빠져요'));
    await tester.pumpAndSettle();
    expect(find.text('지운 새에 대해 이야기 중'), findsOneWidget);
    expect(find.text('지운 새'), findsOneWidget);
  });

  testWidgets('붙인 사진 결과와 답이 없는 질문도 보이고, 답을 기다리는 대화도 지운다', (tester) async {
    server.stored.add(
      conversationJson(
        'c',
        {'a': '콩이'},
        title: '사진 대화',
        messages: [
          questionJson('q1', '지난 사진', photo: photoJson('p1')..['date'] = '2025-01-05'),
          answerJson('r1'),
          questionJson('q2', '지운 사진', photo: {'check_id': 'p2', 'deleted': true, 'lines': <String>[]}),
          answerJson('r2'),
          questionJson('q3', '답 없는 질문', state: 'unanswered'),
          questionJson('q4', '답하는 중인 질문', state: 'answering'),
        ],
      ),
    );
    await open(tester);
    await tester.tap(find.text('사진 대화'));
    await tester.pumpAndSettle();
    expect(find.text('보관 기간이 지나 결과만 남았어요'), findsOneWidget);
    expect(find.text('변이 노란색으로 보여요'), findsOneWidget);
    expect(find.text('지운 사진 결과예요'), findsOneWidget);
    expect(find.text('답을 받지 못했어요. 이 질문은 횟수에 세지 않았어요'), findsOneWidget);
    expect(find.text('답이 늦어지고 있어요'), findsOneWidget);

    await tester.tap(find.byType(PopupMenuButton<void>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('대화 지우기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('삭제'));
    await tester.pumpAndSettle();
    expect(server.stored, isEmpty);
    expect(find.text('아직 나눈 대화가 없어요'), findsOneWidget);
    await tester.pump(answerCheckEvery); // 답을 확인하던 일이 끝난다.
  });

  testWidgets('대화를 지우면 목록에서 빠지고, 없을 때는 빈 화면이다', (tester) async {
    server.stored.add(
      conversationJson('c', {'a': '콩이'}, title: '이유식', messages: [questionJson('q', '이유식')]),
    );
    await open(tester);
    await tester.tap(find.text('이유식'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<void>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('대화 지우기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('삭제'));
    await tester.pumpAndSettle();
    expect(find.text('아직 나눈 대화가 없어요'), findsOneWidget);
    await tester.tap(find.text('물어보러 가기'));
    await tester.pumpAndSettle();
    expect(find.text('첫 화면'), findsOneWidget);
  });

  testWidgets('불러오지 못하면 없다고 하지 않는다', (tester) async {
    server.offline = true;
    await open(tester);
    expect(find.text('지난 대화를 불러오지 못했어요'), findsOneWidget);
    expect(find.text('아직 나눈 대화가 없어요'), findsNothing);
    server
      ..offline = false
      ..stored.add(conversationJson('c', {'a': '콩이'}, title: '이유식'));
    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();
    expect(find.text('이유식'), findsOneWidget);
  });

  testWidgets('목록 끝까지 내리면 더 오고, 긴 대화는 보던 자리에서 앞을 더 본다', (tester) async {
    server
      ..messagePage = 20
      ..stored.addAll([
        for (var i = 0; i < 40; i++)
          conversationJson(
            '$i',
            {'a': '콩이'},
            title: '대화 $i',
            messages: [
              for (var j = 0; j < 40; j++) questionJson('q$j', '질문 $j'),
            ],
          ),
      ]);
    await open(tester);
    await tester.scrollUntilVisible(find.text('대화 39'), 500);
    await tester.tap(find.text('대화 39'));
    await tester.pumpAndSettle();
    expect(find.text('질문 39').hitTestable(), findsOneWidget);

    final earlier = find.text('이전 대화 더 보기');
    await tester.ensureVisible(earlier);
    await tester.pumpAndSettle();
    final before = tester.getTopLeft(find.text('질문 20')).dy;
    await tester.tap(earlier);
    await tester.pump();
    await tester.pump();
    expect(find.text('질문 0'), findsOneWidget);
    expect(tester.getTopLeft(find.text('질문 20')).dy, before);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('질문 20')).dy, before);
    expect(earlier, findsNothing);
  });
}
