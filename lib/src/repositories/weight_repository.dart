import 'dart:async';

import 'package:uuid/uuid.dart';

import '../models/weight_record.dart';
import '../services/bhi/bhi_service.dart';
import '../services/breed/breed_service.dart';
import '../services/sync/local_changes.dart';
import '../services/sync/sync_service.dart';
import '../services/weight/weight_service.dart';

/// 체중 기록 Repository.
///
/// ViewModel은 이 인터페이스만 보고 `WeightService` / `SyncService`를 직접 호출하지 않는다.
/// 저장은 전송 큐와 로컬에 먼저 남기고, 서버로는 큐가 뒤에서 보낸다.
abstract class WeightRepository {
  /// 서버에서 전체 기록 로드 (인메모리 캐시에 반영).
  Future<List<WeightRecord>> fetchAll({required String petId});

  /// 로컬 캐시에서 전체 기록 (네트워크 미사용).
  Future<List<WeightRecord>> fetchLocal({required String petId});

  /// 메모리 캐시에서 특정 날짜 기록 리스트.
  List<WeightRecord> getByDate(DateTime date, {required String petId});

  /// 특정 날짜 일평균.
  double? getDailyAverage(DateTime date, {required String petId});

  /// 측정 하나를 더한다. 같은 날 이전 측정은 그대로 남는다.
  ///
  /// 기기에 남으면 돌아오고, 서버 전송은 기다리지 않는다. 오프라인이면 연결된 뒤
  /// 전송된다. 기기에 남기지 못하면 예외가 난다.
  /// 반환: 고유 ID가 붙은 기록.
  Future<WeightRecord> saveRecord(WeightRecord record);

  /// 직접 잰 측정의 체중과 시각을 고친다. 입력한 순간은 그대로라 연속 기록이 바뀌지 않는다.
  /// 기기에 남으면 돌아온다. [time]이 null이면 시각 모름이다.
  Future<WeightRecord> editRecord(
    WeightRecord record, {
    required double weight,
    required ({int hour, int minute})? time,
  });

  /// 측정을 지운다. 쉼터 측정은 서버가 지우지 않고 목록과 대표값에서 뺀다.
  /// 기기에서 사라지면 돌아온다.
  Future<void> deleteRecord(WeightRecord record);

  /// 품종의 알맞은 체중 범위 가운데 값(g). 모르거나 못 불러오면 null.
  Future<double?> breedStartWeight(String breedId);

  /// 날짜 기반 삭제 (서버).
  Future<void> deleteByDate(DateTime date, {required String petId});

  /// ID 기반 로컬 삭제.
  Future<void> deleteById(String recordId, {required String petId});

  /// 월별 평균 (차트용).
  Future<List<Map<String, dynamic>>> getMonthlyAverages(
    String petId, {
    int? year,
  });

  /// 주간 데이터 (차트용).
  Future<List<Map<String, dynamic>>> getWeeklyData(
    String petId,
    int year,
    int month,
    int week,
  );

  /// 기간 기반 기록 조회.
  Future<List<WeightRecord>> getRecordsByDateRange(
    String petId,
    DateTime start,
    DateTime end,
  );
}

class WeightRepositoryImpl implements WeightRepository {
  WeightRepositoryImpl({
    WeightService? service,
    SyncService? sync,
    BhiService? bhi,
    BreedService? breeds,
  })  : _service = service ?? WeightService.instance,
        _sync = sync ?? SyncService.instance,
        _bhi = bhi ?? BhiService.instance,
        _breeds = breeds ?? BreedService.instance;

  final WeightService _service;
  final SyncService _sync;
  final BhiService _bhi;
  final BreedService _breeds;

  @override
  Future<List<WeightRecord>> fetchAll({required String petId}) =>
      _service.fetchAllRecords(petId: petId);

  @override
  Future<List<WeightRecord>> fetchLocal({required String petId}) =>
      _service.fetchLocalRecords(petId: petId);

  @override
  List<WeightRecord> getByDate(DateTime date, {required String petId}) =>
      _service.getRecordsByDate(date, petId: petId);

  @override
  double? getDailyAverage(DateTime date, {required String petId}) =>
      _service.getDailyAverageWeight(date, petId: petId);

