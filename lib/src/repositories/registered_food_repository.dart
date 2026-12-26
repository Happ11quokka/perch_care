import 'dart:async';

import 'package:uuid/uuid.dart';

import '../models/registered_food.dart';
import '../services/food/registered_food_service.dart';
import '../services/sync/sync_service.dart';

/// 보호자가 등록한 사료. 등록과 삭제는 기기에 먼저 남고 서버로는 큐가 보낸다.
abstract class RegisteredFoodRepository {
  /// 기기에 있는 목록 (네트워크 미사용).
  Future<List<RegisteredFood>> fetchLocal();

  /// 서버 목록. 아직 보내지 않은 등록과 삭제가 반영되어 있다.
  Future<List<RegisteredFood>> fetchAll();

  /// 반환: 고유 ID가 붙은 사료.
  Future<RegisteredFood> register(FoodDraft draft);

  /// 목록에서 뺀다. 이 사료로 남긴 기록은 바뀌지 않는다.
  Future<void> delete(String id);
}

class RegisteredFoodRepositoryImpl implements RegisteredFoodRepository {
  RegisteredFoodRepositoryImpl({
    RegisteredFoodService? service,
    SyncService? sync,
  })  : _service = service ?? RegisteredFoodService.instance,
        _sync = sync ?? SyncService.instance;

  final RegisteredFoodService _service;
  final SyncService _sync;

  @override
  Future<List<RegisteredFood>> fetchLocal() => _service.local.load();

  @override
  Future<List<RegisteredFood>> fetchAll() => _service.refresh();

  @override
  Future<RegisteredFood> register(FoodDraft draft) async {
    final food = RegisteredFood(
      id: const Uuid().v4(),
      name: draft.name,
      kind: draft.kind,
      nutrients: draft.nutrients,
    );
    await _enqueue(food.id, food.toJson());
    await _service.local.put(food);
    unawaited(_sync.processQueue());
    return food;
  }

  @override
  Future<void> delete(String id) async {
    // 등록이 아직 큐에 있으면 이 항목이 그 자리를 대신한다.
    await _enqueue(id, {SyncService.deletedKey: true});
    await _service.local.remove(id);
    unawaited(_sync.processQueue());
  }

  /// 큐는 type+새+날짜+ID가 같으면 바꾼다. 사료에는 새와 날짜가 없으니 고정값을 쓴다.
  Future<void> _enqueue(String id, Map<String, dynamic> payload) =>
      _sync.enqueue(
        SyncItem(
          type: SyncService.registeredFoodType,
          petId: SyncService.noPet,
          date: SyncService.noDate,
          entityId: id,
          payload: payload,
        ),
      );
}
