// 스펙의 첫 새 흐름: 약관(O4) → 이름(O5) → 첫 새(O6~O10) → 첫 체중(S1) → 알림 시간(S8).
// 저장소만 가짜로 바꾸고 화면, 단계, 이동은 실제 것을 쓴다.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/app_feature.dart';
import 'package:perch_care/src/models/breed_standard.dart';
import 'package:perch_care/src/models/first_use.dart';
import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/models/weight_record.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/auth_repository.dart';
import 'package:perch_care/src/repositories/breed_repository.dart';
import 'package:perch_care/src/repositories/feature_switch_repository.dart';
import 'package:perch_care/src/repositories/notification_repository.dart';
import 'package:perch_care/src/repositories/notification_settings_repository.dart';
import 'package:perch_care/src/repositories/pet_repository.dart';
import 'package:perch_care/src/repositories/weight_repository.dart';
import 'package:perch_care/src/router/app_shell.dart';
import 'package:perch_care/src/router/app_tab.dart';
import 'package:perch_care/src/router/route_helpers.dart';
import 'package:perch_care/src/router/routes/auth_routes.dart';
import 'package:perch_care/src/router/routes/bird_routes.dart';
import 'package:perch_care/src/router/routes/first_use_routes.dart';
import 'package:perch_care/src/router/routes/records_tab.dart';
import 'package:perch_care/src/router/routes/shelter_routes.dart';
import 'package:perch_care/src/router/start_location.dart';
import 'package:perch_care/src/screens/records/records_home_screen.dart';
import 'package:perch_care/src/screens/shelter/shelter_setup_screen.dart';
import 'package:perch_care/src/view_models/auth/start_destination.dart';
import 'package:perch_care/src/view_models/first_use/first_use_view_model.dart';
import 'package:perch_care/src/view_models/pet/active_pet_view_model.dart';
import 'package:perch_care/src/view_models/pet/pet_list_view_model.dart';

import '../support/first_use_fakes.dart';
import '../support/record_screen_harness.dart';

class _MockWeightRepository extends Mock implements WeightRepository {}

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockPetRepository extends Mock implements PetRepository {}

class _MockNotificationRepository extends Mock
    implements NotificationRepository {}

class _NoBreeds implements BreedRepository {
  @override
  Future<List<BreedStandard>> getBreeds() async => [];
}

class _Switches implements FeatureSwitchRepository {
  _Switches(this.enabled);
  final Set<AppFeature> enabled;
  @override
  final Listenable userChanges = ValueNotifier<String?>('a');
  @override
  Future<Set<AppFeature>> lastKnown() async => enabled;
  @override
  Future<Set<AppFeature>> fetch() async => enabled;
}

