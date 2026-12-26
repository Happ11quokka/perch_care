// 쉼터 측정을 관리하는 흐름: 물어보기 → 답하기, 빼기 → 다시 넣기, 옮기기, 기기 상태와 연결 해제.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/app_feature.dart';
import 'package:perch_care/src/models/health_state.dart';
import 'package:perch_care/src/models/meal.dart';
import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/models/registered_food.dart';
import 'package:perch_care/src/models/shelter.dart';
import 'package:perch_care/src/models/shelter_reading.dart';
import 'package:perch_care/src/models/streak.dart';
import 'package:perch_care/src/models/weight_record.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/feature_switch_repository.dart';
import 'package:perch_care/src/repositories/health_state_repository.dart';
import 'package:perch_care/src/repositories/meal_repository.dart';
import 'package:perch_care/src/repositories/registered_food_repository.dart';
import 'package:perch_care/src/repositories/shelter_repository.dart';
import 'package:perch_care/src/repositories/streak_repository.dart';
import 'package:perch_care/src/repositories/weight_repository.dart';
import 'package:perch_care/src/router/app_shell.dart';
import 'package:perch_care/src/router/app_tab.dart';
import 'package:perch_care/src/router/notification_navigation.dart';
import 'package:perch_care/src/router/route_helpers.dart';
import 'package:perch_care/src/router/routes/shelter_routes.dart';
import 'package:perch_care/src/screens/records/day_detail.dart';
import 'package:perch_care/src/screens/records/records_home_screen.dart';
import 'package:perch_care/src/screens/shelter/my_shelters_section.dart';
import 'package:perch_care/src/screens/shelter/shelter_step_layout.dart';
import 'package:perch_care/src/view_models/pet/active_pet_view_model.dart';
import 'package:perch_care/src/view_models/pet/pet_list_view_model.dart';

import '../support/record_screen_harness.dart';

/// 서버가 아는 쉼터와 측정. 체중 기록은 이 측정에서 나온다.
class _Server {
  Shelter? shelter;
  List<ShelterReading> readings = [];
  bool online = true;

  /// 쉼터를 쓰는 새들의 최근 체중.
  Map<String, double?> usual = const {'p1': 38.6, 'p2': null};

  void change(Iterable<String> ids, {String? petId, bool excluded = false}) {
    if (!online) throw Exception('offline');
    readings = [
      for (final r in readings)
        !ids.contains(r.id)
            ? r
            : ShelterReading(
                id: r.id,
                shelterId: r.shelterId,
                date: r.date,
                hour: r.hour,
                minute: r.minute,
                weight: r.weight,
                petId: petId,
                excluded: excluded,
              ),
    ];
  }

  List<WeightRecord> weightsOf(String petId) => [
        for (final r in readings)
          if (r.petId == petId && !r.excluded)
            WeightRecord(
              id: r.id,
              petId: petId,
              date: r.date,
              weight: r.weight,
              recordedHour: r.hour,
              recordedMinute: r.minute,
              source: 'shelter',
              createdAt: DateTime(2026),
            ),
      ];
}

class _Shelters extends Fake implements ShelterRepository {
  _Shelters(this.server);
  final _Server server;

  @override
  Future<List<Shelter>> getMine() async => [?server.shelter];
  @override
  Future<List<ShelterReading>> getReadings() async =>
      server.shelter == null ? const [] : server.readings.reversed.toList();
  @override
  Future<List<ShelterQuestion>> getQuestions() async {
    final waiting = [
      for (final r in server.readings)
        if (r.petId == null && !r.excluded) r,
    ];
    return [
      if (waiting.isNotEmpty && server.shelter != null)
        ShelterQuestion(
          shelterId: 's1',
          date: waiting.first.date,
          readings: waiting,
          birds: [
            for (final MapEntry(:key, :value) in server.usual.entries)
              (petId: key, recentWeight: value),
          ],
        ),
    ];
  }

  @override
  Future<bool> setReadingBird(
    List<String> readingIds, {
    required String? from,
    required String? to,
  }) async {
    server.change(readingIds, petId: to ?? from, excluded: to == null);
    return true;
  }

  @override
  Future<void> restoreReading(String readingId) async => server.change(
        [readingId],
        petId: server.readings.firstWhere((r) => r.id == readingId).petId,
      );

