import 'package:shared_preferences/shared_preferences.dart';

import '../../models/meal.dart';
import '../api/api_client.dart';
import '../sync/sync_service.dart';
import '../sync/synced_list.dart';

/// 끼니의 서버 API와 기기 저장. 기기에는 최근 기록만 둔다.
class MealService {
  MealService._();
  static final instance = MealService._();

  final _api = ApiClient.instance;

  static const _recentDays = 90;
  static const _keyPrefix = 'meals_';

  /// `food_`로 시작하는 키는 옛 기록을 서버로 올리는 `SyncService`가 하루치로
  /// 읽으므로 쓰지 않는다.
  SyncedList<Meal> local(String petId) => SyncedList(
        '$_keyPrefix$petId',
        fromJson: (json) => Meal.fromJson(json, petId: petId),
        toJson: (meal) => meal.toJson(),
        idOf: (meal) => meal.id,
      );

  /// 서버의 최근 기록으로 기기 기록을 바꾼다. 아직 보내지 않은 기록은 남긴다.
  Future<List<Meal>> refreshRecent(String petId) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day - _recentDays);
    return local(petId).refresh(
      unsent: {
        for (final item in SyncService.instance
            .getPendingItems(SyncService.mealType, petId))
          item.entityId,
      },
      fetch: () async => [
        for (final json in await _api.get(
          '/pets/$petId/meals/',
          queryParams: {'start': SyncService.dateKey(start)},
        ) as List)
          Meal.fromJson(json as Map<String, dynamic>, petId: petId),
      ],
    );
  }

  /// 기기에 둔 기록을 모두 지운다.
  Future<void> clearLocal() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys().where((k) => k.startsWith(_keyPrefix))) {
      await prefs.remove(key);
    }
  }

  /// 큐에 쌓인 끼니를 보낸다. 같은 ID를 다시 보내도 한 번만 저장된다.
  Future<void> post(String petId, Map<String, dynamic> body) =>
      _api.post('/pets/$petId/meals/', body: body);
}
