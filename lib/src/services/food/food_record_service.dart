import '../api/api_client.dart';

/// 출시된 앱이 휴대폰에 남긴 하루치 사료 기록을 서버로 보낸다. `SyncService`만 쓴다.
class FoodRecordService {
  FoodRecordService._();
  static final FoodRecordService instance = FoodRecordService._();

  final _api = ApiClient.instance;

  /// 그날의 기록을 통째로 바꾼다.
  Future<void> upsert({
    required String petId,
    required DateTime recordedDate,
    required double totalGrams,
    required double targetGrams,
    int count = 1,
    String? entriesJson,
  }) async {
    final body = <String, dynamic>{
      'recorded_date': recordedDate.toIso8601String().split('T').first,
      'total_grams': totalGrams,
      'target_grams': targetGrams,
      'count': count,
      if (entriesJson != null) 'entries_json': entriesJson,
    };
    await _api.post('/pets/$petId/food-records/', body: body);
  }
}
