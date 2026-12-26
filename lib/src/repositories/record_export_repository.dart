import 'dart:async';
import 'dart:io';

import '../models/record_export.dart';
import '../services/api/api_client.dart';
import '../services/export/export_file_store.dart';
import '../services/sync/sync_service.dart';

/// 기록 내보내기. 파일은 서버가 만든다. 모든 기간의 기록과 사진 확인 문구가 서버에만 있다.
abstract class RecordExportRepository {
  /// 이 새의 기록 가운데 파일에 들어갈 첫날을 항목마다 돌려준다. 기록이 없는 항목은 없다.
  /// 파일을 만들기 전에 보낼, 아직 서버에 없는 기록도 센다. 하나라도 받지 못하면 예외가 난다.
  Future<Map<ExportItem, DateTime>> firstRecordDays(String petId);

  /// 아직 서버에 없어 파일에 빠질 기록을 먼저 보내 보고, 남은 수를 돌려준다.
  Future<int> sendUnsent(RecordExportRequest request);

  /// 파일을 만들어 임시 폴더에 둔다. 다 쓰면 [discardFile]을 부른다.
  ///
  /// [NoRecordsToExport], [TooManyRecordsToExport]를 던진다.
  Future<File> createFile(RecordExportRequest request, {required DateTime today});

  /// [mayBeReading]은 공유받은 앱이 아직 읽고 있을 수 있다는 뜻이다.
  Future<void> discardFile({required bool mayBeReading});
}

class RecordExportRepositoryImpl implements RecordExportRepository {
  RecordExportRepositoryImpl({
    ApiClient? api,
    SyncService? sync,
    ExportFileStore? files,
  })  : _api = api ?? ApiClient.instance,
        _sync = sync ?? SyncService.instance,
        _files = files ?? ExportFileStore.instance;

  final ApiClient _api;
  final SyncService _sync;
  final ExportFileStore _files;

  /// 항목마다 전송 큐의 종류. `weight`와 `food`는 옛 앱이 쌓아 둔 것이다.
  static const _queueTypes = {
    ExportItem.weight: ['weight', SyncService.weightMeasurementType],
    ExportItem.food: ['food', SyncService.mealType],
    ExportItem.memo: [SyncService.dailyNoteType],
    ExportItem.photo: <String>[],
  };

  /// 서버의 `record_export_service._rows`가 파일에 넣는 것과 같은 기록만 센다.
  @override
  Future<Map<ExportItem, DateTime>> firstRecordDays(String petId) async {
    Future<List<DateTime>> days(
      String path,
      DateTime? Function(Map<String, dynamic> json) dayOf,
    ) async =>
        [
          for (final json in await _api.get('/pets/$petId/$path') as List)
            ?dayOf(json as Map<String, dynamic>),
        ];
    DateTime day(Map<String, dynamic> json) =>
        DateTime.parse(json['recorded_date'] as String);

    // 받아 오는 동안 전송이 끝나면 큐에서 빠지므로 먼저 본다.
    final unsent = {
      for (final MapEntry(key: item, value: types) in _queueTypes.entries)
        item: [
          for (final type in types)
            for (final record in _sync.getPendingItems(type, petId))
              if (_goesInFile(record)) DateTime.parse(record.date),
        ],
    };
    final [weights, foods, memos, photos] = await Future.wait([
      days('weights/', (json) => (json['weight'] as num) > 0 ? day(json) : null),
      days(
        'food-records/daily-totals',
        (json) => json['eaten_grams'] == null ? null : day(json),
      ),
      days(
        'daily-records/',
        (json) => json['mood'] == null &&
                ((json['notes'] as String?) ?? '').trim().isEmpty
            ? null
            : day(json),
      ),
      days('health-checks/', (json) {
        if (json['check_type'] == 'food' || json['status'] == 'error') {
          return null;
        }
        final at = DateTime.parse(json['checked_at'] as String).toLocal();
        return DateTime(at.year, at.month, at.day);
      }),
    ]);
    final sent = {
      ExportItem.weight: weights,
      ExportItem.food: foods,
      ExportItem.memo: memos,
      ExportItem.photo: photos,
    };
    return {
      for (final item in ExportItem.values)
        if ([...sent[item]!, ...unsent[item]!] case final days
            when days.isNotEmpty)
          item: days.reduce((a, b) => a.isBefore(b) ? a : b),
    };
  }

  /// 보내지 않은 [item]이 서버에 닿으면 파일의 한 칸을 채우는지.
  static bool _goesInFile(SyncItem item) {
    final SyncItem(:payload) = item;
    return !item.isDelete &&
        switch (item.type) {
          'weight' ||
          SyncService.weightMeasurementType =>
            (payload['weight'] as num) > 0,
          'food' => (payload['totalGrams'] as num? ?? 0) > 0,
          SyncService.dailyNoteType =>
            payload['mood'] != null ||
                (payload['notes'] as String? ?? '').trim().isNotEmpty,
          _ => true,
        };
  }

  @override
  Future<int> sendUnsent(RecordExportRequest request) async {
    if (_unsent(request) == 0) return 0;
    try {
      await _sync.processQueue().timeout(const Duration(seconds: 5));
    } on TimeoutException {
      // 남은 수는 화면이 알린다.
    }
    return _unsent(request);
  }

  int _unsent(RecordExportRequest request) {
    final (start, end) = (_date(request.start), _date(request.end));
    return [
      for (final item in request.items)
        for (final type in _queueTypes[item]!)
          for (final petId in request.petIds)
            for (final unsent in _sync.getPendingItems(type, petId))
              if ((start == null || unsent.date.compareTo(start) >= 0) &&
                  (end == null || unsent.date.compareTo(end) <= 0))
                unsent,
    ].length;
  }

  @override
  Future<File> createFile(
    RecordExportRequest request, {
    required DateTime today,
  }) async {
    final format = request.format.name;
    try {
      final bytes = await _api.postForFile('/exports/records', body: {
        'pet_ids': request.petIds,
        'start': _date(request.start),
        'end': _date(request.end),
        'items': [for (final item in request.items) item.name],
        'format': format,
      });
      if (bytes == null) throw const NoRecordsToExport();
      return _files.write('perch-records-${_date(today)}.$format', bytes);
    } on ApiException catch (e) {
      if (e.statusCode == 413) throw const TooManyRecordsToExport();
      rethrow;
    }
  }

  @override
  Future<void> discardFile({required bool mayBeReading}) =>
      _files.discard(mayBeReading: mayBeReading);

  static String? _date(DateTime? day) =>
      day == null ? null : SyncService.dateKey(day);
}
