import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/friend.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/friend_repository.dart';
import '../notification/notification_view_model.dart';

/// 친구, 받은 요청, 차단한 사람. 로그인하지 않았으면 비어 있다.
///
/// 요청에는 프로필과 알림함 두 곳에서 답한다. 어디서 답하든 이 ViewModel을 거쳐
/// 두 곳을 함께 맞춘다.
class FriendsViewModel extends AsyncNotifier<Friends> {
  FriendRepository get _repo => ref.read(friendRepositoryProvider);
  int _requestId = 0;

  @override
  Future<Friends> build() async {
    final user = _repo.currentUserId..addListener(_userChanged);
    ref.onDispose(() {
      user.removeListener(_userChanged);
      _requestId++;
    });
    return user.value == null ? const Friends() : _repo.fetch();
  }

  /// 앞 사용자의 친구가 다음 사용자에게 잠깐이라도 보이지 않게 비우고 다시 읽는다.
  void _userChanged() {
    state = const AsyncLoading();
    ref.invalidateSelf();
  }

  /// 새로 받는다. 못 받으면 보던 값을 그대로 둔다.
  Future<void> refresh() async {
    if (state.isLoading || _repo.currentUserId.value == null) return;
    final request = ++_requestId;
    try {
      final friends = await _repo.fetch();
      if (request == _requestId) state = AsyncData(friends);
    } catch (e) {
      if (kDebugMode) debugPrint('[Friends] fetch failed: $e');
    }
  }

  /// 수락하고 새 친구를 돌려준다. 이미 답했거나 사라진 요청이면 null.
  Future<Friend?> accept(String requestId) => _answer(
        requestId,
        () => _repo.accept(requestId),
        (now, friend) => [...now.friends, friend],
      );

  /// 거절한다. 이미 답했거나 사라진 요청이어도 결과는 같다.
  Future<void> decline(String requestId) =>
      _answer(requestId, () => _repo.decline(requestId));

  /// 거절하고 차단한다. 그 사이 요청이 사라져 차단하지 못했으면 false.
  Future<bool> block(String requestId) async =>
      await _answer(requestId, () async {
        await _repo.block(requestId);
        return true;
      }) ??
      false;

  Future<void> unblock(String userId) async {
    await _repo.unblock(userId);
    _change((now) => Friends(
          friends: now.friends,
          requests: now.requests,
          blocked: [
            for (final person in now.blocked)
              if (person.id != userId) person,
          ],
        ));
  }

  /// 함께 연속 기록을 하자고 하거나, 친구의 요청을 수락한다. 바뀐 친구를 돌려준다.
  ///
  /// 아래 넷 모두 그사이 친구가 아니게 됐으면 목록에서 빼고 null이다.
  Future<Friend?> startTogether(String friendId) =>
      _act(friendId, _repo.startTogether);

  Future<Friend?> declineTogether(String friendId) =>
      _act(friendId, _repo.declineTogether);

  /// 콕 찌른다. 이미 보냈거나 친구가 기록했으면 [AlreadySentToday].
  Future<Friend?> poke(String friendId) => _act(friendId, _repo.poke);

  Future<Friend?> cheer(String friendId) => _act(friendId, _repo.cheer);

  /// 친구를 끊는다. 이미 끊겼어도 결과는 같다.
  Future<void> unfriend(String friendId) =>
      _act(friendId, (id) async {
        await _repo.unfriend(id);
        return null;
      });

  /// 끊고 차단한다. 그 사이 친구가 아니게 돼 차단하지 못했으면 false.
  Future<bool> blockFriend(String friendId) async {
    var blocked = false;
    await _act(friendId, (id) async {
      await _repo.blockFriend(id);
      blocked = true;
      return null;
    });
    return blocked;
  }

  /// [send]가 돌려준 친구로 바꾼다. null이면 목록에서 뺀다.
  Future<Friend?> _act(
    String friendId,
    Future<Friend?> Function(String friendId) send,
  ) async {
    Friend? result;
    try {
      result = await send(friendId);
    } on FriendNotFound {
      // 친구가 끊었거나 탈퇴했다.
    } on AlreadySentToday {
      unawaited(refresh()); // 왜 보낼 수 없는지 화면에 보이게 한다
      rethrow;
    }
    _change((now) => Friends(
          friends: [
            for (final friend in now.friends)
              if (friend.id != friendId) friend else ?result,
          ],
          requests: now.requests,
          blocked: now.blocked,
        ));
    // 서버가 알림함의 요청도 결과로 바꾸거나 지웠다.
    unawaited(ref.read(notificationViewModelProvider.notifier).refresh());
    return result;
  }

  Future<T?> _answer<T>(
    String requestId,
    Future<T> Function() send, [
    List<Friend> Function(Friends now, T result)? friendsAfter,
  ]) async {
    T? result;
    try {
      result = await send();
    } on FriendNotFound {
      // 다른 화면에서 먼저 답했거나 보낸 사람이 탈퇴했다.
    }
    _change((now) => Friends(
          friends: result == null || friendsAfter == null
              ? now.friends
              : friendsAfter(now, result),
          requests: [
            for (final request in now.requests)
              if (request.id != requestId) request,
          ],
          blocked: now.blocked,
        ));
    // 서버가 알림함의 요청도 결과로 바꾸거나 지웠다.
    unawaited(ref.read(notificationViewModelProvider.notifier).refresh());
    return result;
  }

  /// 바뀐 것을 바로 보여 준다. 그 전에 시작한 조회의 옛 답은 버리고 다시 받는다.
  void _change(Friends Function(Friends) change) {
    final now = state.valueOrNull;
    if (state.isLoading) {
      ref.invalidateSelf(); // 바뀌기 전에 출발한 첫 조회를 버린다
      return;
    }
    if (now != null) state = AsyncData(change(now));
    unawaited(refresh());
  }
}

final friendsViewModelProvider =
    AsyncNotifierProvider<FriendsViewModel, Friends>(FriendsViewModel.new);

/// 내 친구 코드 (`PERCH-7K2Q`). 로그인하지 않았으면 null.
class FriendCodeViewModel extends AsyncNotifier<String?> {
  FriendRepository get _repo => ref.read(friendRepositoryProvider);

  @override
  Future<String?> build() async {
    final user = _repo.currentUserId..addListener(_userChanged);
    ref.onDispose(() => user.removeListener(_userChanged));
    return user.value == null ? null : _repo.myCode();
  }

  void _userChanged() {
    state = const AsyncLoading();
    ref.invalidateSelf();
  }

  /// 못 받았을 때만 다시 받는다. 코드는 여기서만 바뀐다.
  void retryIfFailed() {
    if (state.hasError && !state.isLoading) ref.invalidateSelf();
  }

  /// 새 코드로 바꾼다. 하루 횟수를 넘으면 [FriendLimitReached].
  Future<void> change() async => state = AsyncData(await _repo.changeCode());
}

final friendCodeViewModelProvider =
    AsyncNotifierProvider<FriendCodeViewModel, String?>(
  FriendCodeViewModel.new,
);
