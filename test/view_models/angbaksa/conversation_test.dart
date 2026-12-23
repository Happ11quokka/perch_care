// 앵박사 대화: 어느 대화를 여는지, 질문이 어떻게 끝나는지.
import 'dart:async';
import 'package:flutter/foundation.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:perch_care/src/models/ai_quota.dart';
import 'package:perch_care/src/models/consultation.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/ai_quota_repository.dart';
import 'package:perch_care/src/repositories/consultation_repository.dart';
import 'package:perch_care/src/repositories/session_repository.dart';
import 'package:perch_care/src/view_models/angbaksa/ai_quota_view_model.dart';
import 'package:perch_care/src/view_models/angbaksa/conversation_view_model.dart';

import '../../support/fake_consultations.dart';

class _Quota implements AiQuotaRepository {
  int calls = 0;

  @override
  Future<AiQuota> fetch() async {
    calls++;
    return AiQuota(
      questions: MonthlyLimit(limit: 30, remaining: 30 - calls),
      photos: const MonthlyLimit(limit: 10, remaining: 10),
      resetsAt: DateTime(2100),
    );
  }
}

class _Session implements SessionRepository {
  @override
  final ValueNotifier<bool> expired = ValueNotifier(false);
  @override
  String? owner = 'a';
  @override
  Future<void> stopNotifications() async {}
}

