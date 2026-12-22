import 'package:flutter/material.dart' show TimeOfDay;

import '../data/terms_content.dart';

/// 켜고 끌 수 있는 알림 종류. [key]는 서버 항목 이름이다.
enum NotificationToggle {
  recordReminder('record_reminder'),
  friendNews('friend_news'),
  togetherStreak('together_streak'),
  answerArrived('answer_arrived'),
  weeklySummary('weekly_summary'),
  marketing('marketing');

  const NotificationToggle(this.key);

  final String key;
}

/// 사용자의 알림 설정.
class NotificationSettings {
  const NotificationSettings({required this.enabled, required this.reminderTime});

  factory NotificationSettings.fromJson(Map<String, dynamic> json) {
    final [hour, minute, ...] = (json['reminder_time'] as String).split(':');
    return NotificationSettings(
      enabled: {
        for (final toggle in NotificationToggle.values)
          if (json[toggle.key] as bool) toggle,
      },
      reminderTime: TimeOfDay(hour: int.parse(hour), minute: int.parse(minute)),
    );
  }

  final Set<NotificationToggle> enabled;
  final TimeOfDay reminderTime;

  bool isOn(NotificationToggle toggle) => enabled.contains(toggle);

  NotificationSettings apply(NotificationSettingsChange change) =>
      NotificationSettings(
        enabled: {
          for (final toggle in NotificationToggle.values)
            if (change.toggles[toggle] ?? isOn(toggle)) toggle,
        },
        reminderTime: change.reminderTime ?? reminderTime,
      );
}

/// 바꿀 항목만 담는다.
class NotificationSettingsChange {
  const NotificationSettingsChange({this.toggles = const {}, this.reminderTime});

  final Map<NotificationToggle, bool> toggles;
  final TimeOfDay? reminderTime;

  Map<String, dynamic> toJson() => {
        for (final MapEntry(:key, :value) in toggles.entries) key.key: value,
        // 소식 수신은 동의라서 어느 글에 답했는지도 남긴다.
        if (toggles.containsKey(NotificationToggle.marketing))
          'marketing_version': TermsContent.version,
        if (reminderTime case final time?)
          'reminder_time': '${time.hour.toString().padLeft(2, '0')}:'
              '${time.minute.toString().padLeft(2, '0')}',
      };
}
