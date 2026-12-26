import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:perch_care/src/models/record_export.dart';
import 'package:perch_care/src/repositories/record_export_repository.dart';
import 'package:perch_care/src/services/api/api_client.dart';
import 'package:perch_care/src/services/export/export_file_store.dart';
import 'package:perch_care/src/services/sync/sync_service.dart';

class _MockApi extends Mock implements ApiClient {}

class _MockSync extends Mock implements SyncService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final today = DateTime(2026, 12, 9);
  late Directory temp;
  late _MockApi api;
  late _MockSync sync;
  late RecordExportRepository repo;
  late Map<String, List<SyncItem>> queue;

  RecordExportRequest request({
    Set<ExportItem> items = const {ExportItem.weight, ExportItem.food},
    DateTime? start,
    DateTime? end,
  }) =>
      RecordExportRequest(
        petIds: const ['p1'],
        items: items,
        format: ExportFormat.csv,
        start: start,
        end: end,
      );

  void answer(Future<Uint8List?> Function() reply) => when(
        () => api.postForFile(any(), body: any(named: 'body')),
      ).thenAnswer((_) => reply());

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('record_export');
    addTearDown(() => temp.delete(recursive: true));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => temp.path,
    );
    api = _MockApi();
    sync = _MockSync();
    queue = {};
    when(() => sync.getPendingItems(any(), any())).thenAnswer(
      (i) => queue[i.positionalArguments.first] ?? const [],
    );
    when(() => sync.processQueue()).thenAnswer((_) async {});
    repo = RecordExportRepositoryImpl(
      api: api,
      sync: sync,
      files: ExportFileStore(),
    );
  });

  SyncItem item(
    String type,
    String date, [
    Map<String, dynamic> payload = const {},
  ]) =>
      SyncItem(
        type: type,
        petId: 'p1',
        date: date,
        entityId: date,
        payload: payload,
      );

  test('기기 날짜로 요청하고, 받은 파일을 두었다가 공유가 끝나면 지운다', () async {
    answer(() async => Uint8List.fromList([1, 2, 3]));
    final file = await repo.createFile(
      request(start: DateTime(2026, 11, 10), end: today),
      today: today,
    );
    expect(
      verify(() => api.postForFile('/exports/records',
          body: captureAny(named: 'body'))).captured.single,
      {
        'pet_ids': ['p1'],
        'start': '2026-11-10',
        'end': '2026-12-09',
        'items': ['weight', 'food'],
        'format': 'csv',
      },
    );
    expect(file.uri.pathSegments.last, 'perch-records-2026-12-09.csv');
    expect(await file.readAsBytes(), [1, 2, 3]);

    await repo.discardFile(mayBeReading: false);
    expect(temp.listSync(recursive: true), isEmpty);
  });

  test('다른 앱이 읽는 중일 수 있는 사본은 남기고, 다음에 정리할 때 지운다', () async {
    answer(() async => Uint8List(1));
    final file = await repo.createFile(request(), today: today);
    // 안드로이드에서 share_plus가 만드는 사본
    final copy = File('${temp.path}/share_plus/records.csv');
    await copy.create(recursive: true);

    await repo.discardFile(mayBeReading: true);
    expect(file.existsSync(), isFalse);
    expect(copy.existsSync(), isTrue);
    await ExportFileStore().clear();
    expect(copy.existsSync(), isFalse);
    await repo.discardFile(mayBeReading: false); // 예약한 정리를 거둔다
  });

  test('기록이 없거나 너무 많으면 파일을 만들지 않고 알린다', () async {
    answer(() async => null);
    await expectLater(
      repo.createFile(request(), today: today),
      throwsA(isA<NoRecordsToExport>()),
    );
    answer(() async => throw ApiException(statusCode: 413, message: ''));
    await expectLater(
      repo.createFile(request(), today: today),
      throwsA(isA<TooManyRecordsToExport>()),
    );
    expect(temp.listSync(recursive: true), isEmpty);
  });

  test('먼저 전송해 보고, 파일에 들어갈 것 중 남은 것만 센다', () async {
    queue = {
      SyncService.weightMeasurementType: [
        item(SyncService.weightMeasurementType, '2026-12-09'),
        item(SyncService.weightMeasurementType, '2026-11-09'),
      ],
      SyncService.dailyNoteType: [
        item(SyncService.dailyNoteType, '2026-12-09'),
      ],
    };
    expect(await repo.sendUnsent(request()), 2);
    expect(
      await repo.sendUnsent(request(start: DateTime(2026, 11, 10), end: today)),
      1,
    );
    verify(() => sync.processQueue()).called(2);

    expect(await repo.sendUnsent(request(items: {ExportItem.photo})), 0);
    verifyNever(() => sync.processQueue());
  });

  group('첫 기록일', () {
    late Map<String, Object> answers;

    Future<Map<ExportItem, DateTime?>> firstDays() async => {
          for (final item in ExportItem.values)
            item: await repo.firstRecordDay('p1', item),
        };

    Future<DateTime> firstDay() async => (await firstDays())
        .values
        .nonNulls
        .reduce((a, b) => a.isBefore(b) ? a : b);

    setUp(() {
      answers = {
        '/pets/p1/weights/': [
          {'recorded_date': '2026-11-10', 'weight': 38.6},
          {'recorded_date': '2026-11-01', 'weight': 0},
        ],
        '/pets/p1/food-records/daily-totals': [
          {'recorded_date': '2026-10-01', 'eaten_grams': null},
          {'recorded_date': '2026-11-12', 'eaten_grams': 6},
        ],
        '/pets/p1/daily-records/': [
          {'recorded_date': '2026-10-02', 'mood': null, 'notes': ' '},
          {'recorded_date': '2026-11-11', 'mood': 'good', 'notes': null},
        ],
        '/pets/p1/health-checks/': [
          {
            'checked_at': '2026-10-03T03:00:00Z',
            'check_type': 'food',
            'status': 'normal',
          },
          {
            'checked_at': '2026-10-04T03:00:00Z',
            'check_type': 'droppings',
            'status': 'error',
          },
        ],
      };
      when(() => api.get(any())).thenAnswer((i) async {
        final reply = answers[i.positionalArguments.single];
        return reply is Exception ? throw reply : reply;
      });
    });

    test('파일에 들어갈 기록 가운데 가장 이른 날이다', () async {
      expect(await firstDay(), DateTime(2026, 11, 10));
      (answers['/pets/p1/health-checks/']! as List).add({
        'checked_at': DateTime(2026, 11, 3, 9).toUtc().toIso8601String(),
        'check_type': 'droppings',
        'status': 'normal',
      });
      expect(await firstDay(), DateTime(2026, 11, 3));
    });

    test('항목마다 따로 알려 준다. 기록이 없으면 null이다', () async {
      expect(await firstDays(), {
        ExportItem.weight: DateTime(2026, 11, 10),
        ExportItem.food: DateTime(2026, 11, 12),
        ExportItem.memo: DateTime(2026, 11, 11),
        ExportItem.photo: null,
      });
    });

    test('아직 보내지 못한 기록도 센다. 지운 것과 빈 것은 세지 않는다', () async {
      final weight = SyncService.weightMeasurementType;
      final note = SyncService.dailyNoteType;
      queue = {
        weight: [
          item(weight, '2026-10-01', {SyncService.deletedKey: true}),
          item(weight, '2026-11-09', {'weight': 38.6}),
        ],
        note: [
          item(note, '2026-10-02', {'mood': null, 'notes': ' '}),
        ],
        'food': [
          item('food', '2026-10-03', {'totalGrams': 0, 'targetGrams': 8}),
        ],
      };
      expect(await firstDay(), DateTime(2026, 11, 9));
      queue[note]!.add(item(note, '2026-11-08', {'mood': 'good'}));
      expect(await firstDay(), DateTime(2026, 11, 8));
      queue[SyncService.mealType] = [
        item(SyncService.mealType, '2026-11-07', {'grams': 6}),
      ];
      expect(await firstDay(), DateTime(2026, 11, 7));
      queue['food']!.add(item('food', '2026-11-06', {'totalGrams': 6}));
      expect(await firstDay(), DateTime(2026, 11, 6));
    });

    test('받지 못한 항목만 모른다', () async {
      answers['/pets/p1/daily-records/'] = Exception('offline');
      await expectLater(
        repo.firstRecordDay('p1', ExportItem.memo),
        throwsException,
      );
      expect(
        await repo.firstRecordDay('p1', ExportItem.weight),
        DateTime(2026, 11, 10),
      );
    });

    test('첫날의 메모를 적었다가 비운 것이 둘 다 못 갔으면 모른다', () async {
      final type = SyncService.dailyNoteType;
      queue[type] = [
        item(type, '2026-11-01', {'mood': 'good'}),
        item(type, '2026-11-01', {'mood': null, 'notes': null}),
      ];
      await expectLater(
        repo.firstRecordDay('p1', ExportItem.memo),
        throwsStateError,
      );
    });

    test('첫날의 것을 지우고 아직 못 보냈으면 모른다. 그날 새로 잰 것이 있으면 그날이다', () async {
      final type = SyncService.weightMeasurementType;
      queue[type] = [
        item(type, '2026-11-10', {SyncService.deletedKey: true}),
      ];
      await expectLater(
        repo.firstRecordDay('p1', ExportItem.weight),
        throwsStateError,
      );
      queue[type]!.add(item(type, '2026-11-10', {'weight': 38.6}));
      expect(
        await repo.firstRecordDay('p1', ExportItem.weight),
        DateTime(2026, 11, 10),
      );
    });
  });
}
