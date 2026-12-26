import 'package:flutter/foundation.dart';
import 'package:perch_care/src/models/friend.dart';
import 'package:perch_care/src/models/notification.dart';
import 'package:perch_care/src/repositories/friend_repository.dart';
import 'package:perch_care/src/repositories/notification_repository.dart';

/// 서버처럼 친구와 받은 요청을 들고 있다.
class FakeFriends implements FriendRepository {
  Friends now = const Friends();

  /// 있으면 모든 호출이 이것으로 실패한다.
  Object? error;

  /// 요청을 수락하면 생기는 친구.
  Friend accepted = const Friend(id: 'mina', name: '미나', streak: 1);

  /// 코드로 찾을 수 있는 사람. 네 글자로 찾는다.
  final codes = <String, FoundPerson>{};
  FriendRelation afterRequest = FriendRelation.requested;

  FriendSharing shared = const FriendSharing();

  String code = 'PERCH-7K2Q';
  final searched = <String>[];

  /// 요청에 답한 뒤에 부른다. 서버가 알림을 함께 바꾸는 것을 흉내 낸다.
  VoidCallback onAnswer = () {};

  final user = ValueNotifier<String?>('user-a');

  @override
  ValueListenable<String?> get currentUserId => user;

  void _check() {
    if (error case final error?) throw error;
  }

  PersonName _answer(String requestId) {
    _check();
    final request = now.requests.where((r) => r.id == requestId).firstOrNull;
    if (request == null) throw const FriendNotFound();
    now = Friends(
      friends: now.friends,
      requests: [...now.requests]..remove(request),
      blocked: now.blocked,
    );
    onAnswer();
    return request;
  }

  @override
  Future<Friends> fetch() async {
    _check();
    return now;
  }

  @override
  Future<String> myCode() async {
    _check();
    return code;
  }

  @override
  Future<String> changeCode() async {
    _check();
    return code = 'PERCH-NEW2';
  }

  @override
  Future<FoundPerson> search(String code) async {
    searched.add(code);
    _check();
    return codes[code] ?? (throw const FriendNotFound());
  }

  @override
  Future<FriendSharing> sharing() async {
    _check();
    return shared;
  }

  @override
  Future<FriendSharing> setSharing({bool? state, bool? recordedToday}) async {
    _check();
    return shared = shared.copyWith(state: state, recordedToday: recordedToday);
  }

  @override
  Future<FriendRelation> request(String code) async {
    _check();
    if (!codes.containsKey(code)) throw const FriendNotFound();
    return afterRequest;
  }

  @override
  Future<Friend> accept(String requestId) async {
    _answer(requestId);
    now = Friends(
      friends: [...now.friends, accepted],
      requests: now.requests,
      blocked: now.blocked,
    );
    return accepted;
  }

  @override
  Future<void> decline(String requestId) async => _answer(requestId);

  @override
  Future<void> block(String requestId) async {
    final request = _answer(requestId);
    now = Friends(
      friends: now.friends,
      requests: now.requests,
      blocked: [...now.blocked, request],
    );
  }

  Friend _set(String friendId, Friend? Function(Friend) change) {
    _check();
    final friend = now.friend(friendId);
    if (friend == null) throw const FriendNotFound();
    final after = change(friend);
    now = Friends(
      friends: [
        for (final f in now.friends)
          if (f.id != friendId) f else ?after,
      ],
      requests: now.requests,
      blocked: now.blocked,
    );
    onAnswer();
    return after ?? friend;
  }

  @override
  Future<Friend> startTogether(String friendId) async => _set(
        friendId,
        (f) => changed(
          f,
          together: f.together == FriendTogether.received
              ? FriendTogether.on
              : FriendTogether.requested,
        ),
      );

  @override
  Future<Friend> declineTogether(String friendId) async =>
      _set(friendId, (f) => changed(f, together: FriendTogether.none));

  @override
  Future<Friend> poke(String friendId) async => _set(
        friendId,
        (f) => f.poked || f.recordedToday != false
            ? throw const AlreadySentToday()
            : changed(f, poked: true),
      );

  @override
  Future<Friend> cheer(String friendId) async => _set(
        friendId,
        (f) => f.cheered
            ? throw const AlreadySentToday()
            : changed(f, cheered: true),
      );

  @override
  Future<void> unfriend(String friendId) async => _set(friendId, (_) => null);

  @override
  Future<void> blockFriend(String friendId) async {
    final friend = _set(friendId, (_) => null);
    now = Friends(
      friends: now.friends,
      requests: now.requests,
      blocked: [...now.blocked, PersonName(id: friend.id, name: friend.name)],
    );
  }

  @override
  Future<void> unblock(String userId) async {
    _check();
    now = Friends(
      friends: now.friends,
      requests: now.requests,
      blocked: [
        for (final person in now.blocked)
          if (person.id != userId) person,
      ],
    );
  }
}

/// 바뀐 칸만 다른 친구.
Friend changed(
  Friend friend, {
  FriendTogether? together,
  int? togetherDays,
  bool? poked,
  bool? cheered,
  bool? recordedToday,
}) =>
    Friend(
      id: friend.id,
      name: friend.name,
      streak: friend.streak,
      state: friend.state,
      recordedToday: recordedToday ?? friend.recordedToday,
      together: together ?? friend.together,
      togetherDays: togetherDays ?? friend.togetherDays,
      poked: poked ?? friend.poked,
      cheered: cheered ?? friend.cheered,
    );

/// 알림이 없는 알림함.
class EmptyInbox implements NotificationRepository {
  int fetches = 0;

  @override
  final currentUserId = ValueNotifier<String?>('user-a');
  @override
  final openedFromPush = ValueNotifier<Set<String>>(const {});
  @override
  Future<List<AppNotification>> fetch({
    int? limit,
    bool unreadOnly = false,
  }) async {
    fetches++;
    return const [];
  }

  @override
  Future<void> markAsRead(String id) async {}
  @override
  Future<void> markAllAsRead() async {}
  @override
  Future<void> delete(String id) async {}
  @override
  Stream<List<AppNotification>> subscribe() => const Stream.empty();
}
