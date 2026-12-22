import '../api/api_client.dart';

/// 출시된 앱이 휴대폰에 남긴 하루치 물 기록을 서버로 보낸다. `SyncService`만 쓴다.
class WaterRecordService {
  WaterRecordService._();
  static final WaterRecordService instance = WaterRecordService._();

  final _api = ApiClient.instance;

  /// 그날의 기록을 통째로 바꾼다.
  Future<void> upsert({
    required String petId,
    required DateTime recordedDate,
    required double totalMl,
    required double targetMl,
    int count = 1,
  }) async {
    final body = <String, dynamic>{
      'recorded_date': recordedDate.toIso8601String().split('T').first,
      'total_ml': totalMl,
      'target_ml': targetMl,
      'count': count,
    };
    await _api.post('/pets/$petId/water-records/', body: body);
  }
}
