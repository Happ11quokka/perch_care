// 스펙의 "체중 → 사료 → 메모 → 다음 새 → 완료" 흐름 중 체중 부분 (H1 → S1 → H3).
// 사료 뒤는 그 단계를 만드는 티켓이 이어서 붙인다.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/body_shape.dart';
import 'package:perch_care/src/models/health_state.dart';
import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/models/weight_record.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/health_state_repository.dart';
import 'package:perch_care/src/repositories/weight_repository.dart';
import 'package:perch_care/src/router/app_shell.dart';
import 'package:perch_care/src/router/app_tab.dart';
import 'package:perch_care/src/router/route_helpers.dart';
import 'package:perch_care/src/router/routes/bird_routes.dart';
import 'package:perch_care/src/screens/records/records_home_screen.dart';
import 'package:perch_care/src/view_models/pet/active_pet_view_model.dart';
import 'package:perch_care/src/view_models/pet/bird_registration_view_model.dart';
import 'package:perch_care/src/view_models/pet/pet_list_view_model.dart';
import 'package:perch_care/src/widgets/bird_art.dart';

import '../support/record_screen_harness.dart';

class _MockWeightRepository extends Mock implements WeightRepository {}

class _HealthRepository implements HealthStateRepository {
  @override
  final ValueNotifier<int> recordsArrived = ValueNotifier(0);

  /// null이면 받지 못한다.
  HealthState? state;

  @override
  Future<HealthState> fetch(String petId) async =>
      state ?? (throw Exception('offline'));
}

class _PetList extends PetListViewModel {
  @override
  Future<List<Pet>> build() async => [testPet('p1')];
}

/// 네 단계를 마치고 완료 화면에 있는 새 등록.
class _RegisteredBird extends BirdRegistrationViewModel {
  @override
  BirdRegistrationState build() => BirdRegistrationState(
        step: BirdRegistrationStep.done,
        registered: testPet('p1'),
      );
}

