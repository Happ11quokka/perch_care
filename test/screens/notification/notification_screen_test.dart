// 알림함과 푸시를 눌렀을 때 열리는 화면.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/friend.dart';
import 'package:perch_care/src/models/notification.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/auth_repository.dart';
import 'package:perch_care/src/repositories/notification_repository.dart';
import 'package:perch_care/src/router/app_tab.dart';
import 'package:perch_care/src/router/notification_navigation.dart';
import 'package:perch_care/src/router/route_names.dart';
import 'package:perch_care/src/router/route_paths.dart';
import 'package:perch_care/src/router/routes/friend_routes.dart';
import 'package:perch_care/src/router/routes/graph_routes.dart';
import 'package:perch_care/src/screens/login/auth_page.dart';
import 'package:perch_care/src/screens/notification/notification_actions.dart';
import 'package:perch_care/src/screens/notification/notification_bell.dart';
import 'package:perch_care/src/screens/notification/notification_screen.dart';
import 'package:perch_care/src/services/api/token_service.dart';

import '../../support/fake_friends.dart';
import '../support/record_screen_harness.dart';

/// 서버처럼 목록을 들고 있다.
class _FakeRepository implements NotificationRepository {
  List<AppNotification> server = [];

  @override
  final currentUserId = ValueNotifier<String?>('u1');
  @override
  final openedFromPush = ValueNotifier<Set<String>>(const {});
  @override
  Future<List<AppNotification>> fetch({
    int? limit,
    bool unreadOnly = false,
  }) async =>
      server;
  @override
  Future<void> markAsRead(String id) async => server = [
        for (final n in server) n.id == id ? n.copyWith(isRead: true) : n,
      ];
  @override
  Future<void> markAllAsRead() async =>
      server = [for (final n in server) n.copyWith(isRead: true)];
  @override
  Future<void> delete(String id) async =>
      server = server.where((n) => n.id != id).toList();
  @override
  Stream<List<AppNotification>> subscribe() => const Stream.empty();
}

AppNotification _notif(
  String title,
  DateTime time, {
  Map<String, dynamic> data = const {'type': 'reminder'},
  bool isRead = false,
  String message = '',
}) =>
    AppNotification(
      id: title,
      userId: 'u1',
      title: title,
      message: message,
      timestamp: time,
      isRead: isRead,
      data: data,
    );

