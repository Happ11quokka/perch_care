import 'analytics_service.dart';

/// 입력 화면을 한 번 연 동안의 시작과 첫 저장을 남긴다.
///
/// 저장해도 화면이 닫히지 않아 여러 번 저장할 수 있다. 첫 저장만 보내야
/// 완료율(`record_input_saved` ÷ `record_input_start`)이 100%를 넘지 않는다.
class RecordInputLog {
  RecordInputLog.start({required this.recordType, required this.entryPoint})
      : _watch = Stopwatch()..start() {
    AnalyticsService.instance.logRecordInputStart(
      recordType: recordType,
      entryPoint: entryPoint,
    );
  }

  final String recordType;
  final String entryPoint;
  final Stopwatch _watch;
  bool _sent = false;

  /// 저장에 성공했을 때 부른다. 두 번째부터는 아무것도 보내지 않는다.
  void saved() {
    if (_sent) return;
    _sent = true;
    AnalyticsService.instance.logRecordInputSaved(
      recordType: recordType,
      entryPoint: entryPoint,
      duration: _watch.elapsed,
    );
  }
}
