// 프로필 탭과 설정의 흐름: 이름·언어 바꾸기, 친구, 로그인 방법, 로그아웃, 탈퇴.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/models/account.dart';
import 'package:perch_care/src/models/app_feature.dart';
import 'package:perch_care/src/models/friend.dart';
import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/models/pet_birth.dart';
import 'package:perch_care/src/models/streak.dart';
import 'package:perch_care/src/models/usage_stats.dart';
import 'package:perch_care/src/providers/locale_provider.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/providers/service_providers.dart';
import 'package:perch_care/src/providers/today_provider.dart';
import 'package:perch_care/src/repositories/auth_repository.dart';
import 'package:perch_care/src/repositories/feature_switch_repository.dart';
import 'package:perch_care/src/repositories/notification_settings_repository.dart';
import 'package:perch_care/src/repositories/pet_repository.dart';
import 'package:perch_care/src/repositories/streak_repository.dart';
import 'package:perch_care/src/router/route_helpers.dart';
import 'package:perch_care/src/router/route_paths.dart';
import 'package:perch_care/src/router/routes/friend_routes.dart';
import 'package:perch_care/src/router/routes/hospital_routes.dart';
import 'package:perch_care/src/router/routes/settings_routes.dart';
import 'package:perch_care/src/screens/friends/friend_detail_screen.dart';
import 'package:perch_care/src/screens/profile/profile_screen.dart';
import 'package:perch_care/src/services/storage/local_image_storage_service.dart';
import 'package:perch_care/src/widgets/perch/perch.dart';

import '../../support/fake_friends.dart';
import '../../support/fake_usage_stats.dart';
import '../support/first_use_fakes.dart';

class _MockAuth extends Mock implements AuthRepository {}

class _MockPets extends Mock implements PetRepository {}

class _MockImages extends Mock implements LocalImageStorageService {}

class _Streaks implements StreakRepository {
  _Streaks(this.streak);

  final Streak? streak;

  @override
  final Listenable changes = ValueNotifier(0);
  @override
  Future<Streak?> local() async => streak;
  @override
  Future<Streak?> fetch() async => streak;
  @override
  Future<void> forgetDay(
    String petId,
    DateTime day, {
    required bool someoneWeighed,
  }) async {}
  @override
  Future<Set<StreakMoment>> shownOn(DateTime day) async => const {};
  @override
  Future<void> rememberShown(StreakMoment moment, DateTime day) async {}
}

class _NoSwitches implements FeatureSwitchRepository {
  @override
  final Listenable userChanges = ValueNotifier<String?>('user-a');
  @override
  Future<Set<AppFeature>> lastKnown() async => {};
  @override
  Future<Set<AppFeature>> fetch() async => {};
}

const _google =
    LinkedAccount(id: 'g', provider: SocialProvider.google, email: 'g@b.com');
const _apple = LinkedAccount(id: 'a', provider: SocialProvider.apple);