  @override
  Future<Shelter> setAlerts(String shelterId, bool enabled) async {
    if (!server.online) throw Exception('offline');
    return server.shelter = _shelter(alerts: enabled);
  }

  @override
  Future<void> unlink(String shelterId) async => server.shelter = null;

  @override
  Future<bool> sawFirstWeight(String petId, DateTime day) async => true;

  @override
  Future<void> rememberFirstWeight(String petId, DateTime day) async {}
}

class _Weights extends Fake implements WeightRepository {
  _Weights(this.server);
  final _Server server;

  @override
  Future<List<WeightRecord>> fetchLocal({required String petId}) async =>
      server.weightsOf(petId);
  @override
  Future<List<WeightRecord>> fetchAll({required String petId}) async =>
      server.weightsOf(petId);
}

class _Meals extends Fake implements MealRepository {
  @override
  Future<List<Meal>> fetchLocal({required String petId}) async => const [];
  @override
  Future<List<Meal>> fetchRecent({required String petId}) async => const [];
}

class _Foods extends Fake implements RegisteredFoodRepository {
  @override
  Future<List<RegisteredFood>> fetchLocal() async => const [];
  @override
  Future<List<RegisteredFood>> fetchAll() async => const [];
}

class _Health extends Fake implements HealthStateRepository {
  @override
  Future<AlertLimits?> alertLimits(String petId) async => null;

  @override
  final ValueNotifier<int> recordsArrived = ValueNotifier(0);
  @override
  Future<HealthState?> fetch(String petId) async => null;
}

class _Streaks extends Fake implements StreakRepository {
  @override
  final Listenable changes = ChangeNotifier();
  @override
  Future<Streak?> local() async => null;
  @override
  Future<Streak?> fetch() async => null;
}

class _Switches extends Fake implements FeatureSwitchRepository {
  @override
  final Listenable userChanges = ValueNotifier<String?>('a');
  @override
  Future<Set<AppFeature>> lastKnown() async => {AppFeature.shelter};
  @override
  Future<Set<AppFeature>> fetch() async => {AppFeature.shelter};
}

class _PetList extends PetListViewModel {
  @override
  Future<List<Pet>> build() async => [testPet('p1'), testPet('p2')];
}

Shelter _shelter({
  bool connected = true,
  bool alerts = true,
  int battery = 72,
}) =>
    Shelter(
      id: 's1',
      serial: 'LV7K2Q',
      petIds: const ['p1', 'p2'],
      connected: connected,
      batteryPercent: battery,
      lowBattery: battery <= 20,
      firmware: '1.0.0',
      todayCount: 4,
      alertsEnabled: alerts,
      lastSeenAt: DateTime(2026, 3, 21, 9),
    );

