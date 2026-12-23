// 앵박사 대화 화면: 두 마리의 기록이 섞이지 않고 보이고, 긴 답을 접고 펼친다.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/models/app_feature.dart';
import 'package:perch_care/src/models/consultation.dart';
import 'package:perch_care/src/models/health_check_record.dart';
import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/models/weight_history.dart';
import 'package:perch_care/src/models/weight_record.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/ai_quota_repository.dart';
import 'package:perch_care/src/repositories/consultation_repository.dart';
import 'package:perch_care/src/router/chat_navigation.dart';
import 'package:perch_care/src/router/photo_check_navigation.dart';
import 'package:perch_care/src/router/route_names.dart';
import 'package:perch_care/src/router/routes/chat_routes.dart';
import 'package:perch_care/src/router/routes/health_check_routes.dart';
import 'package:perch_care/src/router/routes/hospital_routes.dart';
import 'package:perch_care/src/screens/angbaksa/conversation_screen.dart';
import 'package:perch_care/src/screens/angbaksa/records_card.dart';
import 'package:perch_care/src/view_models/angbaksa/bird_today_view_model.dart';
import 'package:perch_care/src/view_models/angbaksa/consult_birds_view_model.dart';
import 'package:perch_care/src/view_models/angbaksa/conversation_view_model.dart';
import 'package:perch_care/src/view_models/feature_switch/feature_switch_view_model.dart';
import 'package:perch_care/src/widgets/perch/perch.dart';

import '../support/analytics_events.dart';
import '../support/fake_consultations.dart';
import '../support/server_photos.dart';

class _Quota extends Mock implements AiQuotaRepository {}

class _Birds extends ConsultBirdsViewModel {
  @override
  ConsultBirds build() {
    final birds = [_bird('a', '콩이', '퀘이커'), _bird('b', '보리', '코뉴어')];
    return ConsultBirds(all: birds, selected: birds);
  }
}

class _Today extends BirdTodayViewModel {
  @override
  Future<BirdToday> build(String petId) => SynchronousFuture(
        BirdToday(
          weights: WeightHistory([
            WeightRecord(
              petId: petId,
              date: DateTime(2026, 12, 9),
              weight: petId == 'a' ? 38.6 : 68.4,
            ),
          ]),
        ),
      );
}

