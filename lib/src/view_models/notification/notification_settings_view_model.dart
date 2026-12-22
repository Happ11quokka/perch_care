import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/notification_settings.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/notification_settings_repository.dart';

/// 알림 설정. 화면을 열 때마다 서버에서 새로 읽는다.
///
/// 바꾸면 바로 보이고 뒤에서 하나씩 차례로 저장한다. 저장하지 못한 항목만 되돌리고
/// 예외를 던진다.
class NotificationSettingsViewModel
    extends AutoDisposeAsyncNotifier<NotificationSettings> {
  late NotificationSettings _saved;
  final _pending = <NotificationSettingsChange>[];
  Future<void> _queue = Future.value();
  bool _disposed = false;

  @override
  Future<NotificationSettings> build() async {
    // 다시 읽을 때도 같은 객체로 build가 돈다.
    _disposed = false;
    ref.onDispose(() => _disposed = true);
    return _saved =
        await ref.read(notificationSettingsRepositoryProvider).fetch();
  }

  Future<void> setToggle(NotificationToggle toggle, bool on) =>
      _save(NotificationSettingsChange(toggles: {toggle: on}));

  Future<void> setReminderTime(TimeOfDay time) =>
      _save(NotificationSettingsChange(reminderTime: time));

  Future<void> _save(NotificationSettingsChange change) async {
    final repo = ref.read(notificationSettingsRepositoryProvider);
    _pending.add(change);
    _show();
    final result = _queue.then((_) => repo.update(change));
    _queue = result.then((_) {}, onError: (_) {});
    try {
      _saved = await result;
    } finally {
      _pending.remove(change);
      _show();
    }
  }

  void _show() {
    if (_disposed) return;
    state = AsyncData(_pending.fold(_saved, (s, change) => s.apply(change)));
  }
}

final notificationSettingsViewModelProvider = AsyncNotifierProvider.autoDispose<
    NotificationSettingsViewModel, NotificationSettings>(
  NotificationSettingsViewModel.new,
);

/// 휴대폰의 알림 권한. 휴대폰 설정에 다녀오면 다시 확인한다.
class PushPermissionViewModel extends AutoDisposeAsyncNotifier<PushPermission> {
  NotificationSettingsRepository get _repo =>
      ref.read(notificationSettingsRepositoryProvider);

  @override
  Future<PushPermission> build() {
    final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
    ref.onDispose(lifecycle.dispose);
    return _repo.permission();
  }

  /// 아직 묻지 않았으면 권한 창을 띄우고, 거절했으면 휴대폰 설정을 연다.
  Future<void> turnOn() async {
    if (state.valueOrNull == PushPermission.denied) {
      await _repo.openPhoneSettings();
    } else {
      final link = ref.keepAlive();
      state = await AsyncValue.guard(_repo.requestPermission);
      link.close();
    }
  }
}

final pushPermissionViewModelProvider = AsyncNotifierProvider.autoDispose<
    PushPermissionViewModel, PushPermission>(PushPermissionViewModel.new);
