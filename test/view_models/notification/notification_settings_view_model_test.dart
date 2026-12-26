import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/notification_settings.dart';
import 'package:perch_care/src/providers/locale_provider.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/notification_settings_repository.dart';
import 'package:perch_care/src/view_models/notification/notification_settings_view_model.dart';
import 'package:perch_care/src/view_models/notification/user_locale_sync.dart';

/// 서버처럼 바뀐 항목만 합쳐서 저장한다.
class _FakeRepository implements NotificationSettingsRepository {
  Map<String, dynamic> server = {
    'record_reminder': true,
    'reminder_time': '20:00',
    'friend_news': true,
    'together_streak': true,
    'answer_arrived': true,
    'weekly_summary': true,
    'marketing': false,
  };
  Completer<void>? hold;
  bool offline = false;
  String timezone = 'Asia/Seoul';
  PushPermission phone = PushPermission.granted;
  final locales = <(String, String)>[];
  int openedSettings = 0;

  @override
  final ValueNotifier<String?> currentUserId = ValueNotifier('a');

  @override
  Future<NotificationSettings> fetch() async =>
      NotificationSettings.fromJson(server);

  @override
  Future<NotificationSettings> update(NotificationSettingsChange change) async {
    final wait = hold;
    hold = null;
    await wait?.future;
    if (offline) throw Exception('offline');
    server = {...server, ...change.toJson()};
    return NotificationSettings.fromJson(server);
  }

  @override
  Future<String> deviceTimezone() async => timezone;

  @override
  Future<void> saveLocale({
    required String timezone,
    required String language,
  }) async {
    if (offline) throw Exception('offline');
    locales.add((timezone, language));
  }

  @override
  Future<PushPermission> permission() async => phone;

  @override
  Future<PushPermission> requestPermission() async =>
      phone = PushPermission.granted;

  @override
  Future<void> openPhoneSettings() async => openedSettings++;
}

Future<void> _settle() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void _returnToApp() {
  final binding = TestWidgetsFlutterBinding.instance;
  binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeRepository repo;
  late ProviderContainer container;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repo = _FakeRepository();
    container = ProviderContainer(overrides: [
      notificationSettingsRepositoryProvider.overrideWithValue(repo),
    ]);
    addTearDown(container.dispose);
  });

  group('알림 설정', () {
    late NotificationSettingsViewModel viewModel;

    NotificationSettings shown() =>
        container.read(notificationSettingsViewModelProvider).requireValue;

    setUp(() async {
      container.listen(notificationSettingsViewModelProvider, (_, __) {});
      await container.read(notificationSettingsViewModelProvider.future);
      viewModel =
          container.read(notificationSettingsViewModelProvider.notifier);
    });

    test('바꾸면 저장을 기다리지 않고 보인다', () async {
      repo.hold = Completer();
      final hold = repo.hold!;
      final saving = viewModel.setToggle(NotificationToggle.marketing, true);
      expect(shown().isOn(NotificationToggle.marketing), isTrue);
      expect(repo.server['marketing'], isFalse);

      hold.complete();
      await saving;
      expect(shown().isOn(NotificationToggle.marketing), isTrue);
      expect(repo.server['marketing'], isTrue);
    });

    test('시간을 분까지 저장한다', () async {
      await viewModel.setReminderTime(const TimeOfDay(hour: 7, minute: 5));
      expect(repo.server['reminder_time'], '07:05');
      expect(shown().reminderTime, const TimeOfDay(hour: 7, minute: 5));
    });

    test('저장하지 못하면 되돌리고 알린다', () async {
      repo.offline = true;
      await expectLater(
        viewModel.setToggle(NotificationToggle.friendNews, false),
        throwsException,
      );
      expect(shown().isOn(NotificationToggle.friendNews), isTrue);
    });

    test('이어서 바꾼 항목은 앞의 응답이나 실패에 되돌아가지 않는다', () async {
      final hold = repo.hold = Completer();
      final first = viewModel.setToggle(NotificationToggle.friendNews, false);
      final second =
          viewModel.setToggle(NotificationToggle.weeklySummary, false);
      await _settle();

      final failed = expectLater(first, throwsException);
      hold.completeError(Exception('timeout'));
      await failed;
      expect(shown().isOn(NotificationToggle.friendNews), isTrue);
      expect(shown().isOn(NotificationToggle.weeklySummary), isFalse);

      await second;
      expect(shown().isOn(NotificationToggle.weeklySummary), isFalse);
      expect(repo.server['weekly_summary'], isFalse);
      expect(repo.server['friend_news'], isTrue);
    });
  });

  group('휴대폰 알림 권한', () {
    Future<PushPermission> permission() {
      container.listen(pushPermissionViewModelProvider, (_, __) {});
      return container.read(pushPermissionViewModelProvider.future);
    }

    test('거절했으면 휴대폰 설정을 열고, 켜고 돌아오면 반영한다', () async {
      repo.phone = PushPermission.denied;
      expect(await permission(), PushPermission.denied);

      await container.read(pushPermissionViewModelProvider.notifier).turnOn();
      expect(repo.openedSettings, 1);

      repo.phone = PushPermission.granted;
      _returnToApp();
      expect(await permission(), PushPermission.granted);
    });

    test('아직 묻지 않았으면 권한 창을 띄운다', () async {
      repo.phone = PushPermission.notAsked;
      expect(await permission(), PushPermission.notAsked);

      await container.read(pushPermissionViewModelProvider.notifier).turnOn();
      expect(repo.openedSettings, 0);
      expect(await permission(), PushPermission.granted);
    });
  });

  group('시간대와 언어 알리기', () {
    setUp(() async {
      await LocaleProvider.instance.setLocale(const Locale('ko'));
      addTearDown(() => LocaleProvider.instance.setLocale(null));
    });

    Future<void> start() async {
      container.read(userLocaleSyncProvider);
      await _settle();
    }

    test('시작할 때 보내고, 바뀐 것이 없으면 다시 보내지 않는다', () async {
      await start();
      _returnToApp();
      await _settle();
      expect(repo.locales, [('Asia/Seoul', 'ko')]);
    });

    test('언어를 바꾸거나 다른 시간대로 옮기거나 사용자가 바뀌면 보낸다', () async {
      await start();
      await container
          .read(localeNotifierProvider.notifier)
          .setLocale(const Locale('en'));
      await _settle();
      repo.timezone = 'America/New_York';
      _returnToApp();
      await _settle();
      repo.currentUserId.value = 'b';
      await _settle();
      expect(repo.locales, [
        ('Asia/Seoul', 'ko'),
        ('Asia/Seoul', 'en'),
        ('America/New_York', 'en'),
        ('America/New_York', 'en'),
      ]);
    });

    test('실패하면 앱으로 돌아왔을 때 다시 보낸다', () async {
      repo.offline = true;
      await start();
      expect(repo.locales, isEmpty);

      repo.offline = false;
      _returnToApp();
      await _settle();
      expect(repo.locales, [('Asia/Seoul', 'ko')]);
    });

    test('로그인하지 않았으면 보내지 않는다', () async {
      repo.currentUserId.value = null;
      await start();
      expect(repo.locales, isEmpty);
    });
  });
}