Pet _bird(String id, String name, String breed) => Pet(
      id: id,
      userId: 'me',
      name: name,
      species: 'bird',
      breed: breed,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

const _ifUrgent = '지금 위급한 증상이 하나라도 있으면 바로 조류를 진료하는 병원에 연락해 주세요.';

void main() {
  late FakeConsultations server;
  late List<String?> visits;
  late List<Uri> hospitals;

  /// 사진 확인이 돌려주는 결과.
  late HealthCheckRecord checked;

  setUp(() {
    server = FakeConsultations();
    visits = [];
    hospitals = [];
    checked = HealthCheckRecord(
      id: 'p',
      mode: 'photo',
      status: 'caution',
      checkedAt: DateTime(2026, 12, 9),
      result: const {
        'wording': 'observed',
        'target': 'droppings',
        'findings': [
          {'code': 'feces_yellow', 'observation': '변이 노란색으로 보여요'},
        ],
      },
    );
  });

  Future<void> open(
    WidgetTester tester, {
    List<String> birds = const ['a', 'b'],
    String? question = '둘 다 재채기를 해요',
    bool suggested = false,
    AttachedPhoto? photo,
    DateTime? day,
    bool judging = false,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(390, 1400);
    addTearDown(tester.view.reset);
    final quota = _Quota();
    when(quota.fetch).thenThrow(Exception('offline'));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          consultationRepositoryProvider.overrideWithValue(server),
          aiQuotaRepositoryProvider.overrideWithValue(quota),
          consultBirdsViewModelProvider.overrideWith(_Birds.new),
          birdTodayViewModelProvider.overrideWith(_Today.new),
          featureEnabledProvider(AppFeature.judgmentCard)
              .overrideWithValue(judging),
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
          routerConfig: GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, _) => TextButton(
                  onPressed: () => unawaited(
                    openChat(
                      context,
                      birdIds: birds,
                      question: question,
                      suggested: suggested,
                      photo: photo,
                      day: day,
                    ),
                  ),
                  child: const Text('열기'),
                ),
              ),
              GoRoute(
                path: '/chat',
                name: chatRouteName,
                builder: (_, state) {
                  final start = state.extra! as ChatStart;
                  return ConversationScreen(
                    conversationId: state.uri.queryParameters['conversation'],
                    birdIds: state.uri.queryParametersAll['bird'] ?? const [],
                    question: start.question,
                    suggested: start.suggested,
                    photo: start.photo,
                    day: start.day,
                  );
                },
              ),
              GoRoute(
                path: '/photo',
                name: photoCheckRouteName,
                builder: (context, state) => TextButton(
                  onPressed: () =>
                      context.pop(PhotoCheckReturn(record: checked)),
                  child: Text('${state.uri.queryParameters['petId']} 찍기'),
                ),
              ),
              GoRoute(
                path: '/hospital',
                name: hospitalSearchRouteName,
                builder: (_, state) {
                  hospitals.add(state.uri);
                  return const Text('병원 찾기');
                },
              ),
              GoRoute(
                path: '/visit',
                name: RouteNames.vetSummary,
                builder: (_, state) {
                  visits.add(state.uri.queryParameters['petId']);
                  return const Text('방문 요약');
                },
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
  }

  Future<Map<String, dynamic>> answerTwo(String id, String text) async =>
      answeredJson(
        conversationJson('c', {'a': '콩이', 'b': '보리'}),
        questionJson(id, text),
        answerJson(
          '답 $id',
          answer: {
            'headline': '두 마리 모두 따뜻하게 쉬게 해 주세요',
            'from_records': [
              {
                'bird_id': 'a',
                'name': '콩이',
                'lines': ['오늘 38.6g이에요'],
              },
              {
                'bird_id': 'b',
                'name': '보리',
                'lines': ['오늘 68.4g이에요'],
              },
            ],
            'care': ['외풍을 막아 주세요'],
            'see_vet': ['입을 벌리고 숨 쉬면 바로 병원에 가세요'],
          },
          records: [
            recordsJson(
              'a',
              '콩이',
              weights: [40, 39.2, 38.6],
              mealDays: 5,
              memo: '재채기',
              compared: 'changed',
            ),
            recordsJson('b', '보리'),
          ],
        ),
      );

  testWidgets('직접 쓴 질문과 누른 질문을 나눠 남긴다', (tester) async {
    final events = recordAnalyticsEvents();
    server.answer = answerTwo;
    await open(tester, suggested: true);
    await tester.enterText(find.byType(TextField), '물도 안 마셔요');
    await tester.tap(find.bySemanticsLabel('메시지 보내기'));
    await tester.pumpAndSettle();
    expect(events.where((e) => e.startsWith('ai_chat_sent')), [
      'ai_chat_sent source=suggestion',
      'ai_chat_sent source=typed',
    ]);
  });

  testWidgets('질문은 서버가 받는 2000자까지만 쓸 수 있다', (tester) async {
    server.answer = answerTwo;
    await open(tester);
    final field = find.byType(TextField);
    int typed() =>
        tester.widget<TextField>(field).controller!.text.runes.length;

    await tester.enterText(field, '새🐦' * 1001);
    expect(typed(), 2000);
    // 꽉 찬 뒤에는 가운데에 더 써도 뒤의 글이 밀려나지 않는다.
    await tester.enterText(field, '앞${'새🐦' * 1000}');
    expect(tester.widget<TextField>(field).controller!.text, startsWith('새'));
    expect(typed(), 2000);
  });

  testWidgets('두 마리에게 묻고, 새마다 붙인 기록과 접힌 답을 본다', (tester) async {
    server.answer = answerTwo;
    await open(tester);

    expect(server.asked.single.birds, ['a', 'b']);
    expect(find.text('콩이 · 보리에 대해 이야기 중'), findsOneWidget);
    expect(find.text('퀘이커'), findsOneWidget);
    expect(find.text('코뉴어'), findsOneWidget);

    // 붙인 기록은 새마다 따로 보인다.
    Finder inCard(int i, String text) => find.descendant(
          of: find.byType(RecordsCard).at(i),
          matching: find.text(text),
        );
    expect(inCard(0, '콩이 · 최근 30일 기록'), findsOneWidget);
    expect(inCard(0, '체중 -1.4g'), findsOneWidget);
    expect(inCard(0, '12/7 · 40.0g'), findsOneWidget);
    expect(inCard(0, '12/9 · 38.6g'), findsOneWidget);
    expect(inCard(0, '먹은 양 5일 · 기운·메모 1일'), findsOneWidget);
    expect(inCard(0, '평소와 달라요'), findsOneWidget);
    expect(inCard(1, '보리 · 최근 30일 기록'), findsOneWidget);
    expect(inCard(1, '답에 쓸 기록이 없었어요'), findsOneWidget);

    // 접혀 있어도 결론과 병원에 갈 때는 보인다.
    expect(find.text('두 마리 모두 따뜻하게 쉬게 해 주세요'), findsOneWidget);
    expect(find.text('입을 벌리고 숨 쉬면 바로 병원에 가세요'), findsOneWidget);
    expect(find.text('외풍을 막아 주세요'), findsNothing);

    await tester.tap(find.text('더보기'));
    await tester.pumpAndSettle();
    expect(find.text('오늘 38.6g이에요'), findsOneWidget);
    expect(find.text('오늘 68.4g이에요'), findsOneWidget);
    expect(find.text('외풍을 막아 주세요'), findsOneWidget);
    await tester.tap(find.text('접기'));
    await tester.pumpAndSettle();
    expect(find.text('외풍을 막아 주세요'), findsNothing);

    // 이어서 물어 같은 기록을 봤으면 카드를 되풀이하지 않는다.
    await tester.enterText(find.byType(TextField), '지금은요?');
    await tester.tap(find.bySemanticsLabel('메시지 보내기'));
    await tester.pumpAndSettle();
    expect(find.text('지금은요?'), findsOneWidget);
    expect(find.byType(RecordsCard), findsNWidgets(2));
    expect(find.text('앞의 답과 같은 기록을 봤어요'), findsOneWidget);
  });

  testWidgets('답을 받지 못하면 횟수를 쓰지 않았다고 알리고, 한도에 걸리면 물을 수 없다', (tester) async {
    server.answer = (_, _) => throw const QuestionNotAnswered();
    await open(tester, birds: ['a']);
    expect(find.text('답을 받지 못했어요'), findsOneWidget);
    expect(find.textContaining('횟수에 세지 않았어요'), findsOneWidget);
    // 무엇을 물었든 보인다.
    expect(find.text(_ifUrgent), findsOneWidget);

    server.answer = (_, _) async => limitReachedJson;
    await tester.enterText(find.byType(TextField), '다시');
    await tester.tap(find.bySemanticsLabel('메시지 보내기'));
    await tester.pumpAndSettle();
    expect(find.text('이번 달 질문 30번을 다 썼어요'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.text(_ifUrgent), findsOneWidget);
  });

  testWidgets('안내가 한도 카드에 늘 있는 한 줄뿐이면 한 번만 보인다', (tester) async {
    server.answer =
        (_, _) async => limitWithGuidanceJson([], headline: _ifUrgent);
    await open(tester, birds: ['a']);
    expect(find.text('이번 달 질문 30번을 다 썼어요'), findsOneWidget);
    expect(find.text(_ifUrgent), findsOneWidget);
  });

  testWidgets('질문을 다 썼어도 위급한 질문이면 정해 둔 안내가 한도 안내 위에 다 보인다', (tester) async {
    final care = [for (var i = 1; i <= 7; i++) '정해 둔 할 일 $i'];
    server.answer = (_, _) async => limitWithGuidanceJson(care);
    await open(tester, birds: ['a']);
    final headline = find.text('바로 조류를 진료하는 병원에 연락해 주세요.');
    final limit = find.text('이번 달 질문 30번을 다 썼어요');
    expect(tester.getRect(headline).bottom, lessThan(tester.getRect(limit).top));
    // 접혀 있지 않고, 첫 줄부터 보인다.
    expect(find.text(care.last), findsOneWidget);
    expect(headline.hitTestable(), findsOneWidget);
    expect(find.text('AI가 만든 답'), findsNothing);
  });

  Future<void> send(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.tap(find.bySemanticsLabel('메시지 보내기'));
    await tester.pumpAndSettle();
  }

  testWidgets('상담 중 사진을 찍어 그 새의 결과를 붙이고, 직접 보낸다', (tester) async {
    server.answer = (id, text) async => answeredJson(
          conversationJson('c', {'a': '콩이', 'b': '보리'}),
          questionJson(
            id,
            text,
            photo: server.asked.last.photo == null
                ? null
                : photoJson(
                    'p',
                    birdId: 'b',
                    birdName: '보리',
                    imageUrl: '/uploads/u/p.jpg',
                  ),
          ),
          answerJson('답 $id', suggestPhoto: server.asked.last.photo == null),
        );
    await open(tester, question: '변 색이 이상해요');

    await tester.tap(find.widgetWithText(PerchButton, '사진으로 확인하기'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PerchButton, '보리'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('b 찍기'));
    await tester.pumpAndSettle();

    // 붙이기만 했다. 묻는 것은 보호자가 한다.
    expect(find.text('보리 · 배설물 사진 확인'), findsOneWidget);
    expect(find.widgetWithText(PerchButton, '사진으로 확인하기'), findsNothing);
    expect(server.asked, hasLength(1));

    await send(tester, '이거예요');
    expect((server.asked.last.photo, server.asked.last.text), ('p', '이거예요'));
    expect(server.asked.last.conversation, server.asked.first.conversation);
    expect(find.text('보리 · 배설물 사진 확인'), findsNothing);
    expect(find.text('보리 · AI가 배설물로 분석했어요'), findsOneWidget);
    expect(shownServerPhotos(tester), ['/uploads/u/p.jpg']);
    expect(find.text('변이 노란색으로 보여요'), findsOneWidget);
  });

  const attached = AttachedPhoto(checkId: 'p', birdId: 'a', target: 'droppings');

  testWidgets('붙인 결과와 날짜로 새 대화를 열고, 보내기 전에 뺄 수 있다', (tester) async {
    server
      ..answer = answerTwo
      ..stored.add(
        conversationJson('옛 대화', {'a': '콩이'}, messages: [questionJson('q', '옛 질문')]),
      );
    await open(
      tester,
      birds: ['a'],
      question: null,
      photo: attached,
      day: DateTime(2025, 12, 1),
    );
    expect(find.text('옛 질문'), findsNothing);
    expect(find.text('배설물 사진 확인'), findsOneWidget);
    expect(find.text('2025년 12월 1일 기록에 대해'), findsOneWidget);
    expect(server.asked, isEmpty);

    await tester.tap(find.byTooltip('붙인 것 빼기').first);
    await tester.pumpAndSettle();
    await send(tester, '왜 그랬을까요?');
    expect((server.asked.single.photo, server.asked.single.day),
        (null, DateTime(2025, 12, 1)));
  });

  testWidgets('붙인 결과가 없어졌으면 쓴 글을 돌려주고 사진 없이 물을 수 있다', (tester) async {
    server.answer = (_, _) async => photoUnavailableJson;
    await open(tester, birds: ['a'], question: null, photo: attached);
    await send(tester, '봐 주세요');
    expect(find.text('봐 주세요'), findsOneWidget); // 입력 칸
    expect(find.text('배설물 사진 확인'), findsNothing);
    expect(find.textContaining('질문을 보내지 않았어요'), findsOneWidget);

    server.answer = answerTwo;
    await tester.tap(find.bySemanticsLabel('메시지 보내기'));
    await tester.pumpAndSettle();
    expect((server.asked.last.photo, server.asked.last.text), (null, '봐 주세요'));
    await tester.pumpAndSettle(const Duration(seconds: 4));
  });

  group('판단 카드', () {
    Future<void> openJudged(
      WidgetTester tester, {
      required bool judging,
      Map<String, dynamic>? judgment = const {
        'level': 'now',
        'step': 3,
        'steps': 3,
        'title': '지금 병원',
      },
    }) {
      server.answer = (id, text) async => answeredJson(
            conversationJson('c', {'a': '콩이'}),
            questionJson(id, text, photo: photoJson('p')),
            answerJson(
              '답 $id',
              basis: {
                'owner_said': ['오늘 덜 먹어요'],
                'from_records': [
                  {'bird_id': 'a', 'name': '콩이', 'lines': ['3일 동안 1.4g 줄었어요']},
                ],
              },
              judgment: judgment,
            ),
          );
      return open(tester, birds: ['a'], judging: judging);
    }

    testWidgets('켜져 있으면 단계와 나눠 적은 근거를 보이고 응급 병원으로 잇는다', (tester) async {
      await openJudged(tester, judging: true);
      expect(find.text('지금 병원'), findsOneWidget);
      expect(find.text('알려 주신 것: 오늘 덜 먹어요'), findsOneWidget);
      expect(find.text('사진에서 본 것: 변이 노란색으로 보여요'), findsOneWidget);
      expect(find.text('기록에서 본 것: 3일 동안 1.4g 줄었어요'), findsOneWidget);
      await tester.tap(find.text('가까운 조류 병원'));
      await tester.pumpAndSettle();
      expect(hospitals.last.queryParameters, {'emergency': 'true'});
    });

    for (final (level, emergency) in const [
      ('book', false),
      ('today', false),
      ('모르는 단계', true),
    ]) {
      testWidgets('$level 단계에서도 병원을 찾는다', (tester) async {
        await openJudged(
          tester,
          judging: true,
          judgment: {'level': level, 'step': 1, 'steps': 3, 'title': '제목'},
        );
        await tester.tap(find.text('가까운 조류 병원'));
        await tester.pumpAndSettle();
        expect(
          hospitals.last.queryParameters,
          emergency ? {'emergency': 'true'} : isEmpty,
        );
      });
    }

    testWidgets('카드가 없으면 괜찮다는 뜻이 아니라고 알린다', (tester) async {
      final note = find.textContaining('괜찮다는 뜻은 아니에요');
      await openJudged(tester, judging: true, judgment: null);
      expect(note, findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await openJudged(tester, judging: false, judgment: null);
      expect(note, findsNothing);
    });

    testWidgets('꺼져 있으면 서버가 보내도 답과 안내 문구만 보인다', (tester) async {
      await openJudged(tester, judging: false);
      expect(find.text('글로 된 답'), findsOneWidget);
      expect(find.text('앵박사의 답은 기록과 일반적인 돌봄 정보예요. 진단이 아니에요'), findsOneWidget);
      expect(find.text('지금 병원'), findsNothing);
      expect(find.textContaining('알려 주신 것'), findsNothing);
    });
  });

  testWidgets('답이 늦으면 알리고, 같은 질문을 다시 보낸다', (tester) async {
    final handle = tester.ensureSemantics();
    final stuck = Completer<Map<String, dynamic>>();
    server.answer = (_, _) => stuck.future;
    await open(tester);
    expect(find.text('답변을 준비하고 있어요...'), findsOneWidget);
    expect(find.text('다시 보내기'), findsNothing);
    expect(server.seen, isEmpty);

    await tester.pump(answerLateAfter);
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.textContaining('답이 늦어지고 있어요')),
      isSemantics(isLiveRegion: true),
    );
    expect(find.text('가까운 조류 병원 찾기'), findsOneWidget);
    expect(find.text('위급해요'), findsOneWidget);

    server.answer = answerTwo;
    await tester.tap(find.text('다시 보내기'));
    await tester.pumpAndSettle();
    expect(server.asked.map((q) => q.id).toSet(), hasLength(1));
    expect(find.text('둘 다 재채기를 해요'), findsOneWidget);
    expect(find.text('두 마리 모두 따뜻하게 쉬게 해 주세요'), findsOneWidget);
    expect(find.text('다시 보내기'), findsNothing);
    expect(
      tester.takeAnnouncements().map((a) => a.message),
      contains('답이 도착했어요'),
    );
    // 늦게 온 첫 요청의 답은 버린다.
    stuck.complete(limitReachedJson);
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    handle.dispose();
  });

  testWidgets('답이 켜져 있는 화면에 보일 때만 보았다고 알린다', (tester) async {
    void app(AppLifecycleState state) =>
        tester.binding.handleAppLifecycleStateChanged(state);
    addTearDown(() => app(AppLifecycleState.resumed));
    final replies = <Completer<void>>[];
    server.answer = (id, text) async {
      final arriving = Completer<void>();
      replies.add(arriving);
      await arriving.future;
      return answerTwo(id, text);
    };
    await open(tester);

    // 앱이 뒤에 있을 때 왔다.
    app(AppLifecycleState.inactive);
    app(AppLifecycleState.hidden);
    app(AppLifecycleState.paused);
    replies.last.complete();
    await tester.pump(const Duration(seconds: 1));
    expect(server.seen, isEmpty);
    app(AppLifecycleState.hidden);
    app(AppLifecycleState.inactive);
    app(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(server.seen, hasLength(1));

    // 다른 화면이 위에 있을 때 왔다.
    await tester.enterText(find.byType(TextField), '지금은요?');
    await tester.tap(find.bySemanticsLabel('메시지 보내기'));
    await tester.pump();
    final context = tester.element(find.byType(ConversationScreen));
    unawaited(GoRouter.of(context).push('/visit'));
    await tester.pumpAndSettle();
    replies.last.complete();
    await tester.pumpAndSettle();
    expect(server.seen, hasLength(1));
    GoRouter.of(context).pop();
    await tester.pumpAndSettle();
    expect(server.seen.toSet(), hasLength(2));
  });

  testWidgets('답을 기다릴 때도, 한도에 도달해도 위급 안내를 연다', (tester) async {
    Future<void> openEmergency() async {
      await tester.tap(find.text('위급해요'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('위급한 증상인가요?'), findsOneWidget);
      await tester.tap(find.text('닫기'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    final reply = Completer<Map<String, dynamic>>();
    server.answer = (_, _) => reply.future;
    await open(tester, birds: ['a'], question: null);
    await tester.enterText(find.byType(TextField), '재채기를 해요');
    await tester.tap(find.bySemanticsLabel('메시지 보내기'));
    await tester.pump();
    expect(server.asked, hasLength(1));
    await openEmergency();

    reply.complete(limitReachedJson);
    await tester.pumpAndSettle();
    expect(find.text('이번 달 질문 30번을 다 썼어요'), findsOneWidget);
    await openEmergency();
  });

  testWidgets('한 마리의 기록을 살펴본 답에는 분석 정확도가 한 번 붙는다', (tester) async {
    server.answer = (id, text) async => answeredJson(
          conversationJson('c', {'a': '콩이'}),
          questionJson(id, text),
          answerJson(
            '답 $id',
            answer: {
              'headline': '7일 흐름을 봤어요',
              'from_records': [
                {'bird_id': 'a', 'name': '콩이', 'lines': ['1.4g 줄었어요']},
              ],
              'care': <String>[],
              'see_vet': <String>[],
            },
            records: [recordsJson('a', '콩이', weights: [40, 38.6], accuracy: 0.93)],
          ),
        );
    await open(tester, birds: ['a']);
    expect(find.text('분석 정확도'), findsOneWidget);
    expect(find.text('높음'), findsOneWidget);
    expect(find.textContaining('건강한 정도가 아니에요'), findsOneWidget);
    await send(tester, '왜요?');
    expect(find.text('분석 정확도'), findsOneWidget); // 같은 기록을 본 답
  });

  testWidgets('대화에서 병원에 보여줄 요약을 연다', (tester) async {
    server.answer = answerTwo;
    await open(tester);
    await tester.tap(find.text('병원에 보여줄 요약'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(PerchButton, '보리'));
    await tester.pumpAndSettle();
    expect(visits, ['b']);
  });

  testWidgets('나눠 쓰지 않은 답을 펼쳐 보고 대화를 지운다', (tester) async {
    server.stored.add(
      conversationJson(
        'c',
        {'a': '콩이'},
        messages: [
          questionJson('q', '털이 빠져요'),
          answerJson('r', text: '첫 문단\n\n둘째 문단'),
        ],
      ),
    );
    await open(tester, birds: ['a'], question: null);
    expect(find.text('첫 문단'), findsOneWidget);
    expect(find.byType(RecordsCard), findsNothing);
    await tester.tap(find.text('더보기'));
    await tester.pumpAndSettle();
    expect(find.text('둘째 문단'), findsOneWidget);

    await tester.tap(find.byType(PopupMenuButton<void>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('대화 지우기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('삭제'));
    await tester.pumpAndSettle();
    expect(server.stored, isEmpty);
    expect(find.text('열기'), findsOneWidget);
  });
}