String _token() =>
    'x.${base64Url.encode(utf8.encode(jsonEncode({'sub': 'u1'})))}.x';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _FakeRepository repo;
  late FakeFriends friends;
  late GoRouter router;

  setUp(() async {
    repo = _FakeRepository();
    friends = FakeFriends();
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    await TokenService.instance.init();
    await TokenService.instance
        .saveTokens(accessToken: _token(), refreshToken: 'r');
    NotificationNavigation.takePendingLocation();
  });
  tearDown(() => TokenService.instance.clearTokens());

  String location() => router.routerDelegate.currentConfiguration.uri.path;

  Future<void> open(
    WidgetTester tester, {
    NotificationActions actionsOf = notificationActions,
    String initial = '/records',
  }) async {
    GoRoute page(String path, Widget child, {String? name}) => GoRoute(
          path: path,
          name: name,
          builder: (_, __) => Scaffold(body: Center(child: child)),
        );
    router = GoRouter(
      initialLocation: initial,
      redirect: (_, state) =>
          !TokenService.instance.isLoggedIn &&
                  state.uri.path.startsWith('/records')
              ? RoutePaths.login
              : null,
      routes: [
        page('/records', const NotificationBell(), name: RouteNames.records),
        page('/records/graph', const Text('그래프')),
        page(AppTab.start.path, const Text('시작 탭')),
        page(AppTab.profile.path, const Text('프로필 탭')),
        page(friendPath('mina'), const Text('친구 상세')),
        page('/angbaksa/chat', const Text('대화')),
        page(RoutePaths.splash, const Text('스플래시')),
        page(
          RoutePaths.login,
          Builder(
            builder: (context) => TextButton(
              onPressed: () => goAfterLogin(context, LoginAuthenticated(null)),
              child: const Text('로그인'),
            ),
          ),
        ),
        page(RoutePaths.emailLogin, const Text('이메일 입력')),
        GoRoute(
          path: RoutePaths.notification,
          name: RouteNames.notification,
          builder: (_, __) => NotificationScreen(actionsOf: actionsOf),
        ),
      ],
    );
    addTearDown(router.dispose);
    final container = ProviderContainer(overrides: [
      notificationRepositoryProvider.overrideWithValue(repo),
      friendRepositoryProvider.overrideWithValue(friends),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      recordTestRouterApp(container: container, routerConfig: router),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openInbox(WidgetTester tester) async {
    await tester.tap(find.byType(NotificationBell));
    await tester.pumpAndSettle();
  }

  testWidgets('오늘, 어제, 이전으로 나눠 보이고 모르는 종류도 눌러서 읽을 수 있다', (tester) async {
    final now = DateTime.now();
    repo.server = [
      _notif('새 종류', now, data: {'type': 'from_the_future', 'x': '1'}),
      _notif('어제 것', DateTime(now.year, now.month, now.day - 1, 20),
          isRead: true),
      _notif('옛날 것', DateTime(2020, 3, 5, 9), isRead: true),
    ];
    await open(tester);
    expect(find.byType(UnreadDot), findsOneWidget);
    await openInbox(tester);

    double y(String text) => tester.getTopLeft(find.text(text)).dy;
    final order = ['오늘', '새 종류', '어제', '어제 것', '이전', '옛날 것'].map(y).toList();
    expect(order, [...order]..sort());
    expect(find.text('방금 전'), findsOneWidget);
    expect(find.text('어제 오후 8:00'), findsOneWidget);

    await tester.tap(find.text('새 종류'));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationScreen), findsOneWidget);
    expect(find.byType(UnreadDot), findsNothing);
  });

  testWidgets('제목으로 뜻이 통하는 알림은 제목과 시간만 보인다', (tester) async {
    for (final type in [
      'daily_reminder',
      'weekly_insight',
      'friend_poke',
      'friend_cheer',
      // data가 저장되기 전의 기록 알림과 주간 요약.
      'reminder',
      'insight',
    ]) {
      repo.server = [
        _notif('제목', DateTime.now(),
            data: {'type': type, 'actor_id': 'mina'}, message: '설명'),
      ];
      await open(tester);
      await openInbox(tester);
      expect(find.text('제목'), findsOneWidget, reason: type);
      expect(find.text('방금 전'), findsOneWidget, reason: type);
      expect(find.text('설명'), findsNothing, reason: type);
    }
  });

  testWidgets('요청과 모르는 종류의 알림은 설명도 보인다', (tester) async {
    for (final data in [
      {'type': 'friend_request', 'request_id': 'r1', 'actor_id': 'mina'},
      {'type': 'together_request', 'actor_id': 'mina'},
      {'type': 'from_the_future'},
      <String, dynamic>{},
    ]) {
      repo.server = [
        _notif('제목', DateTime.now(), data: data, message: '설명'),
      ];
      await open(tester);
      await openInbox(tester);
      expect(find.text('제목'), findsOneWidget, reason: '$data');
      expect(find.text('설명'), findsOneWidget, reason: '$data');
    }
  });

  testWidgets('푸시로 누르든 알림함에서 누르든 같은 화면이 열린다', (tester) async {
    for (final (inboxData, pushData, expected) in [
      ({'type': 'reminder'}, {'type': 'daily_reminder'}, '/records'),
      ({'type': 'insight'}, {'type': 'weekly_insight'}, birdGraphPath()),
      (
        {'type': 'weekly_insight', 'pet_id': 'p1'},
        {'type': 'weekly_insight', 'pet_id': 'p1', 'notification_id': '1'},
        '/records/graph',
      ),
      (
        {'type': 'friend_accepted', 'actor_id': 'mina'},
        {'type': 'friend_accepted', 'actor_id': 'mina'},
        friendPath('mina'),
      ),
      (
        {'type': 'friend_poke', 'actor_id': 'mina'},
        {'type': 'friend_cheer', 'actor_id': 'mina'},
        friendPath('mina'),
      ),
      (
        {'type': 'together_started', 'actor_id': 'mina'},
        {'type': 'together_request', 'actor_id': 'mina'},
        friendPath('mina'),
      ),
      (
        {'type': 'answer_arrived', 'conversation_id': 'c1'},
        {'type': 'answer_arrived', 'conversation_id': 'c1'},
        '/angbaksa/chat',
      ),
    ]) {
      repo.server = [_notif('알림', DateTime.now(), data: inboxData)];
      await open(tester);
      await openInbox(tester);
      await tester.tap(find.text('알림').last);
      await tester.pumpAndSettle();
      expect(location(), expected);
      expect(find.byType(NotificationScreen), findsNothing);

      router.go(AppTab.start.path);
      await tester.pumpAndSettle();
      NotificationNavigation.open(router, pushData);
      await tester.pumpAndSettle();
      expect(location(), expected);
    }
  });

  testWidgets('로그인 전에 누른 푸시는 로그인한 뒤에 열린다', (tester) async {
    await TokenService.instance.clearTokens();
    for (final start in ['/records', RoutePaths.login]) {
      await open(tester, initial: start);
      NotificationNavigation.open(router, {'type': 'weekly_insight'});
      await tester.pumpAndSettle();
      expect(location(), RoutePaths.login);

      await TokenService.instance
          .saveTokens(accessToken: _token(), refreshToken: 'r');
      await tester.tap(find.text('로그인'));
      await tester.pumpAndSettle();
      expect(location(), birdGraphPath());
      expect(NotificationNavigation.takePendingLocation(), isNull);
      await TokenService.instance.clearTokens();
    }

    // 가입하며 입력하던 화면은 닫지 않는다.
    await open(tester, initial: RoutePaths.emailLogin);
    NotificationNavigation.open(router, {'type': 'weekly_insight'});
    await tester.pumpAndSettle();
    expect(location(), RoutePaths.emailLogin);
  });

  testWidgets('로그인이 풀린 동안 누른 앞 사람의 알림은 다음 사람에게 열리지 않는다', (tester) async {
    await open(tester);
    await TokenService.instance.expire();
    NotificationNavigation.open(router, {'type': 'weekly_insight'});
    await TokenService.instance.saveTokens(
      accessToken:
          'x.${base64Url.encode(utf8.encode(jsonEncode({'sub': 'u2'})))}.x',
      refreshToken: 'r',
    );
    expect(NotificationNavigation.takePendingLocation(), isNull);
  });

  testWidgets('앱이 꺼져 있을 때 누른 푸시는 스플래시가 끝난 뒤 연다', (tester) async {
    await open(tester, initial: RoutePaths.splash);
    NotificationNavigation.open(router, {'type': 'weekly_insight'});
    await tester.pumpAndSettle();
    expect(location(), RoutePaths.splash);
    expect(NotificationNavigation.takePendingLocation(), birdGraphPath());
  });

  testWidgets('버튼이 있는 알림은 결과로 바뀌고, 실패하면 다시 누를 수 있다', (tester) async {
    repo.server = [
      _notif('친구 요청', DateTime.now(), data: {'type': 'request'}),
    ];
    var fail = true;
    var calls = 0;
    await open(
      tester,
      actionsOf: (_, __, n) => n.data['type'] != 'request'
          ? const []
          : [
              NotificationAction(
                label: '수락',
                primary: true,
                run: () async {
                  calls++;
                  if (fail) throw Exception('offline');
                  repo.server = [
                    _notif('친구가 됐어요', n.timestamp, data: {'type': 'done'}),
                  ];
                },
              ),
              NotificationAction(label: '거절', run: () async {}),
            ],
    );
    await openInbox(tester);

    await tester.tap(find.text('수락'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('처리하지 못했어요. 다시 시도해 주세요'), findsOneWidget);
    await drainSnackBars(tester);

    fail = false;
    await tester.tap(find.text('수락'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.text('친구가 됐어요'), findsOneWidget);
    expect(find.text('수락'), findsNothing);
    expect(find.text('거절'), findsNothing);
  });

  testWidgets('친구 요청은 알림함에서 수락하고, 푸시로 누르면 프로필이 열린다', (tester) async {
    const data = {
      'type': 'friend_request',
      'request_id': 'r1',
      'actor_id': 'mina',
    };
    repo.server = [_notif('친구 요청', DateTime.now(), data: data)];
    friends
      ..now = const Friends(requests: [PersonName(id: 'r1', name: '미나')])
      ..accepted = const Friend(id: 'mina', name: '미나', streak: 3);
    friends.onAnswer = () => repo.server = [
          _notif('친구가 됐어요', DateTime.now(),
              data: {'type': 'friend_accepted', 'actor_id': 'mina'},
              isRead: true),
        ];
    await open(tester);
    await openInbox(tester);
    await tester.tap(find.text('수락'));
    await tester.pumpAndSettle();
    expect(friends.now.requests, isEmpty);
    expect(friends.now.friends.single.id, 'mina');
    expect(find.text('친구가 됐어요'), findsOneWidget);
    expect(find.text('수락'), findsNothing);

    NotificationNavigation.open(router, data);
    await tester.pumpAndSettle();
    expect(location(), AppTab.profile.path);
  });

  testWidgets('함께 기록 요청에 알림함에서 답한다', (tester) async {
    for (final (answer, after) in [
      ('수락', FriendTogether.on),
      ('거절', FriendTogether.none),
    ]) {
      repo.server = [
        _notif('함께 요청', DateTime.now(),
            data: {'type': 'together_request', 'actor_id': 'mina'}),
      ];
      friends
        ..now = const Friends(friends: [
          Friend(
            id: 'mina',
            streak: 3,
            together: FriendTogether.received,
          ),
        ])
        ..onAnswer = () => repo.server = [];
      await open(tester);
      await openInbox(tester);
      await tester.tap(find.text(answer));
      await tester.pumpAndSettle();
      expect(friends.now.friends.single.together, after);
      expect(find.text('함께 요청'), findsNothing);
    }
  });

  testWidgets('알림이 없으면 없다고 알린다', (tester) async {
    await open(tester);
    expect(find.byType(UnreadDot), findsNothing);
    await openInbox(tester);
    expect(find.text('아직 알림이 없어요'), findsOneWidget);
  });
}
