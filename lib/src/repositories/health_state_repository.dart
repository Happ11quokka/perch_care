import 'package:flutter/foundation.dart';

import '../models/health_state.dart';
import '../services/api/api_client.dart';
import '../services/sync/sync_service.dart';

/// 건강 상태. 서버가 읽을 때마다 계산하므로 기기에 저장하지 않는다.
abstract class HealthStateRepository {
  /// 기기에 쌓인 기록이 서버에 도착하면 알린다. 상태를 다시 읽을 때다.
  Listenable get recordsArrived;

  Future<HealthState> fetch(String petId);
}

class HealthStateRepositoryImpl implements HealthStateRepository {
  @override
  Listenable get recordsArrived => SyncService.instance.recordsArrived;

  @override
  Future<HealthState> fetch(String petId) async {
    // 스플래시가 ApiClient를 다시 만들기 때문에 호출할 때 가져온다.
    final response = await ApiClient.instance.get('/pets/$petId/health-state/');
    return HealthState.fromJson(petId, response as Map<String, dynamic>);
  }
}
