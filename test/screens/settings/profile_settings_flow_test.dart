// 프로필 탭과 설정의 흐름: 이름·언어 바꾸기, 로그인 방법, 로그아웃, 탈퇴.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/models/account.dart';
import 'package:perch_care/src/models/app_feature.dart';
import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/models/pet_birth.dart';
import 'package:perch_care/src/models/streak.dart';
import 'package:perch_care/src/providers/locale_provider.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/providers/service_providers.dart';
import 'package:perch_care/src/providers/today_provider.dart';
import 'package:perch_care/src/repositories/auth_repository.dart';
import 'package:perch_care/src/repositories/feature_switch_repository.dart';
import 'package:perch_care/src/repositories/pet_repository.dart';
import 'package:perch_care/src/repositories/streak_repository.dart';
import 'package:perch_care/src/router/route_helpers.dart';
import 'package:perch_care/src/router/route_paths.dart';
import 'package:perch_care/src/router/routes/settings_routes.dart';
import 'package:perch_care/src/screens/profile/profile_screen.dart';
import 'package:perch_care/src/services/storage/local_image_storage_service.dart';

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
    when(() => pets.getActivePetFromLocalCache()).thenAnswer((_) async => null);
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
          path: RoutePaths.profile,
          builder: (_, _) => const ProfileScreen(),
          routes: settingsRoutes,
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

  group('설정', () {
    testWidgets('언어를 바꾸면 화면이 바로 그 언어가 된다', (tester) async {
      await open(tester, '/settings');
      await tap(tester, '언어');
      await tap(tester, 'English');

      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(LocaleProvider.instance.locale, const Locale('en'));
    });

    testWidgets('앱 버전과 약관, 로그인 방법이 보인다', (tester) async {
      await open(tester, '/settings');
      expect(find.text('1.2.3'), findsOneWidget);
      expect(find.text('이메일 · Google'), findsOneWidget);
      await tap(tester, '이용약관');
      expect(find.textContaining('제1조'), findsWidgets);
    });

    testWidgets('질문을 누르면 답이 펼쳐지고 다시 누르면 접힌다', (tester) async {
      await open(tester, '/faq');
      const question = '사진 확인은 한 달에 몇 번 쓸 수 있어요?';
      expect(find.textContaining('월 10번까지'), findsNothing);
      await tap(tester, question);
      expect(find.textContaining('월 10번까지'), findsOneWidget);
      await tap(tester, question);
      expect(find.textContaining('월 10번까지'), findsNothing);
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
      await open(tester, '/settings/delete-account');
      expect(find.text('새 1마리와 모든 기록'), findsOneWidget);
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