void main() {
  late FakeConsultations server;
  late _Session session;
  late _Quota quota;
  late ProviderContainer container;

  setUp(() {
    server = FakeConsultations();
    quota = _Quota();
    session = _Session();
    container = ProviderContainer(
      overrides: [
        consultationRepositoryProvider.overrideWithValue(server),
        aiQuotaRepositoryProvider.overrideWithValue(quota),
        sessionRepositoryProvider.overrideWithValue(session),
      ],
    );
    addTearDown(container.dispose);
    container.listen(aiQuotaViewModelProvider, (_, _) {});
  });

  late ConversationTarget target;

  Future<ConversationState> open(
    List<String> birds, {
    bool startNew = false,
  }) async {
    target = ConversationTarget(birdIds: birds, startNew: startNew);
    container.listen(conversationViewModelProvider(target), (_, _) {});
    return container.read(conversationViewModelProvider(target).future);
  }

  ConversationState now() => container.read(conversationViewModelProvider(target)).requireValue;

  Future<void> ask(String text) async {
    expect(container.read(conversationViewModelProvider(target).notifier).ask(text), isTrue);
    await pumpEventQueue();
  }

  void answerAll() => server.answer = (id, text) async => answeredJson(
        conversationJson('c', {'a': '콩이', 'b': '보리'}),
        questionJson(id, text),
        answerJson('답 $id', records: [recordsJson('a', '콩이')]),
      );

  test('같은 새들과 마지막으로 나눈 대화를 연다', () async {
    server.stored.addAll([
      conversationJson('다른 새', {'a': '콩이', 'c': '초코'}),
      conversationJson('한 마리', {'a': '콩이'}),
      conversationJson(
        '두 마리',
        {'b': '보리', 'a': '콩이'},
        messages: [questionJson('q', '재채기를 해요'), answerJson('r')],
      ),
      conversationJson('더 옛날', {'a': '콩이', 'b': '보리'}),
    ]);
    final state = await open(['a', 'b']);
    expect(state.conversation!.id, '두 마리');
    expect(state.messages.map((m) => m.text), ['재채기를 해요', '글로 된 답']);

    answerAll();
    await ask('지금은요?');
    expect(server.asked.single.conversation, '두 마리');
  });

  test('출시된 앱에서 한 대화는 골라서 읽기만 하고, 이어서 열리지 않는다', () async {
    server.stored.addAll([
      conversationJson(
        '옛 대화',
        {'a': '콩이'},
        messages: [questionJson('q', '털이 빠져요'), answerJson('r', text: '정상입니다')],
        canContinue: false,
      ),
      conversationJson('새 대화', {'a': '콩이'}),
    ]);
    expect((await open(['a'])).conversation!.id, '새 대화');

    target = const ConversationTarget(id: '옛 대화');
    container.listen(conversationViewModelProvider(target), (_, _) {});
    final old = await container.read(conversationViewModelProvider(target).future);
    expect(old.canContinue, isFalse);
    expect(old.messages, hasLength(2));
    expect(container.read(conversationViewModelProvider(target).notifier).ask('지금은요?'), isFalse);
    expect(server.asked, isEmpty);
  });

  test('고른 대화를 이어서 묻고, 지운 새는 보내지 않는다', () async {
    server.stored.add(conversationJson('c', {null: '콩이', 'b': '보리'}));
    target = const ConversationTarget(id: 'c');
    container.listen(conversationViewModelProvider(target), (_, _) {});
    await container.read(conversationViewModelProvider(target).future);
    answerAll();
    await ask('질문');
    expect(server.asked.single.conversation, 'c');
    expect(server.asked.single.birds, ['b']);
  });

  test('긴 대화는 나눠서 불러오고, 답을 기다리는 동안 불러와도 빠지지 않는다', () async {
    server
      ..messagePage = 4
      ..stored.add(
        conversationJson(
          'c',
          {'a': '콩이'},
          messages: [
            for (var i = 0; i < 5; i++) ...[questionJson('q$i', '질문 $i'), answerJson('a$i')],
          ],
        ),
      );
    List<String> questions() =>
        [for (final m in now().messages.where((m) => m.isQuestion)) m.text];
    final viewModel = conversationViewModelProvider(
      const ConversationTarget(birdIds: ['a']),
    );
    await open(['a']);
    expect(questions(), ['질문 3', '질문 4']);
    expect(now().hasEarlier, isTrue);

    server.offline = true;
    expect(await container.read(viewModel.notifier).loadEarlier(), isFalse);
    expect(questions(), ['질문 3', '질문 4']);
    server.offline = false;

    final arriving = Completer<void>();
    answerAll();
    final reply = server.answer!;
    server.answer = (id, text) async {
      await arriving.future;
      return reply(id, text);
    };
    await ask('새 질문');
    expect(await container.read(viewModel.notifier).loadEarlier(), isTrue);
    expect(now().waiting, isTrue);
    arriving.complete();
    await pumpEventQueue();
    expect(questions(), ['질문 1', '질문 2', '질문 3', '질문 4', '새 질문']);
    expect(await container.read(viewModel.notifier).loadEarlier(), isTrue);
    expect((questions().first, now().hasEarlier), ('질문 0', false));
    expect(now().messages, hasLength(12));
  });

  test('첫 화면에서 물으면 앞 대화가 있어도 새 대화다', () async {
    server.stored.add(conversationJson('옛 대화', {'a': '콩이'}));
    final state = await open(['a'], startNew: true);
    expect(state.messages, isEmpty);
    answerAll();
    await ask('질문');
    expect(server.asked.single.conversation, isNot('옛 대화'));
  });

  test('답이 오면 붙인 기록까지 보이고 남은 질문 수를 다시 받는다', () async {
    await open(['a', 'b'], startNew: true);
    await pumpEventQueue();
    final before = quota.calls;
    final arriving = Completer<void>();
    answerAll();
    final reply = server.answer!;
    server.answer = (id, text) async {
      await arriving.future;
      return reply(id, text);
    };

    await ask(' 재채기를 해요 ');
    expect(now().waiting, isTrue);
    expect(now().messages.single.text, '재채기를 해요');
    // 답을 기다리는 동안에는 더 묻지 않는다.
    expect(container.read(conversationViewModelProvider(target).notifier).ask('또'), isFalse);

    arriving.complete();
    await pumpEventQueue();
    expect(now().waiting, isFalse);
    expect(now().messages.last.records.single.birdId, 'a');
    expect(server.asked.single.birds, ['a', 'b']);
    expect(quota.calls, before + 1);

    await ask('이어서');
    expect(server.asked.last.conversation, server.asked.first.conversation);
    expect(server.asked.last.id, isNot(server.asked.first.id));
    expect(now().messages, hasLength(4));
  });

  test('답하지 못한 질문은 같은 id로 다시 보내고, 두고 이어서 물을 수도 있다', () async {
    await open(['a'], startNew: true);
    server.answer = (_, _) => throw const QuestionNotAnswered();
    await ask('하나');
    expect(now().messages.single.question, QuestionState.unanswered);
    expect(now().waiting, isFalse);
    await ask('둘');
    expect(now().messages, hasLength(2));

    answerAll();
    container.read(conversationViewModelProvider(target).notifier).resend();
    await pumpEventQueue();
    expect(server.asked.map((q) => q.text), ['하나', '둘', '둘']);
    expect(server.asked[2].id, server.asked[1].id);
    expect(now().messages.map((m) => m.text), ['하나', '둘', '글로 된 답']);
    // 처음 질문이 실패했어도 한 대화다.
    expect(server.asked.map((q) => q.conversation).toSet(), hasLength(1));
  });

  test('한도에 걸리면 다시 쓸 수 있는 날을 안다', () async {
    await open(['a'], startNew: true);
    server.answer = (_, _) async => limitReachedJson;
    await ask('질문');
    expect(now().limit!.limit, 30);
    expect(now().limit!.resetsAt.isAtSameMomentAs(DateTime.utc(2027)), isTrue);
  });

  test('사진 결과와 날짜는 답을 받지 못한 질문에도 남는다', () async {
    server.answer = (_, _) => throw const QuestionNotAnswered();
    await open(['a'], startNew: true);
    container.read(conversationViewModelProvider(target).notifier).ask(
          '봐 주세요',
          photo: const AttachedPhoto(checkId: 'p', target: 'droppings'),
          aboutDate: DateTime(2026, 12, 9),
        );
    await pumpEventQueue();
    expect((server.asked.single.photo, server.asked.single.day),
        ('p', DateTime(2026, 12, 9)));
    final question = now().messages.single;
    expect(question.question, QuestionState.unanswered);
    expect((question.photo?.checkId, question.aboutDate),
        ('p', DateTime(2026, 12, 9)));
  });

  test('붙인 사진 결과가 없어졌으면 묻지 않은 것이고, 질문을 돌려준다', () async {
    server.answer = (_, _) async => photoUnavailableJson;
    await open(['a'], startNew: true);
    container.read(conversationViewModelProvider(target).notifier).ask(
          '봐 주세요',
          photo: const AttachedPhoto(checkId: 'p'),
        );
    await pumpEventQueue();
    expect(now().messages, isEmpty);
    expect(now().waiting, isFalse);
    expect(now().returned?.text, '봐 주세요');

    answerAll();
    await ask('봐 주세요');
    expect(now().returned, isNull);
    expect(now().messages, hasLength(2));
  });

  // 요청이 끊긴 뒤의 일은 시간을 돌려 확인하려고 testWidgets를 쓴다.

  Future<ConversationState> cutOff(WidgetTester time) async {
    unawaited(open(['a'], startNew: true));
    await time.pump();
    server.answer = (_, _) => throw TimeoutException('60초');
    unawaited(ask('질문'));
    await time.pump(const Duration(seconds: 1));
    return now();
  }

  void store(String state, {bool answered = false}) {
    final question = server.asked.last;
    server.stored
      ..clear()
      ..add(
        conversationJson(
          question.conversation,
          {'a': '콩이'},
          messages: [
            questionJson(question.id, question.text, state: state),
            if (answered) answerJson('답'),
          ],
        ),
      );
  }

  testWidgets('요청이 끊겨도 서버가 답하면 이어서 보인다', (time) async {
    expect((await cutOff(time)).wait, AnswerWait.late);
    store('answering');
    await time.pump(answerCheckEvery);
    await time.pump(answerCheckEvery);
    expect(now().wait, AnswerWait.late);
    server.offline = true;
    await time.pump(answerCheckEvery);
    expect(now().wait, AnswerWait.offline);
    server.offline = false;
    store('answered', answered: true);
    await time.pump(answerCheckEvery);
    expect(now().waiting, isFalse);
    expect(now().messages.last.text, '글로 된 답');
    expect(server.asked, hasLength(1));
  });

  testWidgets('로그인이 풀렸으면 연결을 기다린다고 하지 않고 다시 보낼 수 있게 한다', (time) async {
    await cutOff(time);
    server.offline = true;
    session.expired.value = true;
    await time.pump(answerCheckEvery);
    expect(now().wait, AnswerWait.none);
    expect(now().messages.single.question, QuestionState.unanswered);
  });

  testWidgets('질문이 서버에 닿지 않았거나 서버가 답하지 못했으면 다시 보낼 수 있다', (time) async {
    await cutOff(time);
    await time.pump(answerCheckEvery);
    expect(now().messages.single.question, QuestionState.unanswered);

    container.read(conversationViewModelProvider(target).notifier).resend();
    await time.pump(const Duration(seconds: 1));
    store('unanswered');
    await time.pump(answerCheckEvery);
    expect(now().wait, AnswerWait.none);
    expect(now().messages.single.question, QuestionState.unanswered);
  });

  testWidgets('답하는 중인 대화를 열면 답을 기다린다', (time) async {
    server.stored.add(
      conversationJson(
        'c',
        {'a': '콩이'},
        messages: [questionJson('q', '질문', state: 'answering')],
      ),
    );
    target = const ConversationTarget(id: 'c');
    container.listen(conversationViewModelProvider(target), (_, _) {});
    await time.pump();
    expect(now().wait, AnswerWait.late);
    server.stored.single['messages'] = [
      questionJson('q', '질문'),
      answerJson('답'),
    ];
    await time.pump(answerCheckEvery);
    expect(now().messages, hasLength(2));
  });

  testWidgets('늦은 답이 오거나 앱으로 돌아와도 더 불러온 앞의 메시지가 남는다', (time) async {
    server
      ..messagePage = 2
      ..stored.add(
        conversationJson(
          'c',
          {'a': '콩이'},
          messages: [
            for (var i = 0; i < 3; i++) ...[questionJson('q$i', '질문 $i'), answerJson('a$i')],
            questionJson('q3', '질문 3', state: 'answering'),
          ],
        ),
      );
    final messages = server.stored.single['messages'] as List<Map<String, dynamic>>;
    List<String> ids() => [for (final message in now().messages) message.id];
    target = const ConversationTarget(id: 'c');
    container.listen(conversationViewModelProvider(target), (_, _) {});
    await time.pump();
    final viewModel = container.read(conversationViewModelProvider(target).notifier);
    await viewModel.loadEarlier();
    expect(ids(), ['a1', 'q2', 'a2', 'q3']);

    messages
      ..removeLast()
      ..addAll([questionJson('q3', '질문 3'), answerJson('a3')]);
    server.messagePage = 3;
    await time.pump(answerCheckEvery);
    expect(now().waiting, isFalse);
    expect(ids(), ['a1', 'q2', 'a2', 'q3', 'a3']);
    expect(now().hasEarlier, isTrue);

    // 다른 휴대폰에서 이어 물었다. 한 쪽의 길이는 그대로다.
    messages.addAll([questionJson('q4', '질문 4'), answerJson('a4')]);
    await viewModel.reload();
    expect(ids(), ['a1', 'q2', 'a2', 'q3', 'a3', 'q4', 'a4']);

    // 한 쪽보다 많이 늘었으면 사이가 비지 않게 최근 것부터 다시 보인다.
    messages.addAll([
      for (var i = 5; i < 8; i++) ...[questionJson('q$i', '질문 $i'), answerJson('a$i')],
    ]);
    await viewModel.reload();
    expect(ids(), ['a6', 'q7', 'a7']);
    expect(now().hasEarlier, isTrue);
  });

  testWidgets('답을 기다리는 대화도 지우고, 지우지 못하면 계속 기다린다', (time) async {
    server.stored.add(
      conversationJson(
        'c',
        {'a': '콩이'},
        messages: [questionJson('q', '질문', state: 'answering')],
      ),
    );
    target = const ConversationTarget(id: 'c');
    container.listen(conversationViewModelProvider(target), (_, _) {});
    await time.pump();
    final viewModel = container.read(conversationViewModelProvider(target).notifier);
    server.offline = true;
    expect(await viewModel.delete(), isFalse);
    await time.pump(answerCheckEvery);
    expect(now().wait, AnswerWait.offline);

    server.offline = false;
    expect(await viewModel.delete(), isTrue);
    expect(server.stored, isEmpty);
    final calls = quota.calls;
    await time.pump(answerCheckEvery * 2);
    expect(quota.calls, calls); // 더 확인하지 않는다
  });

  test('기다리다 화면을 닫아도 오류가 없다', () async {
    await open(['a'], startNew: true);
    final arriving = Completer<Map<String, dynamic>>();
    server.answer = (_, _) => arriving.future;
    await ask('질문');
    container.dispose();
    arriving.complete(limitReachedJson);
    await pumpEventQueue();
  });
}
