import 'dart:async';

import 'package:uuid/uuid.dart';

import '../models/meal.dart';
import '../services/bhi/bhi_service.dart';
import '../services/food/meal_service.dart';
import '../services/records/month_cache.dart';
import '../services/sync/local_changes.dart';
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

  /// 사료와 양을 고친다. 기기에 남으면 돌아온다.
  Future<Meal> edit(
    Meal meal, {
    required String? foodId,
    required String foodName,
    required double grams,
  });

  /// 끼니 하나를 지운다. 기기에서 사라지면 돌아온다.
  Future<void> delete(Meal meal);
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
    final now = DateTime.now().toUtc();
    final saved = meal.saved(id: const Uuid().v4(), at: now);
    // 큐에 먼저 넣는다. 로컬만 저장하고 앱이 꺼지면 서버로 갈 길이 없다.
    await _enqueue(saved, {
      ...saved.toJson(),
      'edited_at': now.toIso8601String(),
    });
    return _keep(saved);
  }

  @override
  Future<Meal> edit(
    Meal meal, {
    required String? foodId,
    required String foodName,
    required double grams,
  }) async {
    final at = changeTimeAfter(meal.updatedAt);
    // 저장이 아직 큐에 있으면 거기에 합쳐 한 번에 보낸다.
    final unsent =
        _sync.unsentCreate(SyncService.mealType, meal.petId, meal.id!)?.payload;
    await _enqueue(meal, {
      if (unsent == null) SyncService.editedKey: true,
      ...?unsent,
      'recorded_date': SyncService.dateKey(meal.date),
      'food_id': foodId,
      'food_name': foodName,
      'grams': grams,
      'edited_at': at.toIso8601String(),
    });
    return _keep(
      meal.edited(foodId: foodId, foodName: foodName, grams: grams, at: at),
    );
  }

  @override
  Future<void> delete(Meal meal) async {
    await _enqueue(meal, {
      SyncService.deletedKey: true,
      'deleted_at': changeTimeAfter(meal.updatedAt).toIso8601String(),
    });
    await _service.local(meal.petId).remove(meal.id!);
    MonthCache.instance.removeMeal(meal);
    _sent();
  }

  Future<void> _enqueue(Meal meal, Map<String, dynamic> payload) =>
      _sync.enqueue(
        SyncItem(
          type: SyncService.mealType,
          petId: meal.petId,
          date: SyncService.dateKey(meal.date),
          entityId: meal.id,
          payload: payload,
        ),
      );

  Future<Meal> _keep(Meal meal) async {
    await _service.local(meal.petId).put(meal);
    MonthCache.instance.putMeal(meal);
    _sent();
    return meal;
  }

  void _sent() {
    _bhi.invalidateCache();
    unawaited(_sync.processQueue());
  }
}
