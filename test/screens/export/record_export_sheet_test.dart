import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/models/record_export.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/providers/today_provider.dart';
import 'package:perch_care/src/repositories/record_export_repository.dart';
import 'package:perch_care/src/screens/export/record_export_sheet.dart';
import 'package:perch_care/src/services/api/api_client.dart';
import 'package:perch_care/src/services/export/export_file_store.dart';
import 'package:perch_care/src/services/sync/sync_service.dart';
import 'package:perch_care/src/view_models/pet/pet_list_view_model.dart';

import '../support/record_screen_harness.dart';

class _Exports extends Fake implements RecordExportRepository {
  _Exports(this.first);

  final Map<String, Future<Map<ExportItem, DateTime>> Function()> first;

  @override
  Future<DateTime?> firstRecordDay(String petId, ExportItem item) async =>
      (await first[petId]!())[item];
}

class _MockApi extends Mock implements ApiClient {}

class _MockSync extends Mock implements SyncService {}

class _PetList extends PetListViewModel {
  @override
  Future<List<Pet>> build() async => [testPet('p1'), testPet('p2')];
}

void main() {
  Map<ExportItem, DateTime> weighed(DateTime day) => {ExportItem.weight: day};

  Future<void> openWith(
    WidgetTester tester,
    RecordExportRepository repository,
  ) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        recordExportRepositoryProvider.overrideWithValue(repository),
        petListViewModelProvider.overrideWith(_PetList.new),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 9, 8)),
      ],
      child: MaterialApp(
        locale: const Locale('ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showRecordExportSheet(context, petId: 'p1'),
            child: const Text('열기'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('열기'));
    await tester.pumpAndSettle();
  }

  Future<void> open(
    WidgetTester tester,
    Map<String, Future<Map<ExportItem, DateTime>> Function()> first,
  ) =>
      openWith(tester, _Exports(first));

  /// 서버에 체중은 3/2와 11/10, 메모는 11/1에 있고 사진 확인은 받지 못한다. 저장소는 실제 코드다.
  RecordExportRepository serverWithoutPhotos([List<SyncItem> unsent = const []]) {
    final api = _MockApi();
    final sync = _MockSync();
    when(() => sync.getPendingItems(any(), any())).thenAnswer(
      (i) => [...unsent.where((u) => u.type == i.positionalArguments.first)],
    );
    when(() => api.get(any())).thenAnswer(
      (i) async => switch (i.positionalArguments.single) {
        '/pets/p1/weights/' => [
            {'recorded_date': '2026-03-02', 'weight': 38.6},
            {'recorded_date': '2026-11-10', 'weight': 38.6},
          ],
        '/pets/p1/daily-records/' => [
            {'recorded_date': '2026-11-01', 'mood': 'good', 'notes': null},
          ],
        '/pets/p1/health-checks/' => throw Exception('offline'),
        _ => <Object>[],
      },
    );
    return RecordExportRepositoryImpl(
      api: api,
      sync: sync,
      files: ExportFileStore(),
    );
  }

  Future<void> toggle(WidgetTester tester, String item) async {
    await tester.ensureVisible(find.text(item));
    await tester.tap(find.text(item));
    await tester.pumpAndSettle();
  }

  testWidgets('받지 못한 항목을 골랐을 때만 기간을 말하지 않는다', (tester) async {
    await openWith(tester, serverWithoutPhotos());
    expect(find.text('전체'), findsOneWidget);
    await toggle(tester, '사진 확인 결과');
    expect(find.text('전체 (3/2~12/9)'), findsOneWidget);
    await toggle(tester, '체중');
    expect(find.text('전체 (11/1~12/9)'), findsOneWidget);
    await toggle(tester, '사진 확인 결과');
    expect(find.text('전체'), findsOneWidget);
  });

  testWidgets('첫날의 기록을 지웠는데 아직 못 보냈으면 기간을 말하지 않는다', (tester) async {
    SyncItem deleted(String type, String date) => SyncItem(
          type: type,
          petId: 'p1',
          date: date,
          entityId: date,
          payload: const {SyncService.deletedKey: true},
        );
    await openWith(
      tester,
      serverWithoutPhotos([
        deleted(SyncService.weightMeasurementType, '2026-03-02'),
        // 첫날이 아닌 날을 지운 것은 시작일과 상관없다.
        deleted(SyncService.dailyNoteType, '2026-11-05'),
      ]),
    );
    await toggle(tester, '사진 확인 결과');
    expect(find.text('전체'), findsOneWidget);
    await toggle(tester, '체중');
    expect(find.text('전체 (11/1~12/9)'), findsOneWidget);
  });

  testWidgets('전체에 고른 새들의 첫 기록일부터 오늘까지가 보인다', (tester) async {
    final second = Completer<Map<ExportItem, DateTime>>();
    await open(tester, {
      'p1': () async => weighed(DateTime(2026, 11, 10)),
      'p2': () => second.future,
    });
    expect(find.text('전체 (11/10~12/9)'), findsOneWidget);

    // 더한 새의 첫 기록일을 알 때까지는 기간을 말하지 않는다.
    await tester.tap(find.text('Bird p2'));
    await tester.pumpAndSettle();
    expect(find.text('전체'), findsOneWidget);
    second.complete(weighed(DateTime(2025, 3, 2)));
    await tester.pumpAndSettle();
    expect(find.text('전체 (2025.3.2~\u200B2026.12.9)'), findsOneWidget);

    await tester.tap(find.text('Bird p2'));
    await tester.pumpAndSettle();
    expect(find.text('전체 (11/10~12/9)'), findsOneWidget);
  });

  testWidgets('기록이 없는 새는 기간을 바꾸지 않고, 아무 기록도 없으면 전체만 보인다', (tester) async {
    await open(tester, {
      'p1': () async => const {},
      'p2': () async => weighed(DateTime(2026, 12, 1)),
    });
    expect(find.text('전체'), findsOneWidget);
    await tester.tap(find.text('Bird p2'));
    await tester.pumpAndSettle();
    expect(find.text('전체 (12/1~12/9)'), findsOneWidget);
  });

  testWidgets('첫 기록일을 받지 못하면 전체만 보인다', (tester) async {
    await open(tester, {'p1': () async => throw Exception('offline')});
    expect(find.text('전체'), findsOneWidget);
  });

  testWidgets('전체의 기간은 고른 항목을 따라 바뀌고, 그 항목의 기록이 없으면 전체만 보인다',
      (tester) async {
    await open(tester, {
      'p1': () async => {
            ExportItem.weight: DateTime(2026, 3, 2),
            ExportItem.photo: DateTime(2026, 11, 1),
          },
    });
    expect(find.text('전체 (3/2~12/9)'), findsOneWidget);
    await toggle(tester, '체중');
    expect(find.text('전체 (11/1~12/9)'), findsOneWidget);
    await toggle(tester, '사진 확인 결과');
    expect(find.text('전체'), findsOneWidget);
    await toggle(tester, '체중');
    expect(find.text('전체 (3/2~12/9)'), findsOneWidget);
  });
}
