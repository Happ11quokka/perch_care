// 친구 목록과 요청에 답하기, 함께 기록·콕 찌르기·끊기, 코드로 찾기.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perch_care/src/models/friend.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/friend_repository.dart';
import 'package:perch_care/src/view_models/friend/friend_search_view_model.dart';
import 'package:perch_care/src/view_models/friend/friends_view_model.dart';
import 'package:perch_care/src/view_models/notification/notification_view_model.dart';

import '../../support/fake_friends.dart';

/// 응답을 붙잡아 두는 서버.
class _SlowFriends extends FakeFriends {
  final fetches = <Completer<Friends>>[];
  final searches = <String, Completer<FoundPerson>>{};
  bool slow = false;

  @override
  Future<Friends> fetch() =>
      slow ? (fetches..add(Completer())).last.future : super.fetch();

  @override
  Future<FoundPerson> search(String code) => slow
      ? (searches[code] = Completer<FoundPerson>()).future
      : super.search(code);
}

const _mina = Friend(id: 'mina', name: '미나', streak: 3);
const _request = PersonName(id: 'r1', name: '미나');

void main() {
  late _SlowFriends repo;
  late EmptyInbox inbox;
  late ProviderContainer container;

  setUp(() {
    repo = _SlowFriends();
    inbox = EmptyInbox();
    container = ProviderContainer(overrides: [
      friendRepositoryProvider.overrideWithValue(repo),
      notificationRepositoryProvider.overrideWithValue(inbox),
    ]);
    addTearDown(container.dispose);
  });

  Future<Friends> load() => container.read(friendsViewModelProvider.future);
  FriendsViewModel friends() =>
      container.read(friendsViewModelProvider.notifier);
  Friends shown() => container.read(friendsViewModelProvider).requireValue;

  group('요청에 답하기', () {
    setUp(() => repo.now = const Friends(requests: [_request]));

    test('수락하면 바로 친구가 되고 알림함도 다시 읽는다', () async {
      await container.read(notificationViewModelProvider.future);
      await load();
      expect((await friends().accept('r1'))?.id, 'mina');
      expect(shown().requests, isEmpty);
      expect(shown().friends.single.id, 'mina');
      await pumpEventQueue();
      expect(inbox.fetches, 2);
    });

    test('다른 곳에서 먼저 답한 요청은 오류 없이 사라진다', () async {
      await load();
      repo.now = const Friends(friends: [_mina]);
      expect(await friends().accept('r1'), isNull);
      expect(shown().requests, isEmpty);
      await pumpEventQueue();
      expect(shown().friends.single.id, 'mina');
      expect(await friends().block('r1'), isFalse);
    });

    test('실패하면 요청이 남는다', () async {
      await load();
      repo.error = Exception('offline');
      await expectLater(friends().accept('r1'), throwsException);
      await expectLater(friends().decline('r1'), throwsException);
      expect(shown().requests, hasLength(1));
    });

    test('답하기 전에 출발한 조회가 늦게 와도 요청이 되살아나지 않는다', () async {
      await load();
      final before = repo.now;
      repo.slow = true;
      unawaited(friends().refresh());
      await friends().decline('r1');
      repo.fetches.last.complete(repo.now);
      repo.fetches.first.complete(before);
      await pumpEventQueue();
      expect(shown().requests, isEmpty);
    });
  });

  group('친구 한 사람', () {
    setUp(() => repo.now = const Friends(friends: [_mina]));

    test('함께하자고 하면 기다리는 중이 되고, 친구의 요청이면 바로 시작한다', () async {
      await load();
      await friends().startTogether('mina');
      expect(shown().friends.single.together, FriendTogether.requested);
      expect(shown().togetherCount, 0);

      repo.now = Friends(
        friends: [changed(_mina, together: FriendTogether.received)],
      );
      await friends().refresh();
      await friends().startTogether('mina');
      expect(shown().togetherCount, 1);
    });

    test('그사이 친구가 기록했으면 까닭이 보이게 다시 받는다', () async {
      await load();
      repo.now = Friends(friends: [changed(_mina, recordedToday: true)]);
      await expectLater(
        friends().poke('mina'),
        throwsA(isA<AlreadySentToday>()),
      );
      await pumpEventQueue();
      expect(shown().friends.single.recordedToday, isTrue);
      expect((await friends().cheer('mina'))!.cheered, isTrue);
    });

    test('친구가 먼저 끊었으면 목록에서 사라진다', () async {
      await load();
      repo.now = const Friends();
      expect(await friends().cheer('mina'), isNull);
      expect(shown().friends, isEmpty);
      await friends().unfriend('mina');
      expect(await friends().blockFriend('mina'), isFalse);
    });

    test('끊으면 바로 사라지고, 실패하면 남는다', () async {
      await load();
      repo.error = Exception('offline');
      await expectLater(friends().unfriend('mina'), throwsException);
      expect(shown().friends, hasLength(1));

      repo.error = null;
      await friends().unfriend('mina');
      expect(shown().friends, isEmpty);
    });
  });

  test('다시 받지 못하면 보던 친구를 그대로 둔다', () async {
    repo.now = const Friends(friends: [_mina]);
    await load();
    repo.error = Exception('offline');
    await friends().refresh();
    expect(shown().friends, hasLength(1));
  });

  test('사용자가 바뀌면 앞 사용자의 친구와 코드를 보이지 않는다', () async {
    repo.now = const Friends(friends: [_mina]);
    container
      ..listen(friendsViewModelProvider, (_, _) {})
      ..listen(friendCodeViewModelProvider, (_, _) {});
    await load();
    await container.read(friendCodeViewModelProvider.future);
    repo
      ..slow = true
      ..user.value = 'user-b';
    expect(container.read(friendsViewModelProvider).valueOrNull, isNull);
    expect(container.read(friendCodeViewModelProvider).valueOrNull, isNull);

    repo.user.value = null;
    expect((await load()).friends, isEmpty);
    expect(await container.read(friendCodeViewModelProvider.future), isNull);
  });

  group('코드로 찾기', () {
    setUp(() => container.listen(friendSearchViewModelProvider, (_, _) {}));

    FriendSearchViewModel search() =>
        container.read(friendSearchViewModelProvider.notifier);
    AsyncValue<FriendSearch?> result() =>
        container.read(friendSearchViewModelProvider);

    test('네 글자를 다 적었을 때 한 번만 찾는다', () async {
      for (final text in [
        'P', 'PE', 'PER', 'PERC', 'PERCH', 'PERCH-', 'PERCH-7', //
        'PERCH-7K', 'PERCH-7K2', 'PERCH-7K2Q', 'perch-7k2q', ' 7k2q ',
      ]) {
        await search().typed(text);
      }
      expect(repo.searched, ['7K2Q']);
      expect(result().requireValue!.person, isNull);

      await search().typed('PERCH-7K2');
      expect(result().requireValue, isNull);
    });

    test('늦게 온 앞 코드의 답은 버린다', () async {
      repo.slow = true;
      unawaited(search().typed('AAAA'));
      unawaited(search().typed('BBBB'));
      repo.searches['BBBB']!.complete(
        const FoundPerson(name: '준호', relation: FriendRelation.none),
      );
      await pumpEventQueue();
      repo.searches['AAAA']!.complete(
        const FoundPerson(name: '미나', relation: FriendRelation.none),
      );
      await pumpEventQueue();
      expect(result().requireValue!.person!.name, '준호');
    });

    test('횟수를 넘은 것과 연결이 끊긴 것은 없는 코드와 다르다', () async {
      repo.error = const FriendLimitReached();
      await search().typed('AAAA');
      expect(result().error, isA<FriendLimitReached>());

      repo
        ..error = null
        ..codes['AAAA'] =
            const FoundPerson(name: '준호', relation: FriendRelation.none);
      await search().retry();
      expect(result().requireValue!.person!.name, '준호');
    });

    test('요청하면 보냄이 되고, 서로 요청했으면 바로 친구가 된다', () async {
      repo.codes['AAAA'] =
          const FoundPerson(name: '준호', relation: FriendRelation.none);
      await load();
      await search().typed('AAAA');
      expect(await search().request(), FriendRelation.requested);
      expect(result().requireValue!.person!.relation, FriendRelation.requested);

      repo
        ..afterRequest = FriendRelation.friend
        ..now = const Friends(friends: [_mina]);
      expect(await search().request(), FriendRelation.friend);
      await pumpEventQueue();
      expect(shown().friends, hasLength(1));
    });

    test('찾은 화면에서 상대의 요청을 수락한다', () async {
      repo
        ..now = const Friends(requests: [_request])
        ..codes['AAAA'] = const FoundPerson(
          name: '미나',
          relation: FriendRelation.received,
          requestId: 'r1',
        );
      await load();
      await search().typed('AAAA');
      expect((await search().accept())?.id, 'mina');
      expect(result().requireValue!.person!.relation, FriendRelation.friend);
      expect(shown().friends, hasLength(1));
    });
  });
}
