import 'dart:async';

import '../models/visit_summary.dart';
import '../services/api/api_client.dart';
import '../services/sync/sync_service.dart';

/// 리포트 공유 링크 발급 Repository.
///
/// 건강 리포트/수의사 요약 공유는 로컬 캐시가 없으므로 `ApiClient` 호출을
/// 얇게 감싸는 것만으로 충분하다. Screen이 `ApiClient.instance`를 직접 호출하던
/// 코드를 제거하기 위한 레이어.
abstract class ReportShareRepository {
  /// 건강 리포트 공유 링크 발급. [from]/[to]는 조회 기간(YYYY-MM-DD로 변환되어 전송).
  Future<String> shareHealthReport({
    required String petId,
    required DateTime from,
    required DateTime to,
  });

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
  Future<String> shareHealthReport({
    required String petId,
    required DateTime from,
    required DateTime to,
  }) async {
    final result = await _api.post(
      '/reports/share/health/$petId?date_from=${_fmt(from)}&date_to=${_fmt(to)}',
    );
    return result['share_url'] as String;
  }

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

  // 자리: 기운과 메모의 큐(#12)가 생기면 그 종류를 더한다.
  @override
  int unsentCount(String petId) => [
        for (final type in const [
          'weight',
          SyncService.weightMeasurementType,
          SyncService.dailyNoteType,
        ])
          ..._sync.getPendingItems(type, petId),
      ].length;

  /// `YYYY-MM-DD` — history 화면의 기존 포맷과 동일.
  String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
