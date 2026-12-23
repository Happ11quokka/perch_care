// 로그인한 사용자가 바뀌거나 로그인이 풀릴 때 화면이 들고 있는 값.
//
// 저장소는 실제처럼 로그인하지 않았으면 예외를 던진다.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:perch_care/src/models/account.dart';
import 'package:perch_care/src/models/friend.dart';
import 'package:perch_care/src/models/notification.dart';
import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/auth_repository.dart';
import 'package:perch_care/src/repositories/notification_repository.dart';
import 'package:perch_care/src/repositories/pet_repository.dart';
import 'package:perch_care/src/repositories/session_repository.dart';
import 'package:perch_care/src/view_models/account/account_view_model.dart';
import 'package:perch_care/src/view_models/angbaksa/consult_birds_view_model.dart';
import 'package:perch_care/src/view_models/auth/auth_view_model.dart';
import 'package:perch_care/src/view_models/auth/session_view_model.dart';
import 'package:perch_care/src/view_models/friend/friends_view_model.dart';
import 'package:perch_care/src/view_models/notification/notification_view_model.dart';
import 'package:perch_care/src/view_models/pet/active_pet_view_model.dart';
import 'package:perch_care/src/view_models/pet/pet_list_view_model.dart';
import 'package:perch_care/src/view_models/records/records_home_view_model.dart';

import '../../support/fake_friends.dart';