void main() {
  late _MockWeightRepository repo;
  late List<WeightRecord> records;
  late _HealthRepository health;

  setUpAll(() => registerFallbackValue(
      WeightRecord(petId: 'p', date: DateTime(2026), weight: 1)));

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repo = _MockWeightRepository();
    records = [];
    health = _HealthRepository();
    when(() => repo.fetchLocal(petId: 'p1')).thenAnswer((_) async => records);
    when(() => repo.fetchAll(petId: 'p1')).thenAnswer((_) async => records);
    when(() => repo.saveRecord(any())).thenAnswer((i) async {
      final record = i.positionalArguments.single as WeightRecord;
      final saved = record.copyWith(
        id: 'm${records.length}',
        date: DateUtils.dateOnly(record.date),
        createdAt: DateTime.now(),
      );
      records = [...records, saved];
      return saved;
    });
  });

  WeightRecord record(int daysAgo, double weight) {
    final now = DateTime.now();
    return WeightRecord(
      id: 'old-$daysAgo',
      petId: 'p1',
      date: DateTime(now.year, now.month, now.day - daysAgo),
      weight: weight,
      recordedHour: 0,
      recordedMinute: 0,
      createdAt: DateTime(2026),
    );
  }

  Future<void> open(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final container = ProviderContainer(overrides: [
      weightRepositoryProvider.overrideWithValue(repo),
      healthStateRepositoryProvider.overrideWithValue(health),
      activePetViewModelProvider
          .overrideWith(() => ControllableActivePet(initial: testPet('p1'))),
      petListViewModelProvider.overrideWith(_PetList.new),
    ]);
    addTearDown(container.dispose);
    await tester.pumpWidget(
      recordTestApp(container: container, home: const RecordsHomeScreen()),
    );
    await pumpFrames(tester);
  }

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.text('체중 기록하기'));
    await tester.pumpAndSettle();
  }

  Future<WeightRecord> save(WidgetTester tester) async {
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    return verify(() => repo.saveRecord(captureAny())).captured.last
        as WeightRecord;
  }

  testWidgets('어제 값에서 시작해 버튼으로 고치고 저장하면 바로 보인다', (tester) async {
    records = [record(1, 38.9)];
    await open(tester);
    await openSheet(tester);
    expect(find.text('38.9'), findsOneWidget);
    expect(find.text('가운데 = 어제 38.9g'), findsOneWidget);

    await tester.tap(find.text('−0.1'));
    await tester.tap(find.text('−0.1'));
    await tester.tap(find.text('−0.1'));
    await tester.pump();
    expect(find.text('38.6'), findsOneWidget);

    final saved = await save(tester);
    expect(saved.weight, 38.6);
    expect(saved.hasTime, isTrue);
    expect(find.text('오늘 38.6g · 어제보다 0.3g 줄었어요'), findsOneWidget);
  });

  testWidgets('저장한 체중이 서버에 도착하면 건강 상태로 바뀐다', (tester) async {
    HealthState judged(double weight, HealthMessage message) => HealthState(
          petId: 'p1',
          message: message,
          lastWeight: weight,
          lastWeightDate: DateUtils.dateOnly(records.last.date),
        );
    records = [record(1, 38.9)];
    health.state = judged(38.9, HealthMessage.stable);
    await open(tester);
    expect(find.textContaining('평소와 비슷해요 · 지난 기록 38.9g'), findsOneWidget);
    expect(find.text('기록을 비교한 결과이며 진단이 아니에요'), findsOneWidget);

    await openSheet(tester);
    await tester.tap(find.text('38.9'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '30.0');
    await save(tester);
    // 아직 이 체중으로 계산한 상태가 아니다.
    expect(find.textContaining('평소와'), findsNothing);
    expect(find.text('오늘 30.0g · 어제보다 8.9g 줄었어요'), findsOneWidget);

    health.state = judged(30, HealthMessage.reweigh);
    health.recordsArrived.value++;
    await tester.pumpAndSettle();
    expect(find.text('한 번 더 재볼까요? · 오늘 30.0g'), findsOneWidget);
  });

  testWidgets('기록이 모자라면 비슷하다고 하지 않고 몇 번 더 필요한지 알린다', (tester) async {
    health.state = const HealthState(
      petId: 'p1',
      message: HealthMessage.needRecords,
      recordsNeeded: 4,
    );
    await open(tester);
    expect(find.text('아직 체중 기록이 없어요'), findsOneWidget);
    expect(find.text('4번 더 기록하면 평소와 비교할 수 있어요'), findsOneWidget);
  });

  testWidgets('첫 기록은 품종을 몰라도 시작값이 있고, 끌거나 직접 쳐서 고친다', (tester) async {
    await open(tester);
    expect(find.text('아직 체중 기록이 없어요'), findsOneWidget);
    await openSheet(tester);
    expect(find.text('첫 기록이에요'), findsOneWidget);

    await tester.drag(find.bySemanticsLabel('체중 다이얼'), const Offset(60, 0));
    await tester.pump();
    final dragged = double.parse(tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .firstWhere((t) => RegExp(r'^\d+\.\d$').hasMatch(t)));
    expect(dragged, greaterThan(50));

    await tester.tap(find.text(dragged.toStringAsFixed(1)));
    await tester.pump();
    await tester.enterText(find.byType(TextField), '92.4');

    expect((await save(tester)).weight, 92.4);
    expect(find.text('오늘 92.4g'), findsOneWidget);
  });

  testWidgets('측정 시간을 바꿔 저장한다', (tester) async {
    records = [record(1, 38.9)];
    await open(tester);
    await openSheet(tester);

    await tester.tap(find.textContaining('시간 바꾸기'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    // 0시 0분은 언제 돌려도 지금보다 늦지 않다.
    final fields = find.descendant(
      of: find.byType(TimePickerDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.first, '12');
    await tester.enterText(fields.last, '00');
    await tester.tap(find.text('오전'));
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();

    final saved = await save(tester);
    expect((saved.recordedHour, saved.recordedMinute), (0, 0));
  });

  group('체형', () {
    BirdArt art(WidgetTester tester) =>
        tester.widget<BirdArt>(find.byType(BirdArt).first);

    HealthState withShape(BodyShape shape, {double weight = 50}) => HealthState(
          petId: 'p1',
          message: HealthMessage.stable,
          lastWeight: weight,
          lastWeightDate: DateUtils.dateOnly(DateTime.now()),
          bodyShape: shape,
        );

    const plump = BodyShape(
      step: BodyStep.slightlyPlump,
      weight: 61,
      weightsUsed: 5,
      reference: (min: 35, idealMin: 42, idealMax: 58, max: 65),
    );

    testWidgets('첫 기록 전에는 흐린 새, 기록하면 바로 또렷한 새, 단계를 받으면 그 단계의 새', (tester) async {
      health.state = const HealthState(
        petId: 'p1',
        message: HealthMessage.needRecords,
        recordsNeeded: 4,
        bodyShape:
            BodyShape(unavailable: BodyShapeUnavailable.noRecentWeight),
      );
      await open(tester);
      expect(art(tester).faint, isTrue);
      expect(find.text('첫 체중을 기록하면 체형을 알려 드려요'), findsOneWidget);

      await openSheet(tester);
      await save(tester);
      expect((art(tester).faint, art(tester).step), (false, null));

      health.state = withShape(plump);
      health.recordsArrived.value++;
      await tester.pumpAndSettle();
      expect(art(tester).step, BodyStep.slightlyPlump);
    });

    testWidgets('새를 누르면 단계와 계산 방법을 본다', (tester) async {
      records = [record(0, 50)];
      health.state = withShape(plump);
      await open(tester);
      await tester.tap(find.bySemanticsLabel('체형 보기'));
      await tester.pumpAndSettle();
      expect(find.text('체형 4단계 · 조금 통통함'), findsOneWidget);
      expect(find.text('1단계 · 마름'), findsNothing);

      await tester.tap(find.text('단계와 계산 방법 보기'));
      await tester.pumpAndSettle();
      for (final row in [
        ('1단계 · 마름', '35g 미만'),
        ('2단계 · 조금 가벼움', '35~42g'),
        ('3단계 · 알맞음', '42~58g'),
        ('4단계 · 조금 통통함', '58~65g'),
        ('5단계 · 과체중', '65g 초과'),
      ]) {
        expect(find.text(row.$1), findsOneWidget);
        expect(find.text(row.$2), findsOneWidget);
      }
      expect(find.text('최근 체중 61.0g은 알맞은 범위보다 5% 무거워요'), findsOneWidget);
      expect(find.textContaining('마지막으로 잰 5일의 가운데 값'), findsOneWidget);
      expect(find.textContaining('월령'), findsNothing);
    });

    testWidgets('단계를 모르는 새는 추이와 까닭만 보인다', (tester) async {
      records = [record(1, 52), record(0, 50)];
      health.state = withShape(
        const BodyShape(unavailable: BodyShapeUnavailable.growing),
      );
      await open(tester);
      expect((art(tester).faint, art(tester).step), (false, null));
      await tester.tap(find.bySemanticsLabel('체형 보기'));
      await tester.pumpAndSettle();
      expect(find.text('체중 추이'), findsOneWidget);
      expect(find.text('오늘 50.0g · 어제보다 2.0g 줄었어요'), findsOneWidget);
      expect(find.text('자라는 시기라 체형 단계 대신 체중 추이를 보여 드려요'), findsOneWidget);
      expect(find.textContaining('단계 ·'), findsNothing);
      expect(find.text('단계와 계산 방법 보기'), findsNothing);
    });
  });

  group('새 등록을 마친 뒤', () {
    Future<void> openRegistered(WidgetTester tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      final container = ProviderContainer(overrides: [
        weightRepositoryProvider.overrideWithValue(repo),
      healthStateRepositoryProvider.overrideWithValue(health),
        activePetViewModelProvider
            .overrideWith(() => ControllableActivePet(initial: testPet('p1'))),
        petListViewModelProvider.overrideWith(_PetList.new),
        birdRegistrationViewModelProvider.overrideWith(_RegisteredBird.new),
      ]);
      addTearDown(container.dispose);

      StatefulShellBranch tab(AppTab tab, Widget screen,
              [List<RouteBase> routes = const []]) =>
          StatefulShellBranch(
              routes: [tabRootRoute(tab, screen, routes: routes)]);
      final router = GoRouter(
        navigatorKey: rootNavigatorKey,
        initialLocation: AppTab.records.path,
        routes: [
          StatefulShellRoute(
            builder: (_, _, shell) => AppShell(navigationShell: shell),
            navigatorContainerBuilder: (_, shell, children) =>
                AnimatedBranchContainer(
              currentIndex: shell.currentIndex,
              children: children,
            ),
            branches: [
              tab(AppTab.angbaksa, const SizedBox()),
              tab(AppTab.records, const RecordsHomeScreen()),
              tab(AppTab.profile, const Text('프로필 첫 화면'), birdRoutes),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        recordTestRouterApp(container: container, routerConfig: router),
      );
      await pumpFrames(tester);
      // 기록 탭을 이미 본 상태에서 프로필 탭의 새 추가로 들어간다.
      router.go('${AppTab.profile.path}/bird/new');
      await tester.pumpAndSettle();
      expect(find.byType(RecordsHomeScreen), findsNothing);
    }

    testWidgets('첫 체중 기록하기는 기록 탭에서 시트를 열고 그 새에 저장한다', (tester) async {
      await openRegistered(tester);
      await tester.tap(find.text('첫 체중 기록하기'));
      await tester.pumpAndSettle();
      expect(find.text('Bird p1 체중'), findsOneWidget);
      expect(find.text('첫 기록이에요'), findsOneWidget);

      final saved = await save(tester);
      expect((saved.petId, saved.weight), ('p1', 50.0));
      expect(find.text('오늘 50.0g'), findsOneWidget);
      // 한 번만 열린다.
      expect(find.text('첫 기록이에요'), findsNothing);
    });

    testWidgets('나중에를 고르면 기록 탭만 열린다', (tester) async {
      await openRegistered(tester);
      await tester.tap(find.text('나중에'));
      await tester.pumpAndSettle();
      expect(find.text('아직 체중 기록이 없어요'), findsOneWidget);
      expect(find.text('첫 기록이에요'), findsNothing);
      verifyNever(() => repo.saveRecord(any()));

      // 등록을 마친 화면이 프로필 탭에 남지 않는다.
      await tester.tap(find.text('프로필'));
      await tester.pumpAndSettle();
      expect(find.text('프로필 첫 화면'), findsOneWidget);
      expect(find.text('첫 체중 기록하기'), findsNothing);
    });
  });
}
