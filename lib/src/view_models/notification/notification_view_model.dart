import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/notification.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/notification_repository.dart';
import '../base/user_scoped.dart';

/// 알림함과 종 아이콘의 안 읽음 점이 함께 쓰는 ViewModel.
///
/// build()에서 초기 목록을 `repo.fetch()`로 가져오고, 동시에 `repo.subscribe()`
/// (폴링 스트림)를 구독해 이후 값 변경을 state에 그대로 반영한다. 사용자가 바뀌면
/// 다시 만들어지고, 로그인 전에는 요청하지 않는다.
///
/// **폴링 실패 시 목록 유지 (F14):**
/// `NotificationService.subscribeToNotifications()`는 폴링 실패 시 아무것도
/// yield하지 않는다(빈 리스트를 흘리지 않음). 방어적으로 스트림 에러가 오더라도
/// `AsyncError.copyWithPrevious`로 마지막 목록을 유지한다 — 화면은
/// `valueOrNull`로 목록을 그리므로 일시적 네트워크 에러에 목록이 비워지지 않는다.
class NotificationViewModel extends AsyncNotifier<List<AppNotification>>
    with UserScoped<List<AppNotification>> {
  NotificationRepository get _repo => ref.read(notificationRepositoryProvider);

  /// 여기서 읽거나 지운 알림. 그 전에 출발한 조회가 늦게 도착해도 되돌아가지 않는다.
  final _read = <String>{};
  final _deleted = <String>{};

  @override
  Future<List<AppNotification>> build() async {
    final repo = _repo;
    _read.clear();
    _deleted.clear();

    final user = repo.currentUserId..addListener(forget);
    final opened = repo.openedFromPush..addListener(refresh);
    ref.onDispose(() {
      user.removeListener(forget);
      opened.removeListener(refresh);
    });
    if (user.value == null) return const [];

    // 구독은 build() 동기 구간에서 등록하되, 콜백에서의 state 대입은 build()의
    // 반환 Future가 완료된 "이후"에만 일어난다(폴링 간격이 최소 30초이므로 실제
    // 런타임에서는 항상 그렇다). onDispose로 재빌드/폐기 시 해제한다.
    final sub = repo.subscribe().listen(
      (list) {
        state = AsyncData(_withLocalChanges(list));
      },
      onError: (Object error, StackTrace stackTrace) {
        // 이전 목록을 유지한 채 에러만 표시한다.
        state = AsyncError<List<AppNotification>>(error, stackTrace)
            .copyWithPrevious(state);
      },
    );
    ref.onDispose(sub.cancel);

    return _withLocalChanges(await repo.fetch());
  }

  /// 푸시로 이미 연 알림은 읽음으로 바꾸고, 여기서 바꾼 것을 받은 목록에 덮는다.
  List<AppNotification> _withLocalChanges(List<AppNotification> fetched) {
    final opened = _repo.openedFromPush.value;
    for (final n in fetched) {
      if (!n.isRead && opened.contains(n.id) && _read.add(n.id)) {
        unawaited(_sendOpened(n.id));
      }
    }
    return [
      for (final n in fetched)
        if (!_deleted.contains(n.id))
          !n.isRead && _read.contains(n.id) ? n.copyWith(isRead: true) : n,
    ];
  }

  Future<void> _sendOpened(String id) async {
    try {
      await _repo.markAsRead(id);
    } catch (e) {
      _read.remove(id); // 다음에 목록을 받을 때 다시 보낸다.
      debugPrint('[Notification] mark opened failed: $e');
    }
  }

  /// 목록을 새로 받는다. 실패하면 보던 목록을 그대로 둔다.
  Future<void> refresh() async {
    final user = _repo.currentUserId.value;
    if (user == null || state.isLoading) return;
    try {
      final list = await _repo.fetch();
      if (_repo.currentUserId.value == user) {
        state = AsyncData(_withLocalChanges(list));
      }
    } catch (e) {
      debugPrint('[Notification] refresh failed: $e');
    }
  }

  /// 실패 시 롤백 대신 서버 최신 상태로 재조회.
  ///
  /// 재조회 자체도 실패하면(예: 네트워크 단절) 호출자에게 throw하지 않고
  /// 낙관적 갱신 이전 스냅샷(`fallback`)으로 되돌린다 — 화면 콜백이
  /// 2차 예외로 죽거나 목록이 비워지지 않게 한다.
  Future<void> _refetch(List<AppNotification> fallback) async {
    final user = _repo.currentUserId.value;
    List<AppNotification> list;
    try {
      list = _withLocalChanges(await _repo.fetch());
    } catch (_) {
      list = fallback;
    }
    if (_repo.currentUserId.value == user) state = AsyncData(list);
  }

  /// 낙관적 읽음 처리 — 실패 시 재조회.
  Future<void> markAsRead(String id) async {
    final current = state.valueOrNull;
    if (current == null) return;
    _read.add(id);
    state = AsyncData(_withLocalChanges(current));
    try {
      await _repo.markAsRead(id);
    } catch (_) {
      _read.remove(id);
      await _refetch(current);
    }
  }

  /// 낙관적 전체 읽음 처리 — 실패 시 재조회 후 rethrow(View가 알린다).
  Future<void> markAllAsRead() async {
    final current = state.valueOrNull;
    if (current == null) return;
    final unread = {
      for (final n in current)
        if (!n.isRead) n.id,
    };
    _read.addAll(unread);
    state = AsyncData(_withLocalChanges(current));
    try {
      await _repo.markAllAsRead();
    } catch (e) {
      _read.removeAll(unread);
      await _refetch(current);
      rethrow;
    }
  }

  /// 낙관적 삭제 — 실패 시 재조회(사실상 롤백) 후 rethrow(View가 알린다).
  Future<void> delete(String id) async {
    final current = state.valueOrNull;
    if (current == null) return;
    _deleted.add(id);
    state = AsyncData(_withLocalChanges(current));
    try {
      await _repo.delete(id);
    } catch (e) {
      _deleted.remove(id);
      await _refetch(current);
      rethrow;
    }
  }
}

final notificationViewModelProvider =
    AsyncNotifierProvider<NotificationViewModel, List<AppNotification>>(
        NotificationViewModel.new);

/// 읽지 않은 알림이 있는지. 종 아이콘의 점.
final hasUnreadNotificationsProvider = Provider<bool>(
  (ref) =>
      ref
          .watch(notificationViewModelProvider)
          .valueOrNull
          ?.any((n) => !n.isRead) ??
      false,
);