Pet _pet(String user) => Pet(
      id: 'pet-$user',
      userId: user,
      name: '$user의 새',
      species: 'bird',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

/// 지금 로그인한 사용자의 것을 돌려주는 서버. [answer]가 있으면 그것이 끝나야 답한다.
class _Server {
  final user = ValueNotifier<String?>('a');
  Future<void>? answer;

  Future<T> of<T>(T Function(String user) value) async {
    final asked = user.value;
    if (asked == null) throw Exception('Not authenticated');
    await answer;
    return value(asked);
  }
}

class _Pets extends Mock implements PetRepository {
  _Pets(this.server);
  final _Server server;

  @override
  Future<Pet?> getActivePet({bool forceRefresh = false}) => server.of(_pet);
  @override
  Future<List<Pet>> getMyPets({bool forceRefresh = false}) =>
      server.of((user) => [_pet(user)]);
}

class _Auth extends Mock implements AuthRepository {
  _Auth(this.server, this.session);
  final _Server server;
  final _Session session;

  @override
  Future<LoginAuthenticated> signInWithEmail({
    required String email,
    required String password,
  }) async {
    server.user.value = email;
    session
      ..owner = email
      ..expired.value = false;
    return LoginAuthenticated(null);
  }

  @override
  Future<void> signOut() async => server.user.value = null;
  @override
  Future<Account?> localAccount() async => null;
  @override
  Future<Account?> fetchAccount() => server.of(
        (user) => Account(id: user, hasPassword: true),
      );
}

class _Inbox extends Mock implements NotificationRepository {
  _Inbox(this.server);
  final _Server server;

  @override
  ValueListenable<String?> get currentUserId => server.user;
  @override
  final openedFromPush = ValueNotifier<Set<String>>(const {});
  @override
  Stream<List<AppNotification>> subscribe() => const Stream.empty();
  @override
  Future<List<AppNotification>> fetch({int? limit, bool unreadOnly = false}) =>
      server.of((user) => [
            AppNotification(
              id: user,
              userId: user,
              title: user,
              message: '',
              timestamp: DateTime(2026),
            ),
          ]);
}

class _Friends extends FakeFriends {
  _Friends(this.server);
  final _Server server;

  @override
  ValueListenable<String?> get currentUserId => server.user;
  @override
  Future<Friends> fetch() => server.of(
        (user) => Friends(friends: [Friend(id: user, name: user, streak: 1)]),
      );
}

class _Session implements SessionRepository {
  @override
  final ValueNotifier<bool> expired = ValueNotifier(false);
  @override
  String? owner = 'a';
  int stopped = 0;
  @override
  Future<void> stopNotifications() async => stopped++;
}

void main() {
  late _Server server;
  late _Session session;
  late ProviderContainer container;

  setUp(() {
    server = _Server();
    session = _Session();
    container = ProviderContainer(overrides: [
      petRepositoryProvider.overrideWithValue(_Pets(server)),
      authRepositoryProvider.overrideWithValue(_Auth(server, session)),
      notificationRepositoryProvider.overrideWithValue(_Inbox(server)),
      friendRepositoryProvider.overrideWithValue(_Friends(server)),
      sessionRepositoryProvider.overrideWithValue(session),
    ]);
    addTearDown(container.dispose);
  });

  /// 화면이 지금 보여 줄 수 있는 것에 나오는 사용자들.
  Set<String> shownUsers() => {
        ?container.read(activePetViewModelProvider).valueOrNull?.userId,
        ...?container
            .read(petListViewModelProvider)
            .valueOrNull
            ?.map((pet) => pet.userId),
        ...container
            .read(consultBirdsViewModelProvider)
            .all
            .map((pet) => pet.userId),
        ?container.read(accountViewModelProvider).valueOrNull?.id,
        ...?container
            .read(notificationViewModelProvider)
            .valueOrNull
            ?.map((n) => n.id),
        ...?container
            .read(friendsViewModelProvider)
            .valueOrNull
            ?.friends
            .map((friend) => friend.id),
      };

  Future<void> signIn(String user) => container
      .read(authViewModelProvider.notifier)
      .signInWithEmail(email: user, password: 'pw');

  for (final watched in [false, true]) {
    test('계정을 바꾸면 답을 기다리는 동안 앞 사람의 것이 보이지 않는다 '
        '(보는 화면 ${watched ? '있음' : '없음'})', () async {
      if (watched) {
        container
          ..listen(activePetViewModelProvider, (_, _) {})
          ..listen(petListViewModelProvider, (_, _) {})
          ..listen(accountViewModelProvider, (_, _) {})
          ..listen(notificationViewModelProvider, (_, _) {})
          ..listen(friendsViewModelProvider, (_, _) {})
          ..listen(consultBirdsViewModelProvider, (_, _) {});
      }
      shownUsers();
      await pumpEventQueue();
      expect(shownUsers(), {'a'});
      container.read(recordsRequestProvider.notifier).state =
          (petId: 'pet-a', task: RecordsTask.graph, entryPoint: 'record_tab');

      await container.read(authViewModelProvider.notifier).logout();
      await pumpEventQueue();
      final reply = Completer<void>();
      server.answer = reply.future;
      await signIn('b');
      expect(shownUsers(), isEmpty);
      await pumpEventQueue();
      expect(shownUsers(), isEmpty);
      expect(container.read(recordsRequestProvider), isNull);

      reply.complete();
      await pumpEventQueue();
      expect(shownUsers(), {'b'});
    });
  }

  test('로그인이 풀린 뒤 다른 사람이 로그인해도 앞 사람의 것이 보이지 않는다', () async {
    container.listen(sessionViewModelProvider, (_, _) {});
    shownUsers();
    await pumpEventQueue();

    server.user.value = null;
    session.expired.value = true;
    await pumpEventQueue();
    expect(container.read(sessionViewModelProvider), isTrue);
    expect(session.stopped, 1);

    server.answer = Completer<void>().future;
    await signIn('b');
    expect(shownUsers(), isEmpty);
    expect(container.read(sessionViewModelProvider), isFalse);
  });

  test('같은 사람이 다시 로그인하면 보던 값을 둔 채 다시 읽는다', () async {
    container.listen(sessionViewModelProvider, (_, _) {});
    shownUsers();
    await pumpEventQueue();

    server.user.value = null;
    session.expired.value = true;
    await pumpEventQueue();
    server.answer = Completer<void>().future;
    await signIn('a');
    expect(shownUsers(), {'a'});
    expect(container.read(activePetViewModelProvider).isLoading, isTrue);
  });
}
