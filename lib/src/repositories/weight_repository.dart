import 'dart:async';

import 'package:uuid/uuid.dart';

import '../models/weight_record.dart';
import '../services/bhi/bhi_service.dart';
import '../services/breed/breed_service.dart';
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
          'measured_time': saved.hasTime
              ? '${_twoDigits(saved.recordedHour!)}:'
                    '${_twoDigits(saved.recordedMinute!)}:00'
              : null,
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

  static String _twoDigits(int n) => n.toString().padLeft(2, '0');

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