Pet _pet(String name, {PetBirth? birth}) => Pet(
      id: name,
      userId: 'user-a',
      name: name,
      species: 'bird',
      breed: '코뉴어',
      birth: birth,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

Streak _streak({required int best, int length = 0}) => Streak.fromJson({
      'best': best,
      'has_uncounted_history': false,
      'last_run': length == 0
          ? null
          : {
              'length': length,
              'day': '2026-12-23',
              'entered_at': '2026-12-23T00:00:00Z',
              'utc_offset_minutes': 540,
            },
      'recent_days': <String>[],
      'last_weighed': <String, String>{},
    });

void main() {
  late _MockAuth auth;
  late Account account;
  late List<Pet> birds;
  late Streak? streak;
  late FakeFriends friends;
  late FakeUsageStats usageStats;
  late FakeNotificationSettingsRepository notificationSettings;

  setUpAll(() => registerFallbackValue(_google));

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocaleProvider.instance.setLocale(const Locale('ko'));
    account = const Account(
      id: 'user-a',
      nickname: '앵집사',
      email: 'a@b.com',
      hasPassword: true,
      linked: [_google],
    );
    birds = [_pet('토리')];
    friends = FakeFriends();
    usageStats = FakeUsageStats();
    notificationSettings =
        FakeNotificationSettingsRepository(phone: PushPermission.granted);
    streak = _streak(best: 21, length: 12);
    auth = _MockAuth();
    when(() => auth.localAccount()).thenAnswer((_) async => null);
    when(() => auth.fetchAccount()).thenAnswer((_) async => account);
    when(() => auth.sendUnsentRecords()).thenAnswer((_) async => 0);
    when(() => auth.signOut()).thenAnswer((_) async {});
    when(() => auth.deleteAccount()).thenAnswer((_) async {});
  });

  Future<void> open(WidgetTester tester, [String path = '']) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final pets = _MockPets();
    when(() => pets.getMyPets(forceRefresh: any(named: 'forceRefresh')))
        .thenAnswer((_) async => birds);
    when(() => pets.getLocalPets()).thenAnswer((_) async => []);
    when(() => pets.getActivePet(forceRefresh: any(named: 'forceRefresh')))
        .thenAnswer((_) async => birds.firstOrNull);
    final images = _MockImages();
    when(() => images.getImage(
          ownerType: any(named: 'ownerType'),
          ownerId: any(named: 'ownerId'),
        )).thenAnswer((_) async => null);
    final router = GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: '${RoutePaths.profile}$path',
      routes: [
        GoRoute(
          path: RoutePaths.login,
          builder: (_, _) => const Scaffold(body: Text('로그인 화면')),
        ),
        GoRoute(
          path: hospitalSearchPath,
          name: hospitalSearchRouteName,
          builder: (_, state) => Text('${state.uri}'),
        ),
        GoRoute(
          path: RoutePaths.profile,
          builder: (_, _) => const ProfileScreen(),
          routes: [...settingsRoutes, ...friendRoutes],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          petRepositoryProvider.overrideWithValue(pets),
          streakRepositoryProvider.overrideWithValue(_Streaks(streak)),
          friendRepositoryProvider.overrideWithValue(friends),
          notificationRepositoryProvider.overrideWithValue(EmptyInbox()),
          usageStatsRepositoryProvider.overrideWithValue(usageStats),
          notificationSettingsRepositoryProvider
              .overrideWithValue(notificationSettings),
          featureSwitchRepositoryProvider.overrideWithValue(_NoSwitches()),
          localImageStorageServiceProvider.overrideWithValue(images),
          appVersionProvider.overrideWith((_) async => '1.2.3'),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 23, 9)),
        ],
        child: Consumer(
          builder: (_, ref, _) => MaterialApp.router(
            routerConfig: router,
            locale: ref.watch(localeNotifierProvider),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  /// 알림이 사라질 때까지 기다린다.
  Future<void> letToastGo(WidgetTester tester) =>
      tester.pumpAndSettle(const Duration(seconds: 4));

  group('프로필', () {
    testWidgets('나의 새와 연속 기록이 실제 값으로 보인다', (tester) async {
      birds = [
        _pet('토리', birth: PetBirth.fromPetJson({'birth_date': '2024-12-01'})),
        _pet('로피'),
      ];
      await open(tester);

      expect(find.text('앵집사'), findsOneWidget);
      expect(find.text('연속 12일 · 최고 21일'), findsOneWidget);
      expect(find.text('토리 · 코뉴어'), findsOneWidget);
      expect(find.text('2살'), findsOneWidget);
      expect(find.text('로피 · 코뉴어'), findsOneWidget);
      expect(find.text('새 추가'), findsOneWidget);
    });

    testWidgets('기록도 새도 없으면 숫자를 지어내지 않는다', (tester) async {
      birds = [];
      streak = _streak(best: 0);
      await open(tester);

      expect(find.textContaining('최고'), findsNothing);
      expect(
        find.text(lookupAppLocalizations(const Locale('ko')).streak_start),
        findsOneWidget,
      );
      expect(find.text('새 추가'), findsOneWidget);
    });

    testWidgets('이름을 바꾸면 프로필에 보인다', (tester) async {
      when(() => auth.updateNickname(any())).thenAnswer((call) async {
        account = account.copyWith(
          nickname: call.positionalArguments.single as String,
        );
      });
      await open(tester);
      await tap(tester, '프로필 수정');
      await tester.enterText(find.byType(EditableText), '');
      await tester.pumpAndSettle();
      await tap(tester, '저장');
      verifyNever(() => auth.updateNickname(any()));

      await tester.enterText(find.byType(EditableText), '로피집사');
      await tester.pumpAndSettle();
      await tap(tester, '저장');

      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text('로피집사'), findsOneWidget);
      await letToastGo(tester);
    });
  });

  group('이용 통계', () {
    PerchToggle toggle(WidgetTester tester) =>
        tester.widget(find.byType(PerchToggle));

    testWidgets('설정에서 끄고 켤 수 있고, 저장하지 못하면 알린다', (tester) async {
      await open(tester, '/settings');
      expect(find.text('이용 통계 보내기'), findsOneWidget);
      expect(toggle(tester).value, isTrue);
      expect(usageStats.collecting, isTrue);

      await tester.tap(find.byType(PerchToggle));
      await tester.pumpAndSettle();
      expect(toggle(tester).value, isFalse);
      expect(usageStats.server['user-a']!.enabled, isFalse);
      expect(usageStats.collecting, isFalse);

      usageStats.offline = true;
      await tester.tap(find.byType(PerchToggle));
      await tester.pumpAndSettle();
      expect(toggle(tester).value, isFalse);
      expect(find.text('바꾸지 못했어요. 다시 시도해 주세요'), findsOneWidget);
      await letToastGo(tester);
    });

    testWidgets('동의하지 않은 사용자에게는 보이지 않는다', (tester) async {
      usageStats.server['user-a'] = UsageStats.unknown;
      await open(tester, '/settings');
      expect(find.text('언어'), findsOneWidget);
      expect(find.text('이용 통계 보내기'), findsNothing);
    });
  });

  group('친구', () {
    const mina = Friend(id: 'mina', name: '미나', streak: 21);
    const juno = Friend(
      id: 'juno',
      name: '준호',
      streak: 3,
      state: FriendState.changed,
    );

    testWidgets('친구가 없으면 초대가 보이고 코드로 찾기가 열린다', (tester) async {
      await open(tester);
      expect(find.text('친구 코드 PERCH-7K2Q'), findsOneWidget);
      expect(find.text('같이 기록할 친구를 불러보세요'), findsOneWidget);
      expect(find.text('친구 초대하기'), findsOneWidget);

      await tap(tester, '친구 코드로 찾기');
      expect(find.text('내 친구 코드 · PERCH-7K2Q'), findsOneWidget);
    });

    testWidgets('못 받았으면 친구가 없다고 하지 않고, 다시 받을 수 있다', (tester) async {
      friends
        ..now = const Friends(friends: [mina])
        ..error = Exception('offline');
      await open(tester);
      expect(find.text('같이 기록할 친구를 불러보세요'), findsNothing);
      expect(find.text('친구를 불러오지 못했어요'), findsOneWidget);

      friends.error = null;
      await tap(tester, '친구를 불러오지 못했어요');
      expect(find.text('미나'), findsOneWidget);
    });

    testWidgets('친구를 누르면 연속 기록과 대략적인 상태가 보인다', (tester) async {
      friends.now = const Friends(friends: [mina, juno]);
      await open(tester);
      expect(find.text('친구 2명'), findsOneWidget);
      expect(find.text('21일'), findsOneWidget);
      expect(find.text('변화 있음'), findsOneWidget);

      await tap(tester, '준호');
      expect(find.text('3일'), findsOneWidget);
      expect(find.text('변화 있음'), findsOneWidget);
      expect(find.textContaining('친구에게는 연속 기록, 오늘 기록했는지, 대략적인 상태만 공유돼요'), findsOneWidget);
    });

    testWidgets('상태를 모르면 안정이라고 하지 않고, 친구가 아니면 알려 준다', (tester) async {
      friends.now = const Friends(friends: [mina]);
      await open(tester, '/friends/mina');
      expect(find.text('안정'), findsNothing);
      expect(find.text('아직 알 수 없어요'), findsOneWidget);

      await open(tester, '/friends/gone');
      expect(find.text('친구 목록에 없는 사람이에요'), findsOneWidget);
    });

    testWidgets('친구 상세에서 새 친구의 알림을 열면 목록을 새로 받는다', (tester) async {
      friends.now = const Friends(friends: [mina]);
      await open(tester, '/friends/mina');
      friends.now = const Friends(
          friends: [mina, Friend(id: 'juno', name: '준호', streak: 1)]);
      GoRouter.of(tester.element(find.byType(FriendDetailScreen)))
          .go('${RoutePaths.profile}/friends/juno');
      await tester.pumpAndSettle();
      expect(find.text('준호'), findsWidgets);
      expect(find.text('친구 목록에 없는 사람이에요'), findsNothing);
    });

    testWidgets('받은 요청을 수락하면 친구 목록에 보인다', (tester) async {
      friends
        ..now = const Friends(requests: [PersonName(id: 'r1', name: '미나')])
        ..accepted = mina;
      await open(tester);
      expect(find.text('미나님이 친구 요청을 보냈어요'), findsOneWidget);

      await tap(tester, '수락');
      expect(find.text('미나님이 친구 요청을 보냈어요'), findsNothing);
      expect(find.text('친구 1명'), findsOneWidget);
      expect(find.text('미나님과 친구가 됐어요'), findsOneWidget);
      await letToastGo(tester);
    });

    testWidgets('차단은 확인을 받고, 차단한 사람은 코드 화면에서 푼다', (tester) async {
      friends.now = const Friends(requests: [PersonName(id: 'r1', name: '미나')]);
      await open(tester);
      await tap(tester, '차단');
      expect(friends.now.blocked, isEmpty);
      await tester.tap(find.text('차단').last);
      await letToastGo(tester);
      expect(find.text('미나님이 친구 요청을 보냈어요'), findsNothing);

      await tap(tester, '친구 코드로 찾기');
      await tap(tester, '차단한 사람 1명');
      await tap(tester, '차단 해제');
      expect(friends.now.blocked, isEmpty);
      expect(find.text('차단한 사람 1명'), findsNothing);
    });

    testWidgets('코드를 다 적으면 찾아서 요청을 보낸다', (tester) async {
      friends.codes['7K3M'] =
          const FoundPerson(name: '준호', relation: FriendRelation.none);
      await open(tester, '/friends/find');
      await tester.enterText(find.byType(EditableText), 'perch-7k3');
      await tester.pumpAndSettle();
      expect(friends.searched, isEmpty);

      await tester.enterText(find.byType(EditableText), 'perch-7k3m');
      await tester.pumpAndSettle();
      expect(find.text('준호'), findsOneWidget);
      await tap(tester, '친구 추가');
      expect(find.text('요청 보냄'), findsOneWidget);
      expect(find.text('준호님에게 친구 요청을 보냈어요'), findsOneWidget);
      await letToastGo(tester);

      await tester.enterText(find.byType(EditableText), '2222');
      await tester.pumpAndSettle();
      expect(find.textContaining('이 코드로는 찾을 수 없어요'), findsOneWidget);
    });

    testWidgets('함께 기록을 요청하면 기다리는 중이 된다', (tester) async {
      friends.now = const Friends(friends: [mina]);
      await open(tester, '/friends/mina');
      await tap(tester, '함께 연속 기록 시작하기');
      expect(find.text('요청 보냄 · 수락 대기 중'), findsOneWidget);
      expect(find.text('둘 다 기록한 날만 함께 연속 기록이 쌓여요'), findsOneWidget);
      expect(find.text('미나님에게 함께하기를 요청했어요'), findsOneWidget);
      await letToastGo(tester);
    });

    testWidgets('친구의 함께 기록 요청을 수락하고, 목록에도 보인다', (tester) async {
      friends.now = Friends(
        friends: [
          changed(mina, together: FriendTogether.received),
          changed(juno, together: FriendTogether.on, togetherDays: 5),
        ],
      );
      await open(tester);
      expect(find.text('친구 2명 · 함께 기록 1명'), findsOneWidget);
      expect(find.text('함께 5일'), findsOneWidget);

      await tap(tester, '함께 연속 기록을 하자고 해요');
      await tap(tester, '수락');
      expect(find.text('함께 연속 기록 중'), findsOneWidget);
      expect(find.text('미나님과 함께 연속 기록을 시작했어요'), findsOneWidget);
      await letToastGo(tester);
    });

    testWidgets('콕 찌르기와 응원은 한 번 누르면 잠긴다', (tester) async {
      friends.now = const Friends(friends: [mina]);
      await open(tester, '/friends/mina');
      expect(find.text('안부 보내기'), findsNothing);
      await tap(tester, '콕 찌르기');
      expect(find.text('미나님에게 콕! 보냈어요'), findsOneWidget);
      expect(find.text('콕 찌르기와 응원은 하루에 한 번씩 보낼 수 있어요'), findsOneWidget);
      await letToastGo(tester);

      friends.error = Exception('눌리지 않아야 한다');
      await tap(tester, '콕 찌르기');
      expect(find.text('처리하지 못했어요. 다시 시도해 주세요'), findsNothing);
      friends.error = null;
      await tap(tester, '응원');
      expect(find.text('응원을 보냈어요'), findsOneWidget);
      await letToastGo(tester);
    });

    testWidgets('이미 기록한 친구는 콕 찌를 수 없고, 변화가 있으면 안부를 보낸다',
        (tester) async {
      friends.now = Friends(friends: [changed(juno, recordedToday: true)]);
      await open(tester, '/friends/juno');
      expect(find.text('준호님은 오늘 기록을 마쳤어요'), findsOneWidget);
      expect(find.text('안부 보내기'), findsOneWidget);
      await tap(tester, '콕 찌르기');
      expect(friends.now.friends.single.poked, isFalse);
    });

    testWidgets('오늘 기록했는지 공유하지 않는 친구에게는 콕 찌르기가 없고 응원은 있다',
        (tester) async {
      friends.now = Friends(friends: [
        Friend.fromJson(const {
          'id': 'juno',
          'name': '준호',
          'streak': 4,
          'state': null,
          'recorded_today': null,
          'together': 'none',
          'together_days': 0,
          'poked': false,
          'cheered': false,
        }),
      ]);
      await open(tester, '/friends/juno');
      expect(find.text('콕 찌르기'), findsNothing);
      expect(find.textContaining('어제까지 보이고'), findsOneWidget);
      expect(find.text('준호님은 오늘 기록을 마쳤어요'), findsNothing);
      expect(find.text('아직 알 수 없어요'), findsOneWidget);
      await tap(tester, '응원');
      expect(find.text('응원을 보냈어요'), findsOneWidget);
      await letToastGo(tester);
    });

    testWidgets('확인한 뒤에만 친구를 끊고 프로필로 돌아간다', (tester) async {
      friends.now = Friends(
        friends: [changed(mina, together: FriendTogether.on, togetherDays: 5)],
      );
      await open(tester);
      await tap(tester, '미나');
      await tester.tap(find.byTooltip('더보기'));
      await tester.pumpAndSettle();
      await tap(tester, '친구 끊기');
      expect(find.textContaining('함께 연속 기록도 끝나요'), findsOneWidget);
      await tap(tester, '취소');
      expect(friends.now.friends, hasLength(1));

      await tester.tap(find.byTooltip('더보기'));
      await tester.pumpAndSettle();
      await tap(tester, '친구 끊기');
      await tester.tap(find.text('끊기'));
      await letToastGo(tester);
      expect(friends.now.friends, isEmpty);
      expect(friends.now.blocked, isEmpty);
      expect(find.text('같이 기록할 친구를 불러보세요'), findsOneWidget);
    });

    testWidgets('친구를 차단하면 끊기고 차단한 사람에 남는다', (tester) async {
      friends.now = const Friends(friends: [mina]);
      await open(tester, '/friends/mina');
      await tester.tap(find.byTooltip('더보기'));
      await tester.pumpAndSettle();
      await tap(tester, '차단');
      expect(friends.now.friends, hasLength(1));
      await tester.tap(find.text('차단'));
      await letToastGo(tester);
      expect(friends.now.friends, isEmpty);
      expect(friends.now.blocked.single.name, '미나');
      expect(find.byType(ProfileScreen), findsOneWidget);
    });

    testWidgets('긴 이름과 큰 글씨에도 넘치지 않는다', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const long = '아주아주아주아주긴이름을가진보호자입니다';
      friends
        ..now = const Friends(
          friends: [
            Friend(
              id: 'a',
              name: long,
              streak: 1234,
              state: FriendState.changed,
              recordedToday: true,
              together: FriendTogether.received,
              cheered: true,
            ),
          ],
          requests: [PersonName(id: 'r1', name: long)],
        )
        ..codes['7K3M'] = const FoundPerson(
          name: long,
          relation: FriendRelation.received,
          requestId: 'r1',
        );
      await open(tester);
      await open(tester, '/friends/a');
      await open(tester, '/friends/find');
      await tester.enterText(find.byType(EditableText), '7K3M');
      await tester.pumpAndSettle();
      expect(find.text('수락'), findsOneWidget);
    });
  });

  group('설정', () {
    testWidgets('언어를 바꾸면 화면이 바로 그 언어가 된다', (tester) async {
      await open(tester, '/settings');
      await tap(tester, '언어');
      await tap(tester, 'English');

      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(LocaleProvider.instance.locale, const Locale('en'));
    });

    testWidgets('친구에게 보이는 것을 하나씩 끄고, 저장하지 못하면 되돌린다',
        (tester) async {
      await open(tester, '/settings');
      await tap(tester, '친구에게 보이는 것');
      PerchToggle toggle(String label) => tester.widget(
            find.byWidgetPredicate(
              (w) => w is PerchToggle && w.semanticLabel == label,
            ),
          );
      expect(toggle('상태').value, isTrue);
      expect(toggle('오늘 기록했는지').value, isTrue);

      toggle('오늘 기록했는지').onChanged!(false);
      await tester.pumpAndSettle();
      expect(toggle('오늘 기록했는지').value, isFalse);
      expect(
        (friends.shared.state, friends.shared.recordedToday),
        (true, false),
      );

      friends.error = Exception('off');
      toggle('상태').onChanged!(false);
      await tester.pumpAndSettle();
      expect(toggle('상태').value, isTrue);
      expect(toggle('오늘 기록했는지').value, isFalse);
      expect(find.text('바꾸지 못했어요. 다시 시도해 주세요'), findsOneWidget);
      await letToastGo(tester);
    });

    testWidgets('정각의 알림 시간을 저장하면 시트의 시간과 같은 글로 알린다', (tester) async {
      for (final (language, choice, saved) in [
        ('ko', '오후 8시', '매일 오후 8시에 알려 드릴게요'),
        ('en', '8 PM', "We'll remind you every day at 8 PM"),
        ('zh', '晚上8点', '我们会在每天晚上8点提醒您'),
      ]) {
        await LocaleProvider.instance.setLocale(Locale(language));
        final l10n = lookupAppLocalizations(Locale(language));
        await tester.pumpWidget(const SizedBox.shrink()); // 앞의 상태를 비운다
        await open(tester, '/settings/notifications');
        await tap(tester, l10n.notificationSettings_reminderTime);
        await tap(tester, choice);
        await tap(tester, l10n.common_save);
        expect(notificationSettings.time, const TimeOfDay(hour: 20, minute: 0));
        expect(find.text(saved), findsOneWidget);
        await letToastGo(tester);
      }
    });

    testWidgets('직접 고른 시간도 정각이면 분을 빼고, 아니면 분까지 알린다', (tester) async {
      for (final (time, shown) in [
        (const TimeOfDay(hour: 0, minute: 0), '오전 12시'),
        (const TimeOfDay(hour: 19, minute: 0), '오후 7시'),
        (const TimeOfDay(hour: 19, minute: 30), '오후 7:30'),
      ]) {
        notificationSettings.time = time;
        await tester.pumpWidget(const SizedBox.shrink()); // 앞의 상태를 비운다
        await open(tester, '/settings/notifications');
        await tap(tester, '알림 시간');
        await tap(tester, '저장');
        expect(find.text('매일 $shown에 알려 드릴게요'), findsOneWidget);
        await letToastGo(tester);
      }
    });

    testWidgets('중국어는 시트, 토스트, 설정 줄이 하루의 때를 같은 말로 부른다', (tester) async {
      const language = Locale('zh');
      await LocaleProvider.instance.setLocale(language);
      final l10n = lookupAppLocalizations(language);
      for (final (hour, minute, shown) in [
        (0, 0, '凌晨0点'),
        (0, 30, '凌晨0:30'),
        (5, 0, '凌晨5点'),
        (9, 0, '上午9点'),
        (12, 0, '中午12点'),
        (17, 5, '下午5:05'),
        (18, 0, '晚上6点'),
        (21, 30, '晚上9:30'),
        (23, 0, '晚上11点'),
      ]) {
        notificationSettings.time = TimeOfDay(hour: hour, minute: minute);
        await tester.pumpWidget(const SizedBox.shrink()); // 앞의 상태를 비운다
        await open(tester, '/settings/notifications');
        expect(find.text('每天$shown'), findsOneWidget);
        await tap(tester, l10n.notificationSettings_reminderTime);
        expect(find.text(shown), findsOneWidget);
        await tap(tester, l10n.common_save);
        expect(find.text('我们会在每天$shown提醒您'), findsOneWidget);
        await letToastGo(tester);
      }
    });

    testWidgets('24시간제의 중국어는 정각도 숫자로만 적고, 한국어 토스트는 그대로다', (tester) async {
      tester.platformDispatcher.alwaysUse24HourFormatTestValue = true;
      addTearDown(tester.platformDispatcher.clearAlwaysUse24HourTestValue);
      for (final (language, time, saved) in [
        ('zh', const TimeOfDay(hour: 20, minute: 0), '我们会在每天20:00提醒您'),
        ('zh', const TimeOfDay(hour: 20, minute: 30), '我们会在每天20:30提醒您'),
        ('ko', const TimeOfDay(hour: 20, minute: 0), '매일 오후 8시에 알려 드릴게요'),
      ]) {
        await LocaleProvider.instance.setLocale(Locale(language));
        final l10n = lookupAppLocalizations(Locale(language));
        notificationSettings.time = time;
        await tester.pumpWidget(const SizedBox.shrink()); // 앞의 상태를 비운다
        await open(tester, '/settings/notifications');
        final shown = '20:${'${time.minute}'.padLeft(2, '0')}';
        expect(
          find.text(l10n.notificationSettings_everyDayAt(shown)),
          findsOneWidget,
        );
        await tap(tester, l10n.notificationSettings_reminderTime);
        if (language == 'zh') expect(find.text(shown), findsOneWidget);
        await tap(tester, l10n.common_save);
        expect(find.text(saved), findsOneWidget);
        await letToastGo(tester);
      }
    });

    testWidgets('로그아웃과 회원 탈퇴는 한 줄에 있고, 큰 글씨에서는 쌓인다', (tester) async {
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      Rect button(String label) => tester.getRect(find.ancestor(
            of: find.text(label),
            matching: find.byType(PerchButton),
          ));
      for (final (scale, sameRow) in [(1.0, true), (2.0, false)]) {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        await open(tester, '/settings');
        await tester.scrollUntilVisible(find.text('회원 탈퇴'), 200,
            scrollable: find.byType(Scrollable).first);
        await tester.pumpAndSettle();
        final (logout, delete) = (button('로그아웃'), button('회원 탈퇴'));
        expect(logout.top == delete.top, sameRow);
        if (!sameRow) expect(delete.top, greaterThanOrEqualTo(logout.bottom));
        for (final size in [logout.size, delete.size]) {
          expect(size.height, greaterThanOrEqualTo(44));
          expect(size.width, greaterThanOrEqualTo(44));
        }
      }
      await tap(tester, '회원 탈퇴');
      expect(find.text('로그아웃'), findsNothing);
    });

    testWidgets('앱 버전과 약관, 로그인 방법이 보인다', (tester) async {
      await open(tester, '/settings');
      expect(find.text('1.2.3'), findsOneWidget);
      expect(find.text('이메일 · Google'), findsOneWidget);
      await tap(tester, '이용약관');
      expect(find.textContaining('제1조'), findsWidgets);
    });

    testWidgets('급하지 않을 때도 병원 찾기를 연다', (tester) async {
      await open(tester, '/settings');
      await tap(tester, '조류 병원 찾기');
      expect(find.text(hospitalSearchPath), findsOneWidget);
    });

    testWidgets('질문을 누르면 답이 펼쳐지고 다시 누르면 접힌다', (tester) async {
      await open(tester, '/faq');
      const question = '사진 확인에 횟수 제한이 있어요?';
      expect(find.textContaining('다 쓰면 화면에서'), findsNothing);
      await tap(tester, question);
      expect(find.textContaining('다 쓰면 화면에서'), findsOneWidget);
      await tap(tester, question);
      expect(find.textContaining('다 쓰면 화면에서'), findsNothing);
    });
  });

  group('연결된 계정', () {
    testWidgets('하나를 끊으면 남은 마지막 방법에는 끊기가 없다', (tester) async {
      account = account.copyWith(linked: [_google]);
      when(() => auth.unlink(any()))
          .thenAnswer((_) async => account = account.copyWith(linked: []));
      await open(tester, '/settings/accounts');
      expect(find.textContaining('카카오'), findsNothing);
      expect(find.text('g@b.com'), findsOneWidget);

      await tap(tester, '연결 끊기');
      expect(find.textContaining('다른 기기에서는 로그아웃돼요'), findsOneWidget);
      verifyNever(() => auth.unlink(any()));
      await tester.tap(find.text('연결 끊기').last);
      await letToastGo(tester);

      verify(() => auth.unlink(_google)).called(1);
      expect(find.text('연결 끊기'), findsNothing);
      expect(find.text('로그인 방법이 하나뿐이면 연결을 끊을 수 없어요'), findsOneWidget);
    });

    testWidgets('소셜 하나로만 로그인하면 끊을 수 없다', (tester) async {
      account = const Account(
        id: 'user-a',
        hasPassword: false,
        linked: [_apple],
      );
      await open(tester, '/settings/accounts');
      expect(find.text('Apple'), findsOneWidget);
      expect(find.text('연결 끊기'), findsNothing);
      expect(find.text('이메일'), findsNothing);
    });
  });

  group('로그아웃', () {
    testWidgets('확인한 뒤에만 로그아웃한다', (tester) async {
      await open(tester, '/settings');
      await tap(tester, '로그아웃');
      expect(find.text('다시 로그인하면 기록을 그대로 불러와요.'), findsOneWidget);
      await tap(tester, '취소');
      verifyNever(() => auth.signOut());

      await tap(tester, '로그아웃');
      await tester.tap(find.text('로그아웃').last);
      await tester.pumpAndSettle();
      verify(() => auth.signOut()).called(1);
      expect(find.text('로그인 화면'), findsOneWidget);
    });

    testWidgets('보내지 못한 기록이 있으면 몇 개인지와 어떻게 되는지 알린다', (tester) async {
      when(() => auth.sendUnsentRecords()).thenAnswer((_) async => 3);
      await open(tester, '/settings');
      await tap(tester, '로그아웃');
      expect(find.textContaining('보내지 못한 기록이 3개'), findsOneWidget);
      expect(find.textContaining('그대로 불러와요'), findsNothing);
    });

    testWidgets('다시 로그인할 방법이 없으면 먼저 연결하라고 알린다', (tester) async {
      account = const Account(id: 'user-a', hasPassword: false);
      await open(tester, '/settings');
      await tap(tester, '로그아웃');
      expect(find.textContaining('다시 로그인할 방법이 없어요'), findsOneWidget);
    });
  });

  group('회원 탈퇴', () {
    const confirm = '모두 지워지고 되돌릴 수 없다는 걸 확인했어요';

    testWidgets('지워지는 것을 보여 주고, 확인해야 탈퇴할 수 있다', (tester) async {
      friends.now = const Friends(
        friends: [Friend(id: 'mina', name: '미나', streak: 1)],
      );
      await open(tester, '/settings/delete-account');
      expect(find.text('새 1마리와 모든 기록'), findsOneWidget);
      expect(find.text('친구 1명과의 연결'), findsOneWidget);
      expect(find.text('최고 21일'), findsOneWidget);

      await tap(tester, '탈퇴하기');
      verifyNever(() => auth.deleteAccount());

      await tap(tester, confirm);
      await tap(tester, '탈퇴하기');
      verify(() => auth.deleteAccount()).called(1);
      expect(find.text('로그인 화면'), findsOneWidget);
      await letToastGo(tester);
    });

    testWidgets('실패하면 로그인한 채로 남고 다시 할 수 있다', (tester) async {
      when(() => auth.deleteAccount()).thenThrow(Exception('offline'));
      await open(tester, '/settings/delete-account');
      await tap(tester, confirm);
      await tester.tap(find.text('탈퇴하기'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.textContaining('탈퇴하지 못했어요'), findsOneWidget);
      expect(find.text('탈퇴하기'), findsOneWidget);
      await letToastGo(tester);
    });
  });
}
