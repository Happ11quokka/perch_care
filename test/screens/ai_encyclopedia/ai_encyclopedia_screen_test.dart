// 앵박사 대화는 받은 새의 대화를 열고, 첫 화면에서 넘긴 질문을 한 번 보낸다.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/models/ai_quota.dart';
import 'package:perch_care/src/models/chat_message.dart';
import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/providers/service_providers.dart';
import 'package:perch_care/src/repositories/ai_quota_repository.dart';
import 'package:perch_care/src/repositories/chat_repository.dart';
import 'package:perch_care/src/screens/ai_encyclopedia/ai_encyclopedia_screen.dart';
import 'package:perch_care/src/services/api/api_client.dart';
import 'package:perch_care/src/services/storage/local_image_storage_service.dart';
import 'package:perch_care/src/view_models/pet/pet_list_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ChatMock extends Mock implements ChatRepository {}

class _ImageMock extends Mock implements LocalImageStorageService {}

Pet _pet(String id) => Pet(
      id: id,
      userId: 'test-user',
      name: 'Bird $id',
      species: 'bird',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

class _PetsFixture extends PetListViewModel {
  @override
  Future<List<Pet>> build() async => [_pet('a'), _pet('b')];
}

class _QuotaFixture implements AiQuotaRepository {
  int remaining = 27;

  @override
  Future<AiQuota> fetch() async => AiQuota(
        questions: MonthlyLimit(limit: 30, remaining: remaining),
        photos: const MonthlyLimit(limit: 10, remaining: 10),
        resetsAt: DateTime(2027),
      );
}

ChatMessage _userMessage(String text) => ChatMessage(
      role: MessageRole.user,
      text: text,
      timestamp: DateTime(2026),
    );

class _Harness {
  _Harness() {
    when(
      () => images.getImage(
        ownerType: any(named: 'ownerType'),
        ownerId: any(named: 'ownerId'),
      ),
    ).thenAnswer((_) async => null);
    when(() => chat.loadConversation(any()))
        .thenAnswer((_) async => const ConversationLoad(messages: []));
    when(() => chat.saveLocal(any(), any())).thenAnswer((_) async {});
    when(
      () => chat.createSession(
        petId: any(named: 'petId'),
        firstMessage: any(named: 'firstMessage'),
      ),
    ).thenAnswer((_) async => null);
    answerWith(() => Stream.fromIterable(['답이에요']));
    container = ProviderContainer(
      overrides: [
        chatRepositoryProvider.overrideWithValue(chat),
        localImageStorageServiceProvider.overrideWithValue(images),
        aiQuotaRepositoryProvider.overrideWithValue(quota),
        petListViewModelProvider.overrideWith(_PetsFixture.new),
      ],
    );
  }

  final chat = _ChatMock();
  final images = _ImageMock();
  late final ProviderContainer container;

  final quota = _QuotaFixture();

  void answerWith(Stream<String> Function() stream) => when(
        () => chat.streamAnswer(
          query: any(named: 'query'),
          history: any(named: 'history'),
          petId: any(named: 'petId'),
          petProfileContext: any(named: 'petProfileContext'),
        ),
      ).thenAnswer((_) => stream());

  /// 보낸 질문들의 (질문, 새, 새 정보).
  List<Object?> sent() => verify(
        () => chat.streamAnswer(
          query: captureAny(named: 'query'),
          history: any(named: 'history'),
          petId: captureAny(named: 'petId'),
          petProfileContext: captureAny(named: 'petProfileContext'),
        ),
      ).captured;

  Widget app(List<String> birdIds, {String? question}) => UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          locale: const Locale('ko'),
          supportedLocales: const [Locale('ko'), Locale('en'), Locale('zh')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: AIEncyclopediaScreen(birdIds: birdIds, question: question),
        ),
      );

  Future<void> dispose(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
  }
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() {
    registerFallbackValue(<ChatMessage>[]);
  });

  setUp(() {
    // 코치마크는 이미 본 상태로 두어 대화 로드 동작만 검증한다.
    SharedPreferences.setMockInitialValues({'coach_mark_seen_chatbot': true});
  });

  testWidgets('한 마리의 대화를 이어서 열고 받은 질문을 한 번 보낸다', (tester) async {
    final h = _Harness();
    when(() => h.chat.loadConversation('a')).thenAnswer(
      (_) async => ConversationLoad(messages: [_userMessage('지난 질문')]),
    );
    await tester.pumpWidget(h.app(['a'], question: '기운이 없어요'));
    await _settle(tester);

    expect(find.text('지난 질문'), findsOneWidget);
    expect(find.text('기운이 없어요'), findsOneWidget);
    final [query, petId, profile as String] = h.sent();
    expect((query, petId), ('기운이 없어요', 'a'));
    expect(profile, contains('Bird a'));
    expect(profile, isNot(contains('Bird b')));

    await h.dispose(tester);
  });

  testWidgets('두 마리면 한 마리의 기록으로 답하지 않게 새를 하나로 보내지 않는다', (
    tester,
  ) async {
    final h = _Harness();
    await tester.pumpWidget(h.app(['b', 'a'], question: '둘 다 재채기를 해요'));
    await _settle(tester);

    verify(() => h.chat.loadConversation('a+b')).called(1);
    final [_, petId, profile as String] = h.sent();
    expect(petId, isNull);
    expect(profile, allOf(contains('Bird a'), contains('Bird b')));
    verifyNever(
      () => h.chat.createSession(
        petId: any(named: 'petId'),
        firstMessage: any(named: 'firstMessage'),
      ),
    );
    await h.dispose(tester);
  });

  testWidgets('한도에 도달하면 다시 쓸 수 있는 날을 알린다', (tester) async {
    final h = _Harness()..quota.remaining = 0;
    h.answerWith(
      () => Stream.error(ApiException(statusCode: 429, message: '')),
    );
    await tester.pumpWidget(h.app(['a'], question: '질문'));
    await _settle(tester);

    expect(find.textContaining('30번', findRichText: true), findsOneWidget);
    expect(find.textContaining('1월 1일', findRichText: true), findsOneWidget);
    await h.dispose(tester);
  });

  testWidgets('답을 받는 중에 나가면 거기까지 저장한다', (tester) async {
    final h = _Harness();
    final answer = StreamController<String>();
    addTearDown(answer.close);
    h.answerWith(() => answer.stream);
    await tester.pumpWidget(h.app(['a'], question: '질문'));
    await _settle(tester);
    answer.add('여기까지');
    await _settle(tester);
    await h.dispose(tester);

    final saved = verify(() => h.chat.saveLocal('a', captureAny()))
        .captured
        .last as List<ChatMessage>;
    expect([for (final m in saved) m.text], ['질문', '여기까지']);
  });
}
