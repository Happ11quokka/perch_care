import '../../models/daily_record.dart';
import '../api/api_client.dart';

/// 일일 건강 기록 서비스 (캘린더용)
class DailyRecordService {
  DailyRecordService._();
  static final DailyRecordService instance = DailyRecordService._();

  final _api = ApiClient.instance;

  /// 특정 날짜의 일일 기록 조회
  Future<DailyRecord?> getRecordByDate(String petId, DateTime date) async {
    final dateStr = _formatDate(date);
    final response = await _api.get('/pets/$petId/daily-records/by-date/$dateStr');
    return response != null ? DailyRecord.fromJson(response) : null;
  }

  /// 큐에 쌓인 [DailyNote]를 보낸다. 담긴 항목만 바뀐다.
  Future<void> patchNote(
    String petId,
    String date,
    Map<String, dynamic> body,
  ) =>
      _api.patch('/pets/$petId/daily-records/by-date/$date', body: body);

  /// 특정 기간의 일일 기록 조회
  Future<List<DailyRecord>> getRecordsByDateRange(
    String petId,
    DateTime start,
    DateTime end,
  ) async {
    final response = await _api.get(
      '/pets/$petId/daily-records/range',
      queryParams: {
        'start': _formatDate(start),
        'end': _formatDate(end),
      },
    );

    return (response as List)
        .map((json) => DailyRecord.fromJson(json))
        .toList();
  }

  /// 날짜 포맷 (YYYY-MM-DD)
  String _formatDate(DateTime date) {
    return date.toIso8601String().split('T').first;
  }
}
