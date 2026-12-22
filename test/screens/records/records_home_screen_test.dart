// 스펙의 "체중 → 사료 → 메모 → 다음 새 → 완료" 흐름 (H1 → S1 → S2a → S3 → H8 → H11).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/daily_record.dart';
import 'package:perch_care/src/models/day_progress.dart';
import 'package:perch_care/src/models/meal.dart';
import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/models/registered_food.dart';
import 'package:perch_care/src/models/weight_record.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/daily_record_repository.dart';
import 'package:perch_care/src/repositories/meal_repository.dart';
import 'package:perch_care/src/repositories/registered_food_repository.dart';
import 'package:perch_care/src/repositories/weight_repository.dart';
import 'package:perch_care/src/router/app_shell.dart';
import 'package:perch_care/src/router/app_tab.dart';
import 'package:perch_care/src/router/route_helpers.dart';
import 'package:perch_care/src/router/routes/bird_routes.dart';
import 'package:perch_care/src/router/routes/food_routes.dart';
import 'package:perch_care/src/screens/records/records_home_screen.dart';
import 'package:perch_care/src/view_models/pet/active_pet_view_model.dart';
import 'package:perch_care/src/view_models/pet/bird_registration_view_model.dart';
import 'package:perch_care/src/view_models/pet/pet_list_view_model.dart';

import '../support/record_screen_harness.dart';

class _MockWeightRepository extends Mock implements WeightRepository {}

/// 기기에만 저장하는 사료 기록.
class _Meals implements MealRepository {
  List<Meal> meals = [];
  final saved = <Meal>[];

  @override
  Future<List<Meal>> fetchLocal({required String petId}) async =>
      [...meals.where((m) => m.petId == petId)];

  @override
  Future<List<Meal>> fetchRecent({required String petId}) =>
      fetchLocal(petId: petId);

  @override
  Future<Meal> save(Meal meal) async {
    final withId = meal.withId('meal-${meals.length}');
    saved.add(withId);
    meals = [...meals, withId];
    return withId;
  }
}

/// 기기에만 저장하는 오늘의 기운과 메모.
class _Notes extends Fake implements DailyRecordRepository {
  final days = <String, DayProgress>{};
  final saved = <DailyNote>[];

  @override
  Future<DayProgress> fetchLocal(String petId, DateTime day) async =>
      days[petId] ?? const DayProgress();

  @override
  Future<DailyRecord?> getByDate(String petId, DateTime date) async =>
      days[petId]?.note;

  @override
  Future<void> saveNote(DailyNote note) async {
    saved.add(note);
    final day = await fetchLocal(note.petId, note.date);
    days[note.petId] = DayProgress(
      note: DailyRecord(petId: note.petId, recordedDate: note.date)
          .withNote(note),
      skipped: day.skipped,
    );
  }

  @override
  Future<void> skipStep(String petId, DateTime day, RecordStep step) async {
    final before = await fetchLocal(petId, day);
    days[petId] =
        DayProgress(note: before.note, skipped: {...before.skipped, step});
  }
}

/// 기기에만 저장하는 등록 사료.
class _Foods implements RegisteredFoodRepository {
  List<RegisteredFood> foods = [];

  @override
  Future<List<RegisteredFood>> fetchLocal() async => foods;

  @override
  Future<List<RegisteredFood>> fetchAll() async => foods;

  @override
  Future<RegisteredFood> register(FoodDraft draft) async {
    final food = RegisteredFood(
      id: 'food-${foods.length}',
      name: draft.name,
      kind: draft.kind,
      nutrients: draft.nutrients,
    );
    foods = [...foods, food];
    return food;
  }

  @override
  Future<void> delete(String id) async =>
      foods = [...foods.where((f) => f.id != id)];
}

class _PetList extends PetListViewModel {
  _PetList(this.ids);

  final List<String> ids;

  @override
  Future<List<Pet>> build() async => [for (final id in ids) testPet(id)];
}

/// 서버 없이 바로 바뀌는 보고 있는 새.
class _ActivePet extends ControllableActivePet {
  _ActivePet() : super(initial: testPet('p1'));

  @override
  Future<void> switchPet(String petId) async => setPet(testPet(petId));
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
  late _Meals meals;
  late _Foods foods;
  late _Notes notes;
  late List<String> birds;

