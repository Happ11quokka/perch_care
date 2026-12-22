import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/friend.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/friend_repository.dart';
import 'friends_view_model.dart';

/// 코드로 찾은 결과. [person]이 null이면 그 코드로 찾을 수 없다.
class FriendSearch {
  const FriendSearch(this.code, this.person);

  final String code;
  final FoundPerson? person;
}

/// 친구 코드로 찾기. null이면 아직 찾지 않았다.
///
/// 횟수를 넘으면 오류가 [FriendLimitReached]다.
class FriendSearchViewModel extends AutoDisposeNotifier<AsyncValue<FriendSearch?>> {
  FriendRepository get _repo => ref.read(friendRepositoryProvider);

  /// 지금 입력한 코드. 늦게 온 앞 코드의 답을 버린다.
  String? _code;
  bool _disposed = false;

  @override
  AsyncValue<FriendSearch?> build() {
    ref.onDispose(() => _disposed = true);
    return const AsyncData(null);
  }

  /// 입력이 바뀔 때마다 부른다. 네 글자가 되면 한 번만 찾는다.
  Future<void> typed(String text) async {
    final code = parseFriendCode(text);
    if (code == _code) return;
    _code = code;
    if (code == null) {
      state = const AsyncData(null);
    } else {
      await _search(code);
    }
  }

  /// 연결이 끊겼던 코드를 다시 찾는다.
  Future<void> retry() async {
    if (_code case final code?) await _search(code);
  }

  Future<void> _search(String code) async {
    state = const AsyncLoading();
    AsyncValue<FriendSearch?> result;
    try {
      result = AsyncData(FriendSearch(code, await _repo.search(code)));
    } on FriendNotFound {
      result = AsyncData(FriendSearch(code, null));
    } catch (e, stack) {
      result = AsyncError(e, stack);
    }
    if (_isCurrent(code)) state = result;
  }

  /// 찾은 사람에게 요청하고 그 뒤의 관계를 돌려준다. 그 사이 찾을 수 없게 됐으면 null.
  Future<FriendRelation?> request() async {
    final search = state.valueOrNull;
    final person = search?.person;
    if (search == null || person == null) return null;
    final friends = ref.read(friendsViewModelProvider.notifier);
    FriendRelation? relation;
    try {
      relation = await _repo.request(search.code);
    } on FriendNotFound {
      // 코드를 바꿨거나 탈퇴했다.
    }
    if (relation == FriendRelation.friend) unawaited(friends.refresh());
    _show(search.code, relation == null ? null : person.withRelation(relation));
    return relation;
  }

  /// 상대가 먼저 보낸 요청을 수락한다. 요청이 사라졌으면 다시 찾고 null.
  Future<Friend?> accept() async {
    final search = state.valueOrNull;
    final person = search?.person;
    final requestId = person?.requestId;
    if (search == null || person == null || requestId == null) return null;
    final friend =
        await ref.read(friendsViewModelProvider.notifier).accept(requestId);
    if (friend != null) {
      _show(search.code, person.withRelation(FriendRelation.friend));
    } else if (_isCurrent(search.code)) {
      await _search(search.code);
    }
    return friend;
  }

  bool _isCurrent(String code) => !_disposed && _code == code;

  void _show(String code, FoundPerson? person) {
    if (_isCurrent(code)) state = AsyncData(FriendSearch(code, person));
  }
}

final friendSearchViewModelProvider = NotifierProvider.autoDispose<
    FriendSearchViewModel, AsyncValue<FriendSearch?>>(FriendSearchViewModel.new);
