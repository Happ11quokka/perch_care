import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/friend.dart';
import '../../providers/repository_providers.dart';
import 'friends_view_model.dart';

/// 친구에게 보이는 것. 화면을 열 때마다 서버에서 새로 읽는다.
///
/// 바꾸면 바로 보이고 뒤에서 하나씩 차례로 저장한다. 저장하지 못하면 되돌리고 예외를 던진다.
class FriendSharingViewModel extends AutoDisposeAsyncNotifier<FriendSharing> {
  Future<void> _queue = Future.value();
  bool _disposed = false;

  @override
  Future<FriendSharing> build() {
    _disposed = false;
    ref.onDispose(() => _disposed = true);
    return ref.read(friendRepositoryProvider).sharing();
  }

  Future<void> setState(bool on) => _save(state: on);

  Future<void> setRecordedToday(bool on) => _save(recordedToday: on);

  Future<void> _save({bool? state, bool? recordedToday}) async {
    final repo = ref.read(friendRepositoryProvider);
    final friends = ref.read(friendsViewModelProvider.notifier);
    _show((now) => now.copyWith(state: state, recordedToday: recordedToday));
    final saving = _queue.then(
      (_) => repo.setSharing(state: state, recordedToday: recordedToday),
    );
    _queue = saving.then((_) {}, onError: (_) {});
    try {
      await saving;
    } catch (_) {
      _show((now) => now.copyWith(
            state: state == null ? null : !state,
            recordedToday: recordedToday == null ? null : !recordedToday,
          ));
      rethrow;
    }
    // 함께한 일수에 오늘이 들어가는지가 달라진다.
    if (recordedToday != null) unawaited(friends.refresh());
  }

  void _show(FriendSharing Function(FriendSharing now) change) {
    if (_disposed) return;
    if (state.valueOrNull case final now?) state = AsyncData(change(now));
  }
}

final friendSharingViewModelProvider =
    AsyncNotifierProvider.autoDispose<FriendSharingViewModel, FriendSharing>(
  FriendSharingViewModel.new,
);
