// 앵박사 대화: 어느 대화를 여는지, 질문이 어떻게 끝나는지.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:perch_care/src/models/ai_quota.dart';
import 'package:perch_care/src/models/consultation.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/ai_quota_repository.dart';
import 'package:perch_care/src/repositories/consultation_repository.dart';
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

void main() {
  late FakeConsultations server;
  late _Quota quota;
  late ProviderContainer container;

  setUp(() {
    server = FakeConsultations();
    quota = _Quota();
    container = ProviderContainer(
      overrides: [
        consultationRepositoryProvider.overrideWithValue(server),
        aiQuotaRepositoryProvider.overrideWithValue(quota),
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

    target = const ConversationTarget(conversationId: '옛 대화');
    container.listen(conversationViewModelProvider(target), (_, _) {});
    final old = await container.read(conversationViewModelProvider(target).future);
    expect(old.canContinue, isFalse);
    expect(old.messages, hasLength(2));
    expect(container.read(conversationViewModelProvider(target).notifier).ask('지금은요?'), isFalse);
    expect(server.asked, isEmpty);
  });

  test('고른 대화를 이어서 묻고, 지운 새는 보내지 않는다', () async {
    server.stored.add(conversationJson('c', {null: '콩이', 'b': '보리'}));
    target = const ConversationTarget(conversationId: 'c');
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

  test('답하지 못한 것과 답을 못 받은 것을 구별하고, 이어서 물을 수 있다', () async {
    await open(['a'], startNew: true);
    server.answer = (_, _) => throw const QuestionNotAnswered();
    await ask('하나');
    server.answer = (_, _) => throw TimeoutException('60초');
    await ask('둘');
    expect(
      now().messages.map((m) => m.question),
      [QuestionState.unanswered, QuestionState.answering],
    );
    expect(now().waiting, isFalse);

    answerAll();
    await ask('셋');
    expect(now().messages, hasLength(4));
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
