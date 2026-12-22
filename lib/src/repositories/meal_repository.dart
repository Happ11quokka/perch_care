import 'dart:async';

import 'package:uuid/uuid.dart';

import '../models/meal.dart';
import '../services/bhi/bhi_service.dart';
import '../services/food/meal_service.dart';
import '../services/sync/sync_service.dart';

/// 새 앱의 사료 기록. 옛 화면의 하루치 기록은 `FoodRepository`가 맡는다.
abstract class MealRepository {
  /// 기기에 있는 최근 기록 (네트워크 미사용).
  Future<List<Meal>> fetchLocal({required String petId});

  /// 서버의 최근 90일 기록. 출시된 앱이 적은 항목과 아직 보내지 않은 기록도 들어 있다.
  Future<List<Meal>> fetchRecent({required String petId});

  /// 끼니 하나를 더한다. 기기에 남으면 돌아오고, 서버 전송은 기다리지 않는다.
  /// 반환: 고유 ID가 붙은 기록.
  Future<Meal> save(Meal meal);
}

class MealRepositoryImpl implements MealRepository {
  MealRepositoryImpl({
    MealService? service,
    SyncService? sync,
    BhiService? bhi,
  })  : _service = service ?? MealService.instance,
        _sync = sync ?? SyncService.instance,
        _bhi = bhi ?? BhiService.instance;

  final MealService _service;
  final SyncService _sync;
  final BhiService _bhi;

  @override
  Future<List<Meal>> fetchLocal({required String petId}) =>
      _service.local(petId).load();

  @override
  Future<List<Meal>> fetchRecent({required String petId}) =>
      _service.refreshRecent(petId);

  @override
  Future<Meal> save(Meal meal) async {
    final saved = meal.withId(const Uuid().v4());
    // 큐에 먼저 넣는다. 로컬만 저장하고 앱이 꺼지면 서버로 갈 길이 없다.
    await _sync.enqueue(
      SyncItem(
        type: SyncService.mealType,
        petId: saved.petId,
        date: SyncService.dateKey(saved.date),
        entityId: saved.id,
        payload: saved.toJson(),
      ),
    );
    await _service.local(saved.petId).add(saved);
    _bhi.invalidateCache();
    unawaited(_sync.processQueue());
    return saved;
  }
}
