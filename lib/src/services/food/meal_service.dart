import 'package:shared_preferences/shared_preferences.dart';

import '../../models/meal.dart';
import '../api/api_client.dart';
import '../sync/local_changes.dart';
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
        changes: changes,
      );

  static final changes = LocalChanges<Meal>(
    idOf: (meal) => meal.id,
    toJson: (meal) => meal.toJson(),
    apply: (current, item) {
      if (item.isDelete) return null;
      final payload = item.payload;
      final at = DateTime.parse(
        payload['edited_at'] as String? ?? item.createdAt.toIso8601String(),
      );
      if (!item.isEdit) {
        return Meal.fromJson(payload, petId: item.petId)
            .saved(id: item.entityId, at: at);
      }
      return current?.edited(
        foodId: payload['food_id'] as String?,
        foodName: payload['food_name'] as String,
        grams: (payload['grams'] as num).toDouble(),
        at: at,
      );
    },
  );

  /// 아직 보내지 않은 [petId]의 끼니. 기간을 주면 그 안의 것만 준다.
  static List<SyncItem> unsent(String petId, {DateTime? from, DateTime? to}) {
    final start = from == null ? '' : SyncService.dateKey(from);
    final end = to == null ? '9999' : SyncService.dateKey(to);
    return [
      for (final item
          in SyncService.instance.getPendingItems(SyncService.mealType, petId))
        if (item.date.compareTo(start) >= 0 && item.date.compareTo(end) <= 0)
          item,
    ];
  }

  Future<List<Meal>> fetch(
    String petId, {
    required DateTime start,
    DateTime? end,
  }) async =>
      [
        for (final json in await _api.get(
          '/pets/$petId/meals/',
          queryParams: {
            'start': SyncService.dateKey(start),
            if (end != null) 'end': SyncService.dateKey(end),
          },
        ) as List)
          Meal.fromJson(json as Map<String, dynamic>, petId: petId),
      ];

  /// 처음부터 지금까지 하루에 먹은 양. 끼니를 모두 받는 것보다 스무 배쯤 가볍다.
  /// 먹은 양을 모르는 날은 null이다.
  Future<Map<DateTime, double?>> fetchDailyTotals(String petId) async => {
        for (final json
            in await _api.get('/pets/$petId/food-records/daily-totals') as List)
          DateTime.parse(json['recorded_date'] as String):
              (json['eaten_grams'] as num?)?.toDouble(),
      };

  /// 서버의 최근 기록으로 기기 기록을 바꾼다. 아직 보내지 않은 변경은 남긴다.
  Future<List<Meal>> refreshRecent(String petId) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day - _recentDays);
    return local(petId).refresh(
      unsent: () => unsent(petId, from: start),
      fetch: () => fetch(petId, start: start),
    );
  }

  /// 기기에 둔 기록을 모두 지운다.
  Future<void> clearLocal() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys().where((k) => k.startsWith(_keyPrefix))) {
      await prefs.remove(key);
    }
  }

  /// 큐에 쌓인 저장, 수정, 삭제를 보낸다. 다시 보내도 결과가 같다.
  Future<void> send(SyncItem item) {
    final list = '/pets/${item.petId}/meals/';
    if (item.isDelete) {
      return _api.delete(
        '$list${item.entityId}?recorded_date=${item.date}'
        '&deleted_at=${Uri.encodeQueryComponent(item.payload['deleted_at'] as String)}',
      );
    }
    return item.isEdit
        ? _api.patch('$list${item.entityId}', body: item.payload)
        : _api.post(list, body: item.payload);
  }
}