void main() {
  late _Server server;
  late GoRouter router;
  final today = DateUtils.dateOnly(DateTime.now());

  ShelterReading reading(
    String id,
    double weight, {
    int hour = 0,
    String? petId,
  }) =>
      ShelterReading(
        id: id,
        shelterId: 's1',
        date: today,
        hour: hour,
        minute: 5,
        weight: weight,
        petId: petId,
      );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    server = _Server()..shelter = _shelter();
  });

  Future<void> open(WidgetTester tester, {double textScale = 1}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.view.reset);
    final container = ProviderContainer(overrides: [
      shelterRepositoryProvider.overrideWithValue(_Shelters(server)),
      weightRepositoryProvider.overrideWithValue(_Weights(server)),
      mealRepositoryProvider.overrideWithValue(_Meals()),
      registeredFoodRepositoryProvider.overrideWithValue(_Foods()),
      healthStateRepositoryProvider.overrideWithValue(_Health()),
      streakRepositoryProvider.overrideWithValue(_Streaks()),
      featureSwitchRepositoryProvider.overrideWithValue(_Switches()),
      activePetViewModelProvider
          .overrideWith(() => ControllableActivePet(initial: testPet('p1'))),
      petListViewModelProvider.overrideWith(_PetList.new),
    ]);
    addTearDown(container.dispose);
    router = GoRouter(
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
            for (final tab in AppTab.values)
              StatefulShellBranch(routes: [
                tabRootRoute(
                  tab,
                  switch (tab) {
                    AppTab.records => const RecordsHomeScreen(),
                    AppTab.profile => const MySheltersSection(),
                    _ => Text('${tab.name} 화면'),
                  },
                  routes: tab == AppTab.profile ? shelterRoutes : const [],
                ),
              ]),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      recordTestRouterApp(container: container, routerConfig: router),
    );
    await pumpFrames(tester);
  }

  Future<void> tapOn(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, Pattern text) =>
      tapOn(tester, find.textContaining(text).last);

  /// 무게가 [weight]인 측정의 더 보기.
  Future<void> more(WidgetTester tester, String weight) =>
      tapOn(tester, find.bySemanticsLabel(RegExp('^$weight.*더 보기\$')));

  Future<void> openPath(WidgetTester tester, String path) async {
    router.go(path);
    await tester.pumpAndSettle();
  }

  testWidgets('어느 새인지 모르면 묻고, 답하면 그 새의 체중이 된다', (tester) async {
    server.readings = [reading('a', 52.4)];
    await open(tester);
    expect(find.textContaining('52.4g'), findsOneWidget);
    expect(server.weightsOf('p1'), isEmpty);

    await tapText(tester, '쉼터에 오른 새가 누구였나요?');
    expect(find.text('평소 38.6g'), findsOneWidget);
    expect(find.text('최근 체중 없음'), findsOneWidget);
    await tapOn(tester, find.text('평소 38.6g'));
    expect(find.text('Bird p1 기록에 넣었어요'), findsOneWidget);
    expect(server.weightsOf('p1').single.weight, 52.4);
    expect(find.textContaining('Lopi 쉼터가 52.4g'), findsOneWidget);
    await drainSnackBars(tester);
  });

  for (final (title, usual, reason) in [
    (
      '평소와 다르면 보고 있는 새와 다르다고',
      {'p2': 68.0, 'p1': 38.6},
      '평소 Bird p1 38.6g과 달라요',
    ),
    ('비교할 체중이 없으면 까닭 없이', {'p1': null, 'p2': null}, null),
    (
      '비슷한 두 마리가 있으면 둘이 비슷하다고',
      {'p1': 51.0, 'p2': 53.0},
      '(Bird p1과(와) Bird p2의 평소 체중이 비슷해요)',
    ),
    ('한 마리만 비슷하면 까닭 없이', {'p1': 51.0, 'p2': 61.0}, null),
  ]) {
    testWidgets('어느 새인지 물을 때 $title 묻는다', (tester) async {
      server.usual = usual;
      server.readings = [reading('a', 52.4)];
      await open(tester);
      await tapText(tester, '쉼터에 오른 새가 누구였나요?');
      expect(find.text('Bird p1'), findsWidgets);
      expect(
        find.textContaining(reason ?? '('),
        reason == null ? findsNothing : findsOneWidget,
      );
      expect(
        find.textContaining('달라요'),
        reason?.contains('달라요') ?? false ? findsOneWidget : findsNothing,
      );
    });
  }

  testWidgets('여러 번이면 한 번에 묻고, 섞였으면 나누어 답한다', (tester) async {
    server.readings = [
      reading('a', 40),
      reading('b', 40.5, hour: 1),
      reading('c', 41, hour: 2),
    ];
    await open(tester);
    await tapText(tester, '오늘 · 3번 쟀어요');
    await tapOn(tester, find.text('40.5g'));
    await tapOn(tester, find.text('최근 체중 없음'));
    expect([for (final r in server.weightsOf('p2')) r.weight], [40, 41]);

    await tapText(tester, '쉼터에 오른 새가 누구였나요?');
    await tapText(tester, '이 중에 없어요');
    expect(server.readings[1].excluded, isTrue);
    expect(find.textContaining('누구였나요'), findsNothing);
    await drainSnackBars(tester);
  });

  testWidgets('오늘 측정을 빼면 다음 값이 대표가 되고, 뺀 측정을 다시 넣는다', (tester) async {
    server.readings = [
      reading('a', 38.6, petId: 'p1'),
      reading('b', 39.4, hour: 1, petId: 'p1'),
    ];
    await open(tester);
    await tapText(tester, 'Lopi 쉼터가 38.6g');
    expect(find.text('오늘 쉼터 측정 · Bird p1'), findsOneWidget);
    expect(find.textContaining('가장 먼저 잰 안정 값'), findsOneWidget);

    await more(tester, '38.6g');
    await tapText(tester, '이 측정 빼기');
    expect(find.textContaining('다시 넣을 수 있어요'), findsOneWidget);
    await tapOn(tester, find.text('빼기'));
    expect(server.weightsOf('p1').single.weight, 39.4);
    // 뺀 측정은 뺐다고 보이고, 대표는 다음 값이다.
    expect(find.textContaining('뺀 측정'), findsOneWidget);
    expect(find.text('39.4g'), findsNWidgets(2));

    await more(tester, '38.6g');
    expect(find.text('이 측정 빼기'), findsNothing);
    await tapText(tester, '다시 넣기');
    expect(find.text('이 측정을 다시 넣었어요'), findsOneWidget);
    expect(find.textContaining('뺀 측정'), findsNothing);
    expect(find.text('38.6g'), findsNWidgets(2));
    await drainSnackBars(tester);
  });

  testWidgets('오늘 측정은 시각, 값, 오늘 체중이 한 줄이고 큰 글씨에서는 두 줄이다',
      (tester) async {
    server.readings = [reading('a', 38.6, petId: 'p1')];
    double middle(Finder text) => tester.getCenter(text.last).dy;
    Future<bool> inOneLine(double textScale) async {
      await open(tester, textScale: textScale);
      await tapText(tester, 'Lopi 쉼터가 38.6g');
      final weight = middle(find.text('38.6g'));
      return [find.textContaining('12:05'), find.textContaining('오늘 체중')]
          .every((text) => (middle(text) - weight).abs() < 4);
    }

    expect(await inOneLine(1), isTrue);
    await tester.pumpWidget(const SizedBox());
    expect(await inOneLine(2), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('날짜 상세에서 다른 새로 옮긴다', (tester) async {
    server.readings = [
      reading('a', 38.6, petId: 'p1'),
      reading('b', 39.4, hour: 1, petId: 'p1'),
    ];
    await open(tester);
    await tapText(tester, 'Lopi 쉼터가 38.6g');
    await tapText(tester, '이날 기록 전체 보기');
    expect(find.byType(DayDetailView), findsOneWidget);
    await more(tester, '38.6g');
    await tapText(tester, '다른 새로 옮기기');
    await tapOn(tester, find.text('Bird p2').last);
    expect(server.weightsOf('p2').single.weight, 38.6);
    expect(server.weightsOf('p1').single.weight, 39.4);
    await drainSnackBars(tester);
  });

  testWidgets('뺀 측정은 쉼터의 측정 목록에 남고, 어느 새도 아니라던 것을 되돌리면 다시 묻는다',
      (tester) async {
    server.readings = [reading('a', 52.4)];
    server.change(['a'], excluded: true);
    await open(tester);
    await openPath(tester, shelterReadingsPath('s1'));
    expect(find.textContaining('어느 새도 아님 · 뺀 측정'), findsOneWidget);
    await more(tester, '52.4g');
    expect(find.text('다른 새로 옮기기'), findsNothing);
    await tapText(tester, '다시 넣기');
    expect(find.text('쉼터에 오른 새가 누구였나요?'), findsOneWidget);
    await tapText(tester, '52.4g');
    await tapOn(tester, find.text('평소 38.6g'));
    expect(server.weightsOf('p1').single.weight, 52.4);
    await drainSnackBars(tester);
  });

  testWidgets('바꾸지 못하면 알리고 그대로 둔다', (tester) async {
    server.readings = [reading('a', 52.4)];
    await open(tester);
    server.online = false;
    await tapText(tester, '쉼터에 오른 새가 누구였나요?');
    await tapOn(tester, find.text('평소 38.6g'));
    expect(find.textContaining('바꾸지 못했어요'), findsOneWidget);
    expect(find.textContaining('쉼터에 오른 새가 누구였나요?'), findsOneWidget);
    await drainSnackBars(tester);
  });

  testWidgets('기기 상태를 보고 알림을 끄고 연결을 끊는다', (tester) async {
    server.readings = [
      reading('a', 38.6, petId: 'p1'),
      reading('b', 52.4, hour: 1),
    ];
    await open(tester);
    await openPath(tester, AppTab.profile.path);
    await tapText(tester, '연결됨 · 배터리 72%');
    expect(find.text('연결됨 · 배터리 72% · 오늘 4번 측정'), findsOneWidget);
    expect(find.byType(ShelterAttentionDot), findsNothing);
    expect(find.text('물어볼 측정 1건'), findsOneWidget);
    await tapOn(tester, find.bySemanticsLabel(RegExp('^쉼터 알림')));
    expect(server.shelter!.alertsEnabled, isFalse);
    await tapText(tester, '기기 정보');
    expect(find.text('1.0.0'), findsOneWidget);

    await tapText(tester, '연결 해제');
    expect(find.textContaining('체중 기록은 그대로 남아요'), findsOneWidget);
    expect(find.textContaining('측정 1개는 기록에 들어가지 않아요'), findsOneWidget);
    await tapOn(tester, find.text('끊기'));
    expect(server.shelter, isNull);
    expect(find.text('Lopi 쉼터 연결'), findsOneWidget);
    expect(server.weightsOf('p1').single.weight, 38.6);
    await drainSnackBars(tester);
  });

  testWidgets('배터리가 부족하거나 끊기면 기록 탭에서 기기 화면으로 간다', (tester) async {
    server.shelter = _shelter(battery: 15);
    await open(tester);
    await tapText(tester, 'Lopi 쉼터 배터리 15%');
    expect(find.textContaining('USB-C로 충전해'), findsOneWidget);
    expect(find.textContaining('배터리 15% · 충전해 주세요 · 오늘'), findsOneWidget);
    expect(find.byType(ShelterAttentionDot), findsOneWidget);

    server.shelter = _shelter(connected: false);
    await openPath(tester, AppTab.records.path);
    await tapText(tester, 'Lopi 쉼터와 연결이 끊겼어요');
    expect(find.textContaining('마지막 연락'), findsOneWidget);
    expect(find.textContaining('배터리 72%'), findsNothing);
    expect(find.textContaining('연결이 끊겼어요 ·'), findsOneWidget);
    expect(find.byType(ShelterAttentionDot), findsOneWidget);
  });

  testWidgets('내 기기에서 충전하거나 다시 연결해야 할 때를 안다', (tester) async {
    server.shelter = _shelter(battery: 15);
    await open(tester);
    await openPath(tester, AppTab.profile.path);
    expect(find.text('배터리 15% · 충전해 주세요'), findsOneWidget);

    server.shelter = _shelter(connected: false, battery: 15);
    await openPath(tester, AppTab.records.path);
    await openPath(tester, AppTab.profile.path);
    expect(find.text('연결이 끊겼어요'), findsOneWidget);
    // 끊긴 기기의 배터리는 지금 값이 아니다.
    expect(find.textContaining('배터리'), findsNothing);
  });

  testWidgets('알림은 그 쉼터의 화면을 열고, 대상이 없으면 열지 않는다', (tester) async {
    server.readings = [reading('a', 52.4)];
    await open(tester);
    await openPath(
      tester,
      notificationLocation({'type': 'shelter_question', 'shelter_id': 's1'})!,
    );
    expect(find.textContaining('52.4g'), findsOneWidget);
    await openPath(
      tester,
      notificationLocation({'type': 'shelter_battery', 'shelter_id': 's1'})!,
    );
    expect(find.text('영점 다시 맞추기'), findsOneWidget);
    expect(notificationLocation({'type': 'shelter_battery'}), isNull);
    // 알림을 받은 뒤 연결을 끊었다.
    server.shelter = null;
    await openPath(tester, shelterDevicePath('gone'));
    expect(find.textContaining('이 기기의 연결이 끊겼어요'), findsOneWidget);
  });

  testWidgets('글자를 크게 해도 넘치지 않는다', (tester) async {
    server.readings = [
      reading('a', 52.4),
      reading('b', 52.6, hour: 1),
      reading('c', 38.6, petId: 'p1'),
    ];
    await open(tester, textScale: 2);
    for (final path in [shelterDevicePath('s1'), shelterReadingsPath('s1')]) {
      await openPath(tester, path);
      expect(tester.takeException(), isNull, reason: path);
    }
    await tapText(tester, '2번 쟀어요');
    expect(tester.takeException(), isNull);
  });
}
