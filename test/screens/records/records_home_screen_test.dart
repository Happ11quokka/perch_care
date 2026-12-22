// 스펙의 "체중 → 사료 → 메모 → 다음 새 → 완료" 흐름 중 체중 부분 (H1 → S1 → H3).
// 사료 뒤는 그 단계를 만드는 티켓이 이어서 붙인다.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/models/weight_record.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/weight_repository.dart';
import 'package:perch_care/src/screens/records/records_home_screen.dart';
import 'package:perch_care/src/view_models/pet/active_pet_view_model.dart';
import 'package:perch_care/src/view_models/pet/pet_list_view_model.dart';

import '../support/record_screen_harness.dart';

class _MockWeightRepository extends Mock implements WeightRepository {}

class _PetList extends PetListViewModel {
  @override
  Future<List<Pet>> build() async => [testPet('p1')];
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

  Future<void> open(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final container = ProviderContainer(overrides: [
      weightRepositoryProvider.overrideWithValue(repo),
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
}
