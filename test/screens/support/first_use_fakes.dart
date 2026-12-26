import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show TimeOfDay;

import 'package:perch_care/src/models/first_use.dart';
import 'package:perch_care/src/models/notification_settings.dart';
import 'package:perch_care/src/repositories/first_use_repository.dart';
import 'package:perch_care/src/repositories/notification_settings_repository.dart';

/// 서버처럼 한 단계씩 나아간다.
class FakeFirstUseRepository implements FirstUseRepository {
  FakeFirstUseRepository({this.step, this.asked = false, this.socialName});

  FirstUseStep? step;
  bool asked;
  String? socialName;
  bool offline = false;

  TermsConsent? consent;
  String? nickname;

  @override
  Future<FirstUseStep?> nextStep() async => step;

  @override
  Future<void> remember(FirstUseStep? step) async => this.step = step;

  @override
  Future<FirstUseStep?> agreeToTerms(TermsConsent consent) async {
    if (offline) throw Exception('offline');
    this.consent = consent;
    return step = FirstUseStep.nickname;
  }

  /// 다시 동의한 뒤에 이어질 단계.
  FirstUseStep? afterReagree;

  @override
  Future<FirstUseStep?> reagree(TermsConsent consent) async {
    if (offline) throw Exception('offline');
    this.consent = consent;
    return step = afterReagree;
  }

  @override
  Future<String?> suggestedNickname() async => socialName;

  @override
  Future<FirstUseStep?> saveNickname(String nickname) async {
    if (offline) throw Exception('offline');
    this.nickname = nickname;
    return step = FirstUseStep.bird;
  }

  @override
  Future<bool> reminderAsked() async => asked;

  @override
  Future<void> finishReminder({required bool inFlow}) async {
    asked = true;
    step = null;
  }
}

/// [phone]은 지금 권한, [answer]는 권한 창에서 고를 답.
class FakeNotificationSettingsRepository
    implements NotificationSettingsRepository {
  FakeNotificationSettingsRepository({
    this.phone = PushPermission.notAsked,
    this.answer = PushPermission.granted,
    this.reminderOn = true,
  });

  PushPermission phone;
  PushPermission answer;
  bool reminderOn;
  TimeOfDay time = const TimeOfDay(hour: 20, minute: 0);
  bool offline = false;

  /// 일어난 순서. 권한 창은 설명한 뒤에만 떠야 한다.
  final log = <String>[];

  NotificationSettings get _settings => NotificationSettings(
        enabled: {if (reminderOn) NotificationToggle.recordReminder},
        reminderTime: time,
      );

  @override
  final ValueNotifier<String?> currentUserId = ValueNotifier('a');

  @override
  Future<NotificationSettings> fetch() async {
    if (offline) throw Exception('offline');
    return _settings;
  }

  @override
  Future<NotificationSettings> update(NotificationSettingsChange change) async {
    if (offline) throw Exception('offline');
    log.add('save');
    final saved = _settings.apply(change);
    reminderOn = saved.isOn(NotificationToggle.recordReminder);
    time = saved.reminderTime;
    return saved;
  }

  @override
  Future<PushPermission> permission() async => phone;

  @override
  Future<PushPermission> requestPermission() async {
    log.add('permission');
    return phone = answer;
  }

  @override
  Future<String> deviceTimezone() async => 'Asia/Seoul';

  @override
  Future<void> saveLocale({
    required String timezone,
    required String language,
  }) async {}

  @override
  Future<void> openPhoneSettings() async {}
}
