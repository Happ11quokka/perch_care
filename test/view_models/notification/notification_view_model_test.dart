import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:perch_care/src/models/notification.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/notification_repository.dart';
import 'package:perch_care/src/view_models/notification/notification_view_model.dart';

class MockNotificationRepository extends Mock implements NotificationRepository {}

AppNotification _notif(String id, {bool isRead = false}) => AppNotification(
      id: id,
      userId: 'u1',
      title: 'title-$id',
      message: 'message-$id',
      timestamp: DateTime(2026, 1, 1),
      isRead: isRead,
    );

ProviderContainer _container(NotificationRepository repo) {
  final container = ProviderContainer(overrides: [
    notificationRepositoryProvider.overrideWithValue(repo),
  ]);
  addTearDown(container.dispose);
  return container;
}

/// 대기 중인 마이크로태스크/타이머(스트림 emit 등)를 흘려보낸다.
Future<void> _flush() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  late MockNotificationRepository repo;
  late ValueNotifier<String?> user;
  late ValueNotifier<Set<String>> openedFromPush;

  setUp(() {
    repo = MockNotificationRepository();
    user = ValueNotifier('u1');
    openedFromPush = ValueNotifier(const {});
    when(() => repo.currentUserId).thenReturn(user);
    when(() => repo.openedFromPush).thenReturn(openedFromPush);
  });

  test('build fetches initial list from repository', () async {
    when(() => repo.fetch())
        .thenAnswer((_) async => [_notif('n1'), _notif('n2')]);
    when(() => repo.subscribe())
        .thenAnswer((_) => const Stream<List<AppNotification>>.empty());

    final container = _container(repo);
    final state = await container.read(notificationViewModelProvider.future);

    expect(state, hasLength(2));
    verify(() => repo.fetch()).called(1);
  });

  test('markAsRead optimistically marks item read then persists', () async {
    when(() => repo.fetch())
        .thenAnswer((_) async => [_notif('n1'), _notif('n2')]);
    when(() => repo.subscribe())
        .thenAnswer((_) => const Stream<List<AppNotification>>.empty());
    when(() => repo.markAsRead('n1')).thenAnswer((_) async {});

    final container = _container(repo);
    await container.read(notificationViewModelProvider.future);
    final vm = container.read(notificationViewModelProvider.notifier);

    await vm.markAsRead('n1');

    final state = container.read(notificationViewModelProvider).value!;
    expect(state.firstWhere((n) => n.id == 'n1').isRead, isTrue);
    verify(() => repo.markAsRead('n1')).called(1);
  });

  test('markAsRead re-fetches on repository failure', () async {
    when(() => repo.fetch()).thenAnswer((_) async => [_notif('n1')]);
    when(() => repo.subscribe())
        .thenAnswer((_) => const Stream<List<AppNotification>>.empty());
    when(() => repo.markAsRead('n1')).thenThrow(Exception('network'));

    final container = _container(repo);
    await container.read(notificationViewModelProvider.future);
    final vm = container.read(notificationViewModelProvider.notifier);

    // 재조회가 실제로 일어났음을 증명하기 위해 실패 이후 fetch 응답을 바꿔둔다.
    when(() => repo.fetch())
        .thenAnswer((_) async => [_notif('n1'), _notif('n3')]);

    await vm.markAsRead('n1');

    verify(() => repo.fetch()).called(2); // build 1회 + 실패 후 재조회 1회
    final state = container.read(notificationViewModelProvider).value!;
    expect(state.map((n) => n.id), containsAll(['n1', 'n3']));
  });

  test('markAllAsRead optimistically marks all read then persists', () async {
    when(() => repo.fetch())
        .thenAnswer((_) async => [_notif('n1'), _notif('n2')]);
    when(() => repo.subscribe())
        .thenAnswer((_) => const Stream<List<AppNotification>>.empty());
    when(() => repo.markAllAsRead()).thenAnswer((_) async {});

    final container = _container(repo);
    await container.read(notificationViewModelProvider.future);
    final vm = container.read(notificationViewModelProvider.notifier);

    await vm.markAllAsRead();

    final state = container.read(notificationViewModelProvider).value!;
    expect(state.every((n) => n.isRead), isTrue);
    verify(() => repo.markAllAsRead()).called(1);
  });

  test('markAllAsRead re-fetches and rethrows on repository failure '
      '(View shows error snackbar, matching legacy behavior)', () async {
    when(() => repo.fetch())
        .thenAnswer((_) async => [_notif('n1'), _notif('n2')]);
    when(() => repo.subscribe())
        .thenAnswer((_) => const Stream<List<AppNotification>>.empty());
    when(() => repo.markAllAsRead()).thenThrow(Exception('network'));

    final container = _container(repo);
    await container.read(notificationViewModelProvider.future);
    final vm = container.read(notificationViewModelProvider.notifier);

    await expectLater(vm.markAllAsRead(), throwsA(isA<Exception>()));

    verify(() => repo.fetch()).called(2); // build + failure re-fetch
    final state = container.read(notificationViewModelProvider).value!;
    // re-fetch restores server-truth (unread) state.
    expect(state.every((n) => !n.isRead), isTrue);
  });

  test('delete removes item from state then persists', () async {
    when(() => repo.fetch())
        .thenAnswer((_) async => [_notif('n1'), _notif('n2')]);
    when(() => repo.subscribe())
        .thenAnswer((_) => const Stream<List<AppNotification>>.empty());
    when(() => repo.delete('n1')).thenAnswer((_) async {});

    final container = _container(repo);
    await container.read(notificationViewModelProvider.future);
    final vm = container.read(notificationViewModelProvider.notifier);

    await vm.delete('n1');

    final state = container.read(notificationViewModelProvider).value!;
    expect(state.map((n) => n.id), ['n2']);
    verify(() => repo.delete('n1')).called(1);
  });

  test('delete re-fetches and rethrows on repository failure '
      '(View shows error snackbar, matching legacy behavior)', () async {
    when(() => repo.fetch())
        .thenAnswer((_) async => [_notif('n1'), _notif('n2')]);
    when(() => repo.subscribe())
        .thenAnswer((_) => const Stream<List<AppNotification>>.empty());
    when(() => repo.delete('n1')).thenThrow(Exception('network'));

    final container = _container(repo);
    await container.read(notificationViewModelProvider.future);
    final vm = container.read(notificationViewModelProvider.notifier);

    await expectLater(vm.delete('n1'), throwsA(isA<Exception>()));

    verify(() => repo.fetch()).called(2); // build + failure re-fetch
    final state = container.read(notificationViewModelProvider).value!;
    // re-fetch restores server-truth (delete failed, so it's still present).
    expect(state.map((n) => n.id), containsAll(['n1', 'n2']));
  });

  // 실제 NotificationService.subscribeToNotifications()는 최소 30초 폴링 간격을
  // 가지므로 첫 emit은 항상 build()의 초기 fetch가 끝난 "이후"에 도착한다. 여기서도
  // StreamController를 써서 build 완료 이후에만 emit함으로써 그 계약을 재현한다.
  // (Stream.value처럼 구독 즉시 emit하는 스트림을 쓰면 emit이 build()의 반환
  // Future 완료보다 먼저 도착할 수 있어, Riverpod의 handleFuture가 build 완료 시
  // state를 초기 fetch 값으로 덮어써 버리는 - 즉 emit이 아예 무시되는 - 순수 테스트
  // 아티팩트성 레이스가 발생한다. 실서비스 폴링 간격에서는 재현되지 않는 레이스다.)
  test('subscribe stream emissions after initial build are reflected into state',
      () async {
    final controller = StreamController<List<AppNotification>>();
    when(() => repo.fetch()).thenAnswer((_) async => [_notif('n1')]);
    when(() => repo.subscribe()).thenAnswer((_) => controller.stream);

    final container = _container(repo);
    await container.read(notificationViewModelProvider.future);

    controller.add([_notif('n1'), _notif('n2')]);
    await _flush();

    final state = container.read(notificationViewModelProvider).value!;
    expect(state, hasLength(2));

    await controller.close();
  });

  test(
      'subscribe stream emitting a genuinely empty server list after initial build '
      'clears state (legitimate "no notifications" response)', () async {
    final controller = StreamController<List<AppNotification>>();
    when(() => repo.fetch())
        .thenAnswer((_) async => [_notif('n1'), _notif('n2')]);
    when(() => repo.subscribe()).thenAnswer((_) => controller.stream);

    final container = _container(repo);
    await container.read(notificationViewModelProvider.future);

    controller.add(<AppNotification>[]);
    await _flush();

    final state = container.read(notificationViewModelProvider).value!;
    expect(state, isEmpty);

    await controller.close();
  });

  // F14: 폴링 에러가 이미 표시 중인 목록을 비우면 안 된다.
  test('polling stream error keeps the previously shown list (F14)', () async {
    final controller = StreamController<List<AppNotification>>();
    when(() => repo.fetch())
        .thenAnswer((_) async => [_notif('n1'), _notif('n2')]);
    when(() => repo.subscribe()).thenAnswer((_) => controller.stream);

    final container = _container(repo);
    await container.read(notificationViewModelProvider.future);

    controller.addError(Exception('network'));
    await _flush();

    final state = container.read(notificationViewModelProvider);
    expect(state.hasError, isTrue, reason: 'View가 스낵바를 1회 띄울 수 있게 에러는 노출');
    expect(state.valueOrNull?.map((n) => n.id), ['n1', 'n2'],
        reason: '이전 목록은 그대로 유지되어야 한다');

    // 다음 성공 폴링이 오면 정상 데이터로 복귀한다.
    controller.add([_notif('n1'), _notif('n2'), _notif('n3')]);
    await _flush();
    final recovered = container.read(notificationViewModelProvider);
    expect(recovered.hasError, isFalse);
    expect(recovered.value, hasLength(3));

    await controller.close();
  });

  test(
      'markAsRead failure followed by re-fetch failure restores the pre-action '
      'snapshot and does not throw to the caller (F14)', () async {
    when(() => repo.fetch()).thenAnswer((_) async => [_notif('n1')]);
    when(() => repo.subscribe())
        .thenAnswer((_) => const Stream<List<AppNotification>>.empty());
    when(() => repo.markAsRead('n1')).thenThrow(Exception('network'));

    final container = _container(repo);
    await container.read(notificationViewModelProvider.future);
    final vm = container.read(notificationViewModelProvider.notifier);

    when(() => repo.fetch()).thenThrow(Exception('network again'));

    await expectLater(vm.markAsRead('n1'), completes);

    final state = container.read(notificationViewModelProvider);
    expect(state.hasError, isFalse);
    final list = state.value!;
    expect(list.map((n) => n.id), ['n1']);
    expect(list.single.isRead, isFalse, reason: '낙관적 갱신이 롤백되어야 한다');
  });

  test(
      'delete failure followed by re-fetch failure restores the pre-action '
      'snapshot and still rethrows for the View snackbar (F14)', () async {
    when(() => repo.fetch())
        .thenAnswer((_) async => [_notif('n1'), _notif('n2')]);
    when(() => repo.subscribe())
        .thenAnswer((_) => const Stream<List<AppNotification>>.empty());
    when(() => repo.delete('n1')).thenThrow(Exception('network'));

    final container = _container(repo);
    await container.read(notificationViewModelProvider.future);
    final vm = container.read(notificationViewModelProvider.notifier);

    when(() => repo.fetch()).thenThrow(Exception('network again'));

    await expectLater(vm.delete('n1'), throwsA(isA<Exception>()));

    final state = container.read(notificationViewModelProvider).value!;
    expect(state.map((n) => n.id), ['n1', 'n2']);
  });

  group('읽지 않은 알림', () {
    setUp(() {
      when(() => repo.subscribe())
          .thenAnswer((_) => const Stream<List<AppNotification>>.empty());
      when(() => repo.markAsRead(any())).thenAnswer((_) async {});
      when(() => repo.markAllAsRead()).thenAnswer((_) async {});
      when(() => repo.fetch()).thenAnswer((_) async => [_notif('n1')]);
    });

    test('모두 읽으면 종 아이콘의 점이 사라진다', () async {
      final container = _container(repo);
      await container.read(notificationViewModelProvider.future);
      expect(container.read(hasUnreadNotificationsProvider), isTrue);

      await container.read(notificationViewModelProvider.notifier)
          .markAllAsRead();
      expect(container.read(hasUnreadNotificationsProvider), isFalse);
    });

    test('읽기 전에 출발한 조회가 늦게 와도 다시 안 읽음이 되지 않는다', () async {
      final container = _container(repo);
      await container.read(notificationViewModelProvider.future);
      final vm = container.read(notificationViewModelProvider.notifier);

      final late = Completer<List<AppNotification>>();
      when(() => repo.fetch()).thenAnswer((_) => late.future);
      final refreshing = vm.refresh();
      await vm.markAsRead('n1');
      late.complete([_notif('n1')]);
      await refreshing;
      expect(container.read(hasUnreadNotificationsProvider), isFalse);
    });

    test('푸시로 연 알림은 읽음이 된다', () async {
      final container = _container(repo);
      await container.read(notificationViewModelProvider.future);

      openedFromPush.value = {'n1'};
      await _flush();
      expect(container.read(hasUnreadNotificationsProvider), isFalse);
      verify(() => repo.markAsRead('n1')).called(1);
    });

    test('앱이 꺼진 채 푸시로 연 알림도 처음 목록을 받을 때 읽음이 된다', () async {
      openedFromPush.value = {'n1', '다른 계정의 알림'};
      final container = _container(repo);
      await container.read(notificationViewModelProvider.future);
      expect(container.read(hasUnreadNotificationsProvider), isFalse);
      verify(() => repo.markAsRead('n1')).called(1);
      verifyNever(() => repo.markAsRead('다른 계정의 알림'));
    });

    test('새로 받지 못하면 보던 목록을 그대로 둔다', () async {
      final container = _container(repo);
      await container.read(notificationViewModelProvider.future);
      when(() => repo.fetch()).thenThrow(Exception('offline'));
      await container.read(notificationViewModelProvider.notifier).refresh();
      expect(container.read(notificationViewModelProvider).value, hasLength(1));
    });

    test('로그아웃하면 비우고, 로그인 전에는 요청하지 않는다', () async {
      final container = _container(repo);
      container.listen(notificationViewModelProvider, (_, __) {});
      await container.read(notificationViewModelProvider.future);

      user.value = null;
      await _flush();
      expect(container.read(notificationViewModelProvider).value, isEmpty);
      await container.read(notificationViewModelProvider.notifier).refresh();
      verify(() => repo.fetch()).called(1);

      user.value = 'u2';
      await _flush();
      expect(container.read(notificationViewModelProvider).value, hasLength(1));
      verify(() => repo.fetch()).called(1);
    });
  });

  test('모르는 종류와 예전 알림도 읽는다', () {
    Map<String, dynamic> json(String type, [Object? data]) => {
          'id': 'n',
          'user_id': 'u',
          'type': type,
          'title': '제목',
          'message': '',
          'is_read': false,
          'created_at': '2026-12-23T00:00:00Z',
          'data': data,
        };

    expect(AppNotification.fromJson(json('reminder')).data,
        {'type': 'reminder'});
    expect(
      AppNotification.fromJson(
        json('from_the_future', {'type': 'from_the_future', 'id': '1'}),
      ).data,
      {'type': 'from_the_future', 'id': '1'},
    );
    // 푸시의 종류와 저장된 종류가 다르면 푸시를 따른다.
    expect(
      AppNotification.fromJson(json('insight', {'type': 'weekly_insight'}))
          .data['type'],
      'weekly_insight',
    );
  });
}
