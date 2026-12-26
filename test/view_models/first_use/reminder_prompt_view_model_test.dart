// 휴대폰의 알림 권한을 언제 묻는지: 기록한 뒤, 이유를 설명하고, 시간을 고른 다음에만.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:perch_care/src/models/first_use.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/notification_settings_repository.dart';
import 'package:perch_care/src/view_models/first_use/first_use_view_model.dart';
import 'package:perch_care/src/view_models/first_use/reminder_prompt_view_model.dart';

import '../../screens/support/first_use_fakes.dart';

void main() {
  const evening = TimeOfDay(hour: 20, minute: 0);
  const morning = TimeOfDay(hour: 9, minute: 0);

  late FakeFirstUseRepository firstUse;
  late FakeNotificationSettingsRepository settings;
  late ProviderContainer container;

  setUp(() {
    firstUse = FakeFirstUseRepository();
    settings = FakeNotificationSettingsRepository();
    container = ProviderContainer(overrides: [
      firstUseRepositoryProvider.overrideWithValue(firstUse),
      notificationSettingsRepositoryProvider.overrideWithValue(settings),
    ]);
    addTearDown(container.dispose);
  });
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  ReminderPromptViewModel viewModel() =>
      container.read(reminderPromptViewModelProvider.notifier);
  TimeOfDay? asking() => container.read(reminderPromptViewModelProvider);
  FirstUseStep? step() => container.read(firstUseViewModelProvider);

  group('첫 사용 흐름', () {
    setUp(() => container
        .read(firstUseViewModelProvider.notifier)
        .start(FirstUseStep.weight));

    test('첫 체중 뒤에 권하고, 시간을 저장한 다음에 권한을 묻는다', () async {
      viewModel().askInFlow();
      expect(asking(), isNull); // 아직 기록하지 않았다

      await viewModel().afterRecord();
      expect(asking(), evening);
      expect(settings.log, isEmpty);

      expect(await viewModel().accept(morning), PushPermission.granted);
      expect(settings.log, ['save', 'permission']);
      expect(settings.time, morning);
      expect(step(), isNull);
      expect(asking(), isNull);
    });

    test('이미 허용한 휴대폰에서도 시간은 묻는다', () async {
      settings.phone = PushPermission.granted;
      await viewModel().afterRecord();
      expect(asking(), evening);
    });

    test('나중에를 고르면 권한을 묻지 않고 흐름이 끝난다', () async {
      await viewModel().afterRecord();
      await viewModel().decline();
      expect(settings.log, isEmpty);
      expect((step(), asking(), firstUse.asked), (null, null, true));

      await viewModel().afterRecord();
      expect(asking(), isNull);
    });

    test('시간을 저장하지 못하면 권한도 묻지 않고, 다음에 다시 권한다', () async {
      settings.offline = true;
      await viewModel().afterRecord();
      await expectLater(viewModel().accept(morning), throwsException);
      expect(settings.log, isEmpty);
      expect(step(), FirstUseStep.reminder);

      viewModel().askInFlow();
      expect(asking(), evening);
    });
  });

  group('이미 쓰던 사용자', () {
    test('물은 적 없는 휴대폰에서 기록하면 한 번만, 쓰던 시간으로 권한다', () async {
      settings.time = morning;
      await viewModel().afterRecord();
      expect(asking(), morning);
      await viewModel().decline();
      await viewModel().afterRecord();
      expect(asking(), isNull);
    });

    test('이미 허용했거나 기록 알림을 껐으면 권하지 않는다', () async {
      settings.phone = PushPermission.granted;
      await viewModel().afterRecord();
      expect(asking(), isNull);

      settings
        ..phone = PushPermission.notAsked
        ..reminderOn = false;
      await viewModel().afterRecord();
      expect(asking(), isNull);
    });

    test('거절한 아이폰에서는 권하지 않는다. 안드로이드는 물은 적 없는 것과 구분되지 않아 권한다',
        () async {
      settings.phone = PushPermission.denied;
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      await viewModel().afterRecord();
      expect(asking(), isNull);

      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      await viewModel().afterRecord();
      expect(asking(), evening);
    });

    test('설정을 읽지 못하면 넘어가고 다음 기록 때 다시 본다', () async {
      settings.offline = true;
      await viewModel().afterRecord();
      expect(asking(), isNull);
      settings.offline = false;
      await viewModel().afterRecord();
      expect(asking(), evening);
    });
  });
}
