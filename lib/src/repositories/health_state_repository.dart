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

  /// [since]부터 [state]다. null이면 앞의 상태가 그날 끝났다. 연결이 있어야 한다.
  Future<void> setCare(String petId, CareState? state, DateTime since);

  /// 지금 상태나 [since]에 시작했다고 한 끝난 상태는 잘못 표시한 것이다. 표시하지 않은 때로
  /// 돌아간다. 연결이 있어야 한다.
  Future<void> forgetCare(String petId, {DateTime? since});

  /// [day]에 진료를 받았다. 줄었다고 알리는 중이면 지금 체중이 새 평소가 된다. 연결이
  /// 있어야 한다.
  Future<void> markVetVisit(String petId, DateTime day);

  /// [day]의 진료 표시를 거둔다. [alertLimits]도 표시하기 전의 것으로 돌아간다.
  Future<void> forgetVetVisit(String petId, DateTime day);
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
    final health = await _received(petId, response);
    // 받아 오는 동안 고쳤을 수 있다.
    return _hasUnsentChange(petId) ? null : health;
  }

  /// 기준을 기기에 남긴다.
  Future<HealthState> _received(String petId, dynamic response) async {
    final health =
        HealthState.fromJson(petId, response as Map<String, dynamic>);
    if (health.limits case final limits?) {
      await AlertLimitsStorage.instance.save(petId, limits);
    }
    return health;
  }

  @override
  Future<void> setCare(String petId, CareState? state, DateTime since) async {
    await _received(
      petId,
      await ApiClient.instance.put(
        '/pets/$petId/health-state/care',
        body: {'state': state?.key, 'since': SyncService.dateKey(since)},
      ),
    );
  }

  @override
  Future<void> forgetCare(String petId, {DateTime? since}) async {
    final past = since == null ? '' : '/${SyncService.dateKey(since)}';
    await _received(
      petId,
      await ApiClient.instance.delete('/pets/$petId/health-state/care$past'),
    );
  }

  @override
  Future<void> forgetVetVisit(String petId, DateTime day) async {
    await _received(
      petId,
      await ApiClient.instance.delete(
        '/pets/$petId/health-state/vet-visit/${SyncService.dateKey(day)}',
      ),
    );
  }

  @override
  Future<void> markVetVisit(String petId, DateTime day) async {
    await _received(
      petId,
      await ApiClient.instance.post(
        '/pets/$petId/health-state/vet-visit',
        body: {'date': SyncService.dateKey(day)},
      ),
    );
  }

  @override
  Future<AlertLimits?> alertLimits(String petId) =>
      AlertLimitsStorage.instance.read(petId);
}