  setUpAll(() {
    registerFallbackValue(
        WeightRecord(petId: 'p', date: DateTime(2026), weight: 1));
    registerFallbackValue(DateTime(2026));
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repo = _MockWeightRepository();
    records = [];
    meals = _Meals();
    foods = _Foods();
    notes = _Notes();
    birds = ['p1'];
    Future<List<WeightRecord>> recordsOf(Invocation i) async => [
          ...records.where((r) => r.petId == i.namedArguments[#petId]),
        ];
    when(() => repo.fetchLocal(petId: any(named: 'petId')))
        .thenAnswer(recordsOf);
    when(() => repo.fetchAll(petId: any(named: 'petId')))
        .thenAnswer(recordsOf);
    when(() => repo.getRecordsByDateRange(any(), any(), any()))
        .thenAnswer((_) async => []);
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

  List<Override> overrides() => [
        weightRepositoryProvider.overrideWithValue(repo),
        mealRepositoryProvider.overrideWithValue(meals),
        registeredFoodRepositoryProvider.overrideWithValue(foods),
        dailyRecordRepositoryProvider.overrideWithValue(notes),
        activePetViewModelProvider.overrideWith(_ActivePet.new),
        petListViewModelProvider.overrideWith(() => _PetList(birds)),
      ];

  Future<void> open(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final container = ProviderContainer(overrides: [
      ...overrides(),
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

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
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

  Future<void> openWithRouter(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final container = ProviderContainer(overrides: [
    ...overrides(),
  ]);
    addTearDown(container.dispose);
    final router = GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: AppTab.records.path,
      routes: [
        tabRootRoute(AppTab.records, const RecordsHomeScreen(),
            routes: foodRoutes),
        tabRootRoute(AppTab.angbaksa, const Text('앵박사 첫 화면'),
              routes: const []),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      recordTestRouterApp(container: container, routerConfig: router),
    );
    await pumpFrames(tester);
  }

  group('체중 다음 사료', () {
    const powder = RegisteredFood(
        id: 'powder', name: '이유식 파우더', kind: FoodKind.formula);
    const pellet =
        RegisteredFood(id: 'pellet', name: '소형 펠릿', kind: FoodKind.pellet);

    Meal meal(int daysAgo, RegisteredFood food, double grams) {
      final now = DateTime.now();
      return Meal(
        id: 'old-$daysAgo-${food.id}',
        petId: 'p1',
        date: DateTime(now.year, now.month, now.day - daysAgo),
        hour: 20,
        minute: 0,
        foodId: food.id,
        foodName: food.name,
        grams: grams,
      );
    }

    testWidgets('마지막 사료와 양에서 시작하고, 사료를 바꾸면 그 사료의 양이 된다',
        (tester) async {
      records = [record(1, 38.9)];
      foods.foods = [pellet, powder];
      meals.meals = [meal(3, pellet, 9), meal(1, powder, 6)];
      await open(tester);
      await openSheet(tester);
      await save(tester);

      await tap(tester, '사료 기록하기');
      expect(find.text('Bird p1 사료'), findsOneWidget);
      expect(find.text('어제 6g · 이유식 파우더'), findsOneWidget);
      final wheel = find.bySemanticsLabel('사료 양');
      expect(tester.getSemantics(wheel), isSemantics(value: '6g'));

      await tester.tap(find.text('소형 펠릿'));
      await tester.pumpAndSettle();
      expect(tester.getSemantics(wheel), isSemantics(value: '9g'));

      // 가운데 아래 숫자를 누르면 1g 늘어난다.
      await tester.tapAt(tester.getCenter(wheel) + const Offset(0, 40));
      await tester.pumpAndSettle();
      await tester.tap(find.text('저장'));
      await tester.pumpAndSettle();

      final saved = meals.saved.single;
      expect((saved.petId, saved.foodId, saved.foodName, saved.grams),
          ('p1', 'pellet', '소형 펠릿', 10.0));
      expect(saved.date, DateUtils.dateOnly(DateTime.now()));
      expect(saved.hour, isNotNull);
      expect(find.text('Bird p1 사료'), findsNothing);
    });

    testWidgets('건너뛰면 사료 없이 체중만 남는다', (tester) async {
      foods.foods = [powder];
      await open(tester);
      await openSheet(tester);
      await save(tester);
      await tap(tester, '사료 기록하기');
      expect(find.text('이유식 파우더 첫 기록이에요'), findsOneWidget);

      await tester.tap(find.text('건너뛰기'));
      await tester.pumpAndSettle();
      expect(meals.saved, isEmpty);
      expect(find.text('Bird p1 사료'), findsNothing);
      expect(find.text('오늘 50.0g'), findsOneWidget);
      expect(find.text('메모 남기기'), findsOneWidget);
    });

    testWidgets('등록한 사료가 없으면 성분을 적어 등록하고 바로 기록한다', (tester) async {
      await openWithRouter(tester);
      await openSheet(tester);
      await save(tester);
      await tap(tester, '사료 기록하기');

      await tester.tap(find.text('사료 등록'));
      await tester.pumpAndSettle();
      expect(find.text('직접 입력하기'), findsOneWidget);

      // 이름이 없거나 성분이 말이 안 되면 등록하지 않는다.
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(1), '180');
      await tester.pump();
      expect(find.text('조단백질: 100%를 넘을 수 없어요'), findsOneWidget);
      await tester.ensureVisible(find.text('저장').last);
      await tester.tap(find.text('저장').last);
      await tester.pumpAndSettle();
      expect(foods.foods, isEmpty);
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      await tester.enterText(fields.at(0), ' 소형 펠릿 ');
      await tester.enterText(fields.at(1), '18');
      await tester.pump();
      expect(find.text('0.18g'), findsOneWidget);
      await tester.enterText(fields.at(5), '0.8');
      await tester.pump();
      expect(find.text('8mg'), findsOneWidget);
      // 쓰기를 마친 칸은 봉지에 적힌 모양으로 보인다.
      expect(find.text('18% 이상'), findsOneWidget);

      await tester.ensureVisible(find.text('저장').last);
      await tester.tap(find.text('저장').last);
      await tester.pumpAndSettle();
      final food = foods.foods.single;
      expect((food.name, food.kind), ('소형 펠릿', FoodKind.pellet));
      expect(food.nutrients.keys, [Nutrient.protein, Nutrient.calcium]);
      expect(find.text('소형 펠릿 첫 기록이에요'), findsOneWidget);

      await tester.tap(find.text('저장'));
      await tester.pumpAndSettle();
      expect((meals.saved.single.foodId, meals.saved.single.grams),
          (food.id, 5.0));
      await tester.pump(const Duration(seconds: 2));
    });
  });

  group('이어서 기록하기', () {
    const powder = RegisteredFood(
        id: 'powder', name: '이유식 파우더', kind: FoodKind.formula);

    /// 이름과 "오늘 기록함"이 함께 읽히는 새 칩.
    Finder recordedChip(String name) =>
        find.bySemanticsLabel(RegExp('$name\n오늘 기록함'));

    testWidgets('체중, 사료, 메모를 마치면 다음 새로 이어지고, 모두 마치면 완료가 보인다',
        (tester) async {
      birds = ['p1', 'p2'];
      foods.foods = [powder];
      records = [record(1, 38.9)];
      await open(tester);
      expect(recordedChip('Bird p1'), findsNothing);

      await tap(tester, '체중 기록하기');
      await save(tester);
      expect(recordedChip('Bird p1'), findsOneWidget);
      expect(recordedChip('Bird p2'), findsNothing);

      await tap(tester, '사료 기록하기');
      await tap(tester, '저장');
      expect(meals.saved.single.foodId, 'powder');

      await tap(tester, '메모 남기기');
      // 아무것도 적지 않으면 저장할 것이 없다.
      await tap(tester, '저장');
      expect(find.text('오늘 기운'), findsOneWidget);
      await tap(tester, '처져요');
      await tester.enterText(find.byType(TextField), ' 씨앗에 관심을 보여요 ');
      await tester.pump();
      await tap(tester, '저장');
      final note = notes.saved.single;
      expect((note.petId, note.date, note.mood, note.notes),
          ('p1', DateUtils.dateOnly(DateTime.now()), Mood.bad, '씨앗에 관심을 보여요'));

      await tap(tester, 'Bird p2도 기록하기');
      expect(find.text('아직 체중 기록이 없어요'), findsOneWidget);
      await tap(tester, '체중 기록하기');
      expect((await save(tester)).petId, 'p2');
      await tap(tester, '사료 기록하기');
      await tap(tester, '건너뛰기');
      await tap(tester, '메모 남기기');
      await tap(tester, '건너뛰기');

      expect(find.text('오늘 Bird p2 기록 완료'), findsOneWidget);
      expect((meals.saved.length, notes.saved.length), (1, 1));
      await tap(tester, 'Bird p1');
      expect(find.text('오늘 Bird p1 기록 완료'), findsOneWidget);
    });

    testWidgets('시트를 그냥 닫으면 그 단계에 머물고, 앱을 다시 켜면 남은 단계부터 한다',
        (tester) async {
      records = [record(0, 38.9)];
      foods.foods = [powder];
      await open(tester);
      await tap(tester, '사료 기록하기');
      await tester.tapAt(const Offset(195, 20));
      await tester.pumpAndSettle();
      expect(find.text('사료 기록하기'), findsOneWidget);

      await tap(tester, '사료 기록하기');
      await tap(tester, '건너뛰기');
      await tester.pumpWidget(const SizedBox());
      await open(tester);
      expect(find.text('메모 남기기'), findsOneWidget);
    });

    testWidgets('기운이 없어요면 저장한 뒤 앵박사로 갈 수 있다', (tester) async {
      records = [record(0, 38.9)];
      notes.days['p1'] = const DayProgress(skipped: {RecordStep.food});
      await openWithRouter(tester);
      await tap(tester, '메모 남기기');
      const link = '기운 없는 날이 이어지면 앵박사에게 물어보세요';
      expect(find.text(link), findsNothing);
      await tap(tester, '없어요');
      await tap(tester, link);

      expect(notes.saved.single.mood, Mood.sick);
      expect(find.text('앵박사 첫 화면'), findsOneWidget);
    });
  });

  group('새 등록을 마친 뒤', () {
    Future<void> openRegistered(WidgetTester tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      final container = ProviderContainer(overrides: [
      ...overrides(),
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
