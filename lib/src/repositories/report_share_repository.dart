import 'dart:async';

import '../models/visit_summary.dart';
import '../services/api/api_client.dart';
import '../services/sync/sync_service.dart';

/// 병원 방문 요약과 그 공유 링크 Repository.
abstract class ReportShareRepository {
  /// 병원 방문 요약. [until](기기의 오늘)까지 최근 30일이고, 글은 앱 언어로 온다.
  Future<VisitSummary> fetchVetSummary({
    required String petId,
    required DateTime until,
  });

  /// 방문 요약을 여는 링크. 7일 동안 열리고 취소할 수 없다. [until]은 화면에 보인
  /// 요약의 마지막 날이다.
  Future<String> shareVetSummary({
    required String petId,
    required DateTime until,
  });

  /// 아직 서버에 없어 요약에 빠진 기록의 수.
  int unsentCount(String petId);
}

class ReportShareRepositoryImpl implements ReportShareRepository {
  ReportShareRepositoryImpl({ApiClient? api, SyncService? sync})
      : _api = api ?? ApiClient.instance,
        _sync = sync ?? SyncService.instance;

  final ApiClient _api;
  final SyncService _sync;

  @override
  Future<VisitSummary> fetchVetSummary({
    required String petId,
    required DateTime until,
  }) async {
    if (unsentCount(petId) > 0) {
      // 방금 잰 체중이 빠지지 않게 먼저 보낸다. 못 보내도 요약은 연다.
      try {
        await _sync.processQueue().timeout(const Duration(seconds: 5));
      } on TimeoutException {
        // 남은 수는 화면이 알린다.
      }
    }
    final result = await _api.get(
      '/reports/vet-summary/$petId',
      queryParams: {'until': _fmt(until)},
    );
    return VisitSummary.fromJson(result as Map<String, dynamic>);
  }

  @override
  Future<String> shareVetSummary({
    required String petId,
    required DateTime until,
  }) async {
    final result = await _api
        .post('/reports/share/vet-summary/$petId?until=${_fmt(until)}');
    return result['share_url'] as String;
  }

  @override
  int unsentCount(String petId) => [
        for (final type in const [
          'weight',
          SyncService.weightMeasurementType,
          SyncService.dailyNoteType,
        ])
          ..._sync.getPendingItems(type, petId),
      ].length;

  /// `YYYY-MM-DD`
  String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