void main() {
  late _MockWeightRepository weights;
  late FakeFirstUseRepository firstUse;
  late FakeNotificationSettingsRepository settings;
  late _MockAuthRepository auth;
  late _MockPetRepository pets;
  late _MockNotificationRepository notifications;
  Pet? bird;
  late List<WeightRecord> records;
  late ProviderContainer container;
  late GoRouter router;

  setUpAll(() {
    registerFallbackValue(
        WeightRecord(petId: 'p', date: DateTime(2026), weight: 1));
    registerFallbackValue(testPet('p1'));
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    records = [];
    weights = _MockWeightRepository();
    when(() => weights.fetchLocal(petId: 'p1'))
        .thenAnswer((_) async => records);
    when(() => weights.fetchAll(petId: 'p1')).thenAnswer((_) async => records);
    when(() => weights.saveRecord(any())).thenAnswer((i) async {
      final record = i.positionalArguments.single as WeightRecord;
      records = [record.copyWith(id: 'm1', createdAt: DateTime.now())];
      return records.single;
    });
    bird = null;
    pets = _MockPetRepository();
    when(() => pets.getActivePet(forceRefresh: any(named: 'forceRefresh')))
        .thenAnswer((_) async => bird);
    when(() => pets.getMyPets(forceRefresh: any(named: 'forceRefresh')))
        .thenAnswer((_) async => [?bird]);
    when(() => pets.upsertLocalCache(any())).thenAnswer((_) async {});
    when(() => pets.createPet(
          id: any(named: 'id'),
          name: any(named: 'name'),
          species: any(named: 'species'),
          breed: any(named: 'breed'),
          breedId: any(named: 'breedId'),
          birth: any(named: 'birth'),
          gender: any(named: 'gender'),
          adoptionDate: any(named: 'adoptionDate'),
        )).thenAnswer((_) async => bird = testPet('p1'));
    auth = _MockAuthRepository();
    when(() => auth.signOut()).thenAnswer((_) async {});
    settings = FakeNotificationSettingsRepository();
    notifications = _MockNotificationRepository();
    when(() => notifications.currentUserId).thenReturn(ValueNotifier('a'));
    when(() => notifications.fetch()).thenAnswer((_) async => []);
    when(() => notifications.subscribe())
        .thenAnswer((_) => const Stream.empty());
  });

  String location() => router.routerDelegate.currentConfiguration.uri.path;

  /// 로그인하거나 앱을 켠 것처럼 [step]에서 시작한다.
  Future<void> start(
    WidgetTester tester,
    FirstUseStep? step, {
    Set<AppFeature> features = const {},
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    firstUse = FakeFirstUseRepository(step: step, socialName: 'Jiwoo');
    container = ProviderContainer(overrides: [
      authRepositoryProvider.overrideWithValue(auth),
      weightRepositoryProvider.overrideWithValue(weights),
      firstUseRepositoryProvider.overrideWithValue(firstUse),
      notificationSettingsRepositoryProvider.overrideWithValue(settings),
      petRepositoryProvider.overrideWithValue(pets),
      notificationRepositoryProvider.overrideWithValue(notifications),
      breedRepositoryProvider.overrideWithValue(_NoBreeds()),
      featureSwitchRepositoryProvider.overrideWithValue(_Switches(features)),
    ]);
    addTearDown(container.dispose);
    await container.read(firstUseViewModelProvider.notifier).resume();

    StatefulShellBranch tab(AppTab tab, [List<RouteBase> routes = const []]) =>
        StatefulShellBranch(
            routes: [tabRootRoute(tab, Text('${tab.name} 화면'), routes: routes)]);
    router = GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: startLocation(startDestination(
        isLoggedIn: true,
        firstUseStep: container.read(firstUseViewModelProvider),
      )),
      routes: [
        ...authRoutes,
        ...firstUseRoutes,
        StatefulShellRoute(
          builder: (_, _, shell) => AppShell(navigationShell: shell),
          navigatorContainerBuilder: (_, shell, children) =>
              AnimatedBranchContainer(
            currentIndex: shell.currentIndex,
            children: children,
          ),
          branches: [
            tab(AppTab.angbaksa),
            StatefulShellBranch(routes: [recordsTabRoute]),
            tab(AppTab.profile, [...birdRoutes, ...shelterRoutes]),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      recordTestRouterApp(container: container, routerConfig: router),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> registerBird(
    WidgetTester tester, {
    String? title = '첫 새 등록',
  }) async {
    if (title != null) expect(find.text(title), findsOneWidget);
    await tester.enterText(find.byType(TextField), '콩이');
    await tester.pump();
    await tap(tester, '다음');
    await tap(tester, '잘 모르겠어요');
    await tap(tester, '다음');
    await tap(tester, '정확히 몰라요');
    await tap(tester, '1~3살');
    await tap(tester, '다음');
    await tap(tester, '건너뛰기');
    expect(find.textContaining('등록했어요'), findsOneWidget);
  }

  /// 새를 볼 틈이 지난 뒤 알림 시트가 뜬다.
  Future<void> waitForPrompt(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();
  }

  testWidgets('첫 새 등록, 첫 체중, 알림 시간으로 이어진다', (tester) async {
    await start(tester, FirstUseStep.terms);
    expect(find.text('서비스 이용에 동의해 주세요'), findsOneWidget);
    await tap(tester, '[필수] 이용약관');
    await tap(tester, '동의하고 계속하기'); // 아직 누를 수 없다
    expect(firstUse.consent, isNull);
    await tap(tester, '전체 동의');
    await tap(tester, '동의하고 계속하기');
    expect(firstUse.consent!.marketing, isTrue);

    // 소셜 로그인이 알려 준 이름을 고친다.
    expect(find.text('Jiwoo'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '지우');
    await tap(tester, '다음');
    expect(firstUse.nickname, '지우');

    await registerBird(tester);
    await tap(tester, '첫 체중 기록하기');
    expect(location(), AppTab.records.path);
    expect(find.text('Bird p1 체중'), findsOneWidget);
    expect(settings.log, isEmpty);

    await tap(tester, '저장');
    expect(findHealthText('첫 기록이에요 · 오늘 50.0g'), findsOneWidget);
    expect(find.text('내일도 잊지 않게 알려 드릴까요?'), findsNothing);
    await waitForPrompt(tester);
    expect(find.text('내일도 잊지 않게 알려 드릴까요?'), findsOneWidget);
    expect(settings.log, isEmpty); // 설명하기 전에는 권한을 묻지 않는다

    await tap(tester, '오전 9시');
    await tester.tap(find.text('알림 받기'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(settings.time, const TimeOfDay(hour: 9, minute: 0));
    expect(settings.log, ['save', 'permission']);
    expect(find.textContaining('매일 오전 9시에'), findsOneWidget);
    await drainSnackBars(tester);
    expect(container.read(firstUseViewModelProvider), isNull);
  });

  testWidgets('연결 없이 다른 새로 바꾼 뒤 새를 등록하면 등록한 새의 체중을 잰다',
      (tester) async {
    final registered = [testPet('p2'), testPet('p3')];
    bird = registered.first;
    when(() => pets.getMyPets(forceRefresh: any(named: 'forceRefresh')))
        .thenAnswer((_) async => [
              ...registered,
              if (bird!.id == 'p1') bird!,
            ]);
    when(() => pets.setActivePet('p3')).thenThrow(ActivePetNotSent());
    for (final id in ['p2', 'p3']) {
      when(() => weights.fetchLocal(petId: id)).thenAnswer((_) async => []);
      when(() => weights.fetchAll(petId: id)).thenAnswer((_) async => []);
    }
    await start(tester, null);
    router.go(AppTab.records.path);
    await tester.pumpAndSettle();
    await container.read(petListViewModelProvider.future);
    await container.read(activePetViewModelProvider.notifier).switchPet('p3');
    await tester.pumpAndSettle();
    expect(find.textContaining('Bird p3'), findsWidgets);

    router.goNamed(BirdRouteNames.register);
    await tester.pumpAndSettle();
    await registerBird(tester, title: null);
    await tap(tester, '첫 체중 기록하기');
    expect(location(), AppTab.records.path);
    expect(find.text('Bird p1 체중'), findsOneWidget);
    await tap(tester, '저장');
    expect(
      verify(() => weights.saveRecord(captureAny())).captured.single,
      isA<WeightRecord>().having((r) => r.petId, 'petId', 'p1'),
    );
    await waitForPrompt(tester);
    await tap(tester, '나중에');
  });

  testWidgets('쉼터 질문은 스위치가 켜졌을 때만 보인다', (tester) async {
    await start(tester, FirstUseStep.bird, features: {AppFeature.shelter});
    await registerBird(tester);
    await tap(tester, '첫 체중 기록하기');
    expect(find.text('Lopi 쉼터가 있나요?'), findsOneWidget);

    await tap(tester, '나중에 할게요');
    expect(find.text('Bird p1 체중'), findsOneWidget);
  });

  testWidgets('쉼터를 연결하다 닫아도 첫 체중으로 이어진다', (tester) async {
    await start(tester, FirstUseStep.bird, features: {AppFeature.shelter});
    await registerBird(tester);
    await tap(tester, '첫 체중 기록하기');
    // 연결 화면은 불빛이 계속 깜빡여 pumpAndSettle이 끝나지 않는다.
    await tester.tap(find.text('있어요 · 지금 연결하기'));
    await pumpFrames(tester);
    expect(find.byType(ShelterSetupScreen), findsOneWidget);

    await tester.tap(find.byTooltip('닫기'));
    await tester.pumpAndSettle();
    expect(find.byType(ShelterSetupScreen), findsNothing);
    expect(location(), AppTab.records.path);
    expect(find.text('Bird p1 체중'), findsOneWidget);
  });

  testWidgets('등록하지 않고 나가면 시작 탭이고, 새 등록 단계가 남는다', (tester) async {
    await start(tester, FirstUseStep.bird);
    await tester.tap(find.byTooltip('닫기'));
    await tester.pumpAndSettle();
    expect(location(), AppTab.start.path);

    expect(firstUse.step, FirstUseStep.bird);
  });

  testWidgets('첫 체중을 미루면 기록 탭이고, 알림은 기록한 뒤에 권한다', (tester) async {
    await start(tester, FirstUseStep.bird);
    await registerBird(tester);
    await tap(tester, '나중에');
    expect(find.byType(RecordsHomeScreen), findsOneWidget);
    await waitForPrompt(tester);
    expect(find.text('내일도 잊지 않게 알려 드릴까요?'), findsNothing);

    // 시트를 그냥 닫은 것은 기록이 아니다.
    await tap(tester, '체중 기록하기');
    await tester.tapAt(const Offset(10, 10));
    await waitForPrompt(tester);
    expect(find.text('내일도 잊지 않게 알려 드릴까요?'), findsNothing);

    await tap(tester, '체중 기록하기');
    await tap(tester, '저장');
    await waitForPrompt(tester);
    await tap(tester, '나중에');
    expect(settings.log, isEmpty);
    expect(firstUse.asked, isTrue);
  });

  testWidgets('알림을 고르기 전에 나갔으면 다시 켰을 때 묻고, 거절하면 켜는 법을 알린다',
      (tester) async {
    settings.answer = PushPermission.denied;
    bird = testPet('p1');
    await start(tester, FirstUseStep.reminder);
    expect(location(), AppTab.records.path);
    await waitForPrompt(tester);
    await tester.tap(find.text('알림 받기'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('휴대폰 설정에서 알림을 켜 주세요'), findsOneWidget);
    await drainSnackBars(tester);
  });

  testWidgets('이름을 정하다 뒤로 가면 로그아웃한다', (tester) async {
    await start(tester, FirstUseStep.nickname);
    await tester.tap(find.byTooltip('뒤로 가기'));
    await tester.pumpAndSettle();
    verify(() => auth.signOut()).called(1);
    expect(location(), '/login');
  });

  testWidgets('흐름이 없는 사용자는 들어오지 못한다', (tester) async {
    await start(tester, null);
    expect(location(), AppTab.start.path);
    router.go(firstUsePath);
    await tester.pumpAndSettle();
    expect(location(), AppTab.start.path);
  });

  testWidgets('약관이 바뀌면 필수 항목만 다시 묻고 쓰던 곳으로 간다', (tester) async {
    bird = testPet('p1');
    await start(tester, FirstUseStep.reagree);
    expect(find.text('약관이 바뀌었어요. 다시 동의해 주세요'), findsOneWidget);
    expect(find.text('[선택] 소식 · 혜택 알림'), findsNothing);

    // 뒤로 가도 로그아웃하지 않는다.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    verifyNever(() => auth.signOut());

    await tap(tester, '전체 동의');
    await tap(tester, '동의하고 계속하기');
    expect(firstUse.consent!.marketing, isNull);
    expect(location(), AppTab.start.path);
    expect(container.read(firstUseViewModelProvider), isNull);
  });

  testWidgets('다시 동의한 뒤 새를 등록하기 전이면 남은 단계로 이어진다', (tester) async {
    await start(tester, FirstUseStep.reagree);
    firstUse.afterReagree = FirstUseStep.nickname;
    await tap(tester, '전체 동의');
    await tap(tester, '동의하고 계속하기');
    expect(find.text('Jiwoo'), findsOneWidget);
  });

  testWidgets('다시 동의한 뒤 새가 있으면 기록 탭에서 이어진다', (tester) async {
    bird = testPet('p1');
    await start(tester, FirstUseStep.reagree);
    firstUse.afterReagree = FirstUseStep.weight;
    await tap(tester, '전체 동의');
    await tap(tester, '동의하고 계속하기');
    expect(location(), AppTab.records.path);
  });
}