  @override
  Future<WeightRecord> saveRecord(WeightRecord record) async {
    final now = DateTime.now();
    final saved = record.copyWith(
      id: const Uuid().v4(),
      date: DateTime(record.date.year, record.date.month, record.date.day),
      createdAt: now,
      updatedAt: now,
    );
    final date = SyncService.dateKey(saved.date);

    // 큐에 먼저 넣는다. 로컬만 저장하고 앱이 꺼지면 서버로 갈 길이 없다.
    await _sync.enqueue(
      SyncItem(
        type: SyncService.weightMeasurementType,
        petId: saved.petId,
        date: date,
        entityId: saved.id,
        createdAt: now,
        payload: {
          'id': saved.id,
          'recorded_date': date,
          'measured_time': WeightRecord.timeToJson(saved.time),
          'weight': saved.weight,
          'memo': saved.memo,
          'entered_at': now.toUtc().toIso8601String(),
          'utc_offset_minutes': now.timeZoneOffset.inMinutes,
        },
      ),
    );
    await _service.saveLocalWeightRecord(saved);
    _bhi.invalidateCache();
    unawaited(_sync.processQueue());
    return saved;
  }

  @override
  Future<WeightRecord> editRecord(
    WeightRecord record, {
    required double weight,
    required ({int hour, int minute})? time,
  }) async {
    final at = changeTimeAfter(record.updatedAt);
    await _enqueueChange(record, {
      ...?_sync
          .unsentCreate(
            SyncService.weightMeasurementType,
            record.petId,
            record.id!,
          )
          ?.payload,
      'weight': weight,
      'measured_time': WeightRecord.timeToJson(time),
      'edited_at': at.toIso8601String(),
    });
    final saved = await _service.saveLocalWeightRecord(
      record.edited(weight: weight, time: time, at: at),
    );
    _bhi.invalidateCache();
    unawaited(_sync.processQueue());
    return saved;
  }

  @override
  Future<void> deleteRecord(WeightRecord record) async {
    await _enqueueChange(record, {
      SyncService.deletedKey: true,
      'deleted_at': changeTimeAfter(record.updatedAt).toIso8601String(),
    });
    await _service.deleteWeightRecordById(record.id!, record.petId);
    _bhi.invalidateCache();
    unawaited(_sync.processQueue());
  }

  /// 이 측정이 큐에 있으면 그 자리에서 바꾼다. 저장을 보내는 중이었어도 뒤이어 간다.
  Future<void> _enqueueChange(
    WeightRecord record,
    Map<String, dynamic> payload,
  ) =>
      _sync.enqueue(
        SyncItem(
          type: SyncService.weightMeasurementType,
          petId: record.petId,
          date: SyncService.dateKey(record.date),
          entityId: record.id,
          createdAt: record.createdAt,
          payload: {
            // 저장 항목에는 ID가 있다. 없으면 이미 서버에 있는 측정을 고치는 것이다.
            if (!payload.containsKey('id') &&
                payload[SyncService.deletedKey] != true)
              SyncService.editedKey: true,
            ...payload,
          },
        ),
      );

  @override
  Future<double?> breedStartWeight(String breedId) async {
    final breed = await _breeds.fetchBreedById(breedId);
    if (breed == null) return null;
    return (breed.weightIdealMinG + breed.weightIdealMaxG) / 2;
  }

  @override
  Future<void> deleteByDate(DateTime date, {required String petId}) async {
    await _service.deleteWeightRecord(date, petId);
    _bhi.invalidateCache();
  }

  @override
  Future<void> deleteById(String recordId, {required String petId}) async {
    await _service.deleteWeightRecordById(recordId, petId);
    _bhi.invalidateCache();
  }

  @override
  Future<List<Map<String, dynamic>>> getMonthlyAverages(
    String petId, {
    int? year,
  }) =>
      _service.getMonthlyAverages(petId, year: year);

  @override
  Future<List<Map<String, dynamic>>> getWeeklyData(
    String petId,
    int year,
    int month,
    int week,
  ) =>
      _service.getWeeklyData(petId, year, month, week);

  @override
  Future<List<WeightRecord>> getRecordsByDateRange(
    String petId,
    DateTime start,
    DateTime end,
  ) =>
      _service.getRecordsByDateRange(petId, start, end);
}
