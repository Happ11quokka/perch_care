import 'package:flutter/foundation.dart';

import '../models/health_state.dart';
import '../services/api/api_client.dart';
import '../services/health_state/alert_limits_storage.dart';
import '../services/sync/sync_service.dart';

/// 건강 상태. 서버가 읽을 때마다 계산하므로 기기에 저장하지 않는다. [alertLimits]만 남긴다.
abstract class HealthStateRepository {
  /// 기기에 쌓인 기록이 서버에 도착하면 알린다. 상태를 다시 읽을 때다.
  Listenable get recordsArrived;

  /// 이 새의 기록을 고치거나 지운 것이 아직 서버에 없으면 null이다. 서버는 앞선 기록으로
  /// 계산하기 때문이다.
  Future<HealthState?> fetch(String petId);

  /// 마지막으로 받은 이 새의 기준. 받은 적이 없으면 null이다.
  Future<AlertLimits?> alertLimits(String petId);
}

class HealthStateRepositoryImpl implements HealthStateRepository {
  @override
  Listenable get recordsArrived => SyncService.instance.recordsArrived;

  bool _hasUnsentChange(String petId) => [
        for (final type in const [
          SyncService.weightMeasurementType,
          SyncService.mealType,
          SyncService.dailyNoteType,
        ])
          ...SyncService.instance.getPendingItems(type, petId),
      ].any(
        (item) =>
            item.isEdit ||
            item.isDelete ||
            // 오늘 고른 기운은 `HealthState.includes`가 알아본다.
            (item.payload.containsKey('mood') &&
                (item.payload['mood'] == null ||
                    item.date != SyncService.dateKey(DateTime.now()))),
      );

  @override
  Future<HealthState?> fetch(String petId) async {
    if (_hasUnsentChange(petId)) return null;
    // 스플래시가 ApiClient를 다시 만들기 때문에 호출할 때 가져온다.
    final response = await ApiClient.instance.get('/pets/$petId/health-state/');
    final health =
        HealthState.fromJson(petId, response as Map<String, dynamic>);
    if (health.limits case final limits?) {
      await AlertLimitsStorage.instance.save(petId, limits);
    }
    // 받아 오는 동안 고쳤을 수 있다.
    return _hasUnsentChange(petId) ? null : health;
  }

  @override
  Future<AlertLimits?> alertLimits(String petId) =>
      AlertLimitsStorage.instance.read(petId);
}
