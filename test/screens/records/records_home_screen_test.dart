// 스펙의 "체중 → 사료 → 메모 → 다음 새 → 완료" 흐름 중 체중 부분 (H1 → S1 → H3).
// 사료 뒤는 그 단계를 만드는 티켓이 이어서 붙인다.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/models/streak.dart';
import 'package:perch_care/src/models/weight_record.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/streak_repository.dart';
import 'package:perch_care/src/repositories/weight_repository.dart';
import 'package:perch_care/src/router/app_shell.dart';
import 'package:perch_care/src/router/app_tab.dart';
import 'package:perch_care/src/router/route_helpers.dart';
import 'package:perch_care/src/router/routes/bird_routes.dart';
import 'package:perch_care/src/screens/records/records_home_screen.dart';
import 'package:perch_care/src/view_models/pet/active_pet_view_model.dart';
import 'package:perch_care/src/view_models/pet/bird_registration_view_model.dart';
import 'package:perch_care/src/view_models/pet/pet_list_view_model.dart';

import '../support/record_screen_harness.dart';

class _MockWeightRepository extends Mock implements WeightRepository {}

class _PetList extends PetListViewModel {
  @override
  Future<List<Pet>> build() async => [testPet('p1')];
}

/// 어제까지 [days]일째이고, 기기에 저장한 체중을 더해 돌려준다.
class _Streaks implements StreakRepository {
  _Streaks(this.days, this.saved);

  final int days;
  final List<WeightRecord> Function() saved;

  @override
  final Listenable changes = ChangeNotifier();

  @override
  Future<Streak?> local() async {
    final now = DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1, 12);
    String key(DateTime d) => d.toIso8601String().split('T').first;
    final streak = Streak.fromJson({
      'best': 12,
      'has_uncounted_history': false,
      'last_run': {
        'length': days,
        'day': key(yesterday),
        'entered_at': yesterday.toUtc().toIso8601String(),
        'utc_offset_minutes': yesterday.timeZoneOffset.inMinutes,
      },
      'recent_days': [key(yesterday)],
      'last_weighed': <String, dynamic>{},
    });
    return saved().where((r) => r.id!.startsWith('m')).fold<Streak>(
          streak,
          (s, r) => s.add(r.petId, r.date, StreakEntry.now(now)),
        );
  }

  @override
  Future<Streak?> fetch() => local();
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

  setUpAll(() => registerFallbackValue(
      WeightRecord(petId: 'p', date: DateTime(2026), weight: 1)));

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repo = _MockWeightRepository();
    records = [];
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

  Future<void> open(WidgetTester tester, {int streak = 3}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final container = ProviderContainer(overrides: [
      weightRepositoryProvider.overrideWithValue(repo),
      streakRepositoryProvider
          .overrideWithValue(_Streaks(streak, () => records)),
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

  testWidgets('그날 첫 체중을 저장하면 배지가 하루 늘고, 두 번째에는 늘지 않는다', (tester) async {
    await open(tester, streak: 3);
    expect(find.text('3일째 · 오늘 1마리 중 0마리 기록'), findsOneWidget);

    await openSheet(tester);
    await save(tester);
    expect(find.text('4일째 +1 · 오늘 1마리 중 1마리 기록'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('최고 기록 12일'), findsNothing);

    await openSheet(tester);
    await save(tester);
    expect(find.text('4일째 · 오늘 1마리 중 1마리 기록'), findsOneWidget);

    await tester.tap(find.textContaining('4일째'));
    await tester.pumpAndSettle();
    expect(find.text('최고 기록 12일'), findsOneWidget);
    expect(find.textContaining('지난 날짜를 나중에 채우면'), findsOneWidget);
  });

  testWidgets('7일이 되면 연속 기록 시트가 저절로 한 번 열린다', (tester) async {
    await open(tester, streak: 6);
    await openSheet(tester);
    await save(tester);
    const praise = '7일 연속 기록했어요! 일주일이 쌓였어요';
    expect(find.text(praise), findsNothing);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text(praise), findsOneWidget);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await openSheet(tester);
    await save(tester);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text(praise), findsNothing);
  });

  testWidgets('다른 시트를 열어 두었으면 축하 시트를 겹쳐 열지 않는다', (tester) async {
    await open(tester, streak: 6);
    await openSheet(tester);
    await save(tester);
    await openSheet(tester);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.textContaining('일주일이 쌓였어요'), findsNothing);

    // 그 시트를 닫으면 그때 연다.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.textContaining('일주일이 쌓였어요'), findsOneWidget);
  });

  group('새 등록을 마친 뒤', () {
    Future<void> openRegistered(WidgetTester tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      final container = ProviderContainer(overrides: [
        weightRepositoryProvider.overrideWithValue(repo),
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
