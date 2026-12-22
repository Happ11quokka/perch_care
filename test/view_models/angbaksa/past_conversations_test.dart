// 지난 대화: 옛 대화와 새 대화가 한 목록에 보이고, 못 읽은 것을 없는 것으로 말하지 않는다.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/services/chat/phone_conversations.dart';
import 'package:perch_care/src/view_models/angbaksa/past_conversations_view_model.dart';
import 'package:perch_care/src/view_models/pet/pet_list_view_model.dart';

import '../../support/fake_consultations.dart';

class _Birds extends PetListViewModel {
  @override
  Future<List<Pet>> build() async => [
        Pet(
          id: 'a',
          userId: 'me',
          name: '콩이',
          species: 'bird',
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        ),
      ];
}

void main() {
  late FakeConsultations server;
  late ProviderContainer container;

  setUp(() {
    server = FakeConsultations();
    container = ProviderContainer(
      overrides: [
        consultationRepositoryProvider.overrideWithValue(server),
        petListViewModelProvider.overrideWith(_Birds.new),
      ],
    );
    addTearDown(container.dispose);
  });

  void store(int count) => server.stored.addAll([
        for (var i = 0; i < count; i++)
          conversationJson('$i', {'a': '콩이'}, canContinue: i.isEven),
      ]);

  Future<PastConversations> open() {
    container.listen(pastConversationsViewModelProvider, (_, _) {});
    return container.read(pastConversationsViewModelProvider.future);
  }

  PastConversationsViewModel viewModel() =>
      container.read(pastConversationsViewModelProvider.notifier);
  PastConversations now() =>
      container.read(pastConversationsViewModelProvider).requireValue;
  List<String> ids() => [for (final c in now().conversations) c.id];
  List<String> upTo(int count) => [for (var i = 0; i < count; i++) '$i'];

  test('휴대폰의 대화를 먼저 옮기고, 최근 순으로 나눠서 불러온다', () async {
    store(65);
    await open();
    expect(server.broughtFor, [
      ['a'],
    ]);
    expect(ids(), upTo(30));
    expect(now().hasMore, isTrue);

    server.offline = true;
    expect(await viewModel().loadMore(), isFalse);
    expect(ids(), upTo(30));
    expect(now().hasMore, isTrue);
    server.offline = false;
    expect(await viewModel().loadMore(), isTrue);
    expect(await viewModel().loadMore(), isTrue);
    expect(ids(), upTo(65));
    expect(now().hasMore, isFalse);
  });

  test('다시 읽으면 불러온 만큼 새로 보이고, 못 읽으면 보던 것을 둔다', () async {
    store(65);
    await open();
    await viewModel().loadMore();
    server.stored.removeWhere((c) => c['id'] == '45'); // 둘째 쪽의 대화를 지웠다
    expect(await viewModel().refresh(), isTrue);
    expect(ids(), hasLength(60));
    expect(ids(), isNot(contains('45')));
    server.offline = true;
    expect(await viewModel().refresh(), isFalse);
    expect(ids(), hasLength(60));
  });

  test('대화가 없는 것과 불러오지 못한 것은 다르다', () async {
    server.offline = true;
    await expectLater(open(), throwsException);
    server.offline = false;
    container.invalidate(pastConversationsViewModelProvider);
    expect((await open()).conversations, isEmpty);
  });

  test('제목은 한 줄의 글로만 보인다', () async {
    server.stored.add(
      conversationJson('c', {}, title: ' 털이\n\n\u202E빠져요\u0007 👨‍👩‍👧 '),
    );
    expect((await open()).conversations.single.title, '털이 빠져요 👨‍👩‍👧');
  });

  group('휴대폰에만 있는 대화', () {
    String log(List<(String, String)> messages) => jsonEncode([
          for (final (role, text) in messages)
            {'role': role, 'text': text, 'timestamp': '2026-02-20T10:00:00.000'},
        ]);

    test('내 새의 대화만 보내고, 보낸 것만 휴대폰에서 지운다', () async {
      SharedPreferences.setMockInitialValues({
        'chat_history_a': log([
          ('user', '질문'),
          ('assistant', '답'),
          ('user', '못 받은 질문'),
          ('assistant', 'AI 응답에 실패했어요. 잠시 후 다시 시도해 주세요.'),
          ('user', '마지막 질문'),
          ('assistant', ''),
        ]),
        'chat_history_b': log([('user', '연결이 끊겼다')]),
        'chat_history_c': '망가진 글',
        'chat_history_a+b': log([('user', '출시되지 않은 두 마리 대화')]),
        'chat_history_global': log([('user', '누구의 것인지 모른다')]),
        'chat_history_남의새': log([('user', '남의 대화')]),
      });
      final sent = <Map<String, dynamic>>[];
      var connected = false;
      final phone = PhoneConversations(
        send: (body) async {
          if (body['bird_id'] == 'b' && !connected) throw Exception('offline');
          sent.add(body);
        },
      );
      // 앱을 켤 때와 목록을 열 때가 겹쳐도 한 번만 보낸다.
      await Future.wait([phone.bring(['a', 'b', 'c']), phone.bring(['a', 'b', 'c'])]);
      final body = sent.single;
      expect(body['bird_id'], 'a');
      final messages = body['messages'] as List<Map<String, String>>;
      expect(
        [for (final m in messages) (m['role'], m['text'])],
        [('user', '질문'), ('assistant', '답'), ('user', '마지막 질문')],
      );
      expect(messages.first['sent_at'], endsWith('Z'));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('chat_history_a'), isFalse);
      expect(prefs.getKeys(), hasLength(5));

      connected = true;
      await phone.bring(['a', 'b', 'c']);
      expect(sent.map((s) => s['bird_id']), ['a', 'b']);
    });
  });
}
