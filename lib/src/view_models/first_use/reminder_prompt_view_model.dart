import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/first_use.dart';
import '../../models/notification_settings.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/first_use_repository.dart';
import '../../repositories/notification_settings_repository.dart';
import 'first_use_view_model.dart';

/// 기록한 뒤에 기록 알림을 권하는 일 (Figma S8). 값이 있으면 그 시간을 골라 둔 시트를 연다.
///
/// 휴대폰의 알림 권한은 이 시트에서 시간을 고른 뒤에만 묻는다. 시트는
/// `ReminderPromptHost`가 연다.
///
/// - 첫 사용 흐름: 첫 체중을 기록하면 권한과 관계없이 권한다. 답할 때까지 단계가 남는다.
/// - 이미 쓰던 사용자, 흐름을 건너뛴 사용자: 알림을 받을 수 없는 휴대폰에서 한 번만 권한다.
class ReminderPromptViewModel extends Notifier<TimeOfDay?> {
  /// 서버의 `DEFAULT_REMINDER_TIME`과 같다.
  static const _defaultTime = TimeOfDay(hour: 20, minute: 0);

  FirstUseRepository get _firstUse => ref.read(firstUseRepositoryProvider);
  NotificationSettingsRepository get _settings =>
      ref.read(notificationSettingsRepositoryProvider);

  @override
  TimeOfDay? build() => null;

  /// 기록을 마쳤다. 이어서 뜨는 시트가 없을 때, 마지막에 부른다.
  Future<void> afterRecord() async {
    ref.read(firstUseViewModelProvider.notifier).weightRecorded();
    if (state != null) return;
    if (ref.read(firstUseViewModelProvider) != null) return askInFlow();
    try {
      if (await _firstUse.reminderAsked() || !await _canTurnOn()) return;
      final settings = await _settings.fetch();
      if (settings.isOn(NotificationToggle.recordReminder)) {
        state = settings.reminderTime;
      }
    } catch (e) {
      // 권하지 못했으면 다음 기록 때 다시 본다.
      debugPrint('[ReminderPrompt] skipped: $e');
    }
  }

  /// 첫 사용 흐름이 알림 단계에서 멈춰 있으면 권한다.
  void askInFlow() {
    if (ref.read(firstUseViewModelProvider) == FirstUseStep.reminder) {
      state ??= _defaultTime;
    }
  }

  /// 물으면 켤 수 있는 휴대폰인지. 아이폰은 한 번 거절하면 다시 물을 수 없다.
  /// 안드로이드는 물은 적이 없어도 거절로 알려 준다.
  Future<bool> _canTurnOn() async => switch (await _settings.permission()) {
        PushPermission.granted => false,
        PushPermission.notAsked => true,
        PushPermission.denied =>
          defaultTargetPlatform == TargetPlatform.android,
      };

  /// [time]에 알림을 받는다. 시간을 저장한 뒤에 휴대폰의 권한을 묻는다.
  ///
  /// 저장하지 못하면 권한도 묻지 않고 예외를 던진다. 다음에 다시 권한다.
  Future<PushPermission> accept(TimeOfDay time) async {
    state = null;
    await _settings.update(
      NotificationSettingsChange(
        toggles: const {NotificationToggle.recordReminder: true},
        reminderTime: time,
      ),
    );
    final permission = await _settings.requestPermission();
    await _finish();
    return permission;
  }

  /// 받지 않기로 했다. 권한은 묻지 않는다. 나중에 알림 설정에서 켤 수 있다.
  Future<void> decline() {
    state = null;
    return _finish();
  }

  Future<void> _finish() =>
      ref.read(firstUseViewModelProvider.notifier).finishReminder();
}

final reminderPromptViewModelProvider =
    NotifierProvider<ReminderPromptViewModel, TimeOfDay?>(
  ReminderPromptViewModel.new,
);
