import 'package:flutter_test/flutter_test.dart';
import 'package:perch_care/src/services/analytics/analytics_service.dart';
import 'package:perch_care/src/services/analytics/record_input_log.dart';

void main() {
  final events = <(String, Map<String, Object>)>[];

  setUp(() {
    events.clear();
    AnalyticsService.instance.debugOnEvent =
        (name, parameters) => events.add((name, parameters));
  });
  tearDown(() => AnalyticsService.instance.debugOnEvent = null);

  test('화면을 열면 시작만 한 번 남긴다', () {
    RecordInputLog.start(recordType: 'weight', entryPoint: 'home_card');

    expect(events, hasLength(1));
    expect(events.single.$1, 'record_input_start');
    expect(events.single.$2,
        {'record_type': 'weight', 'entry_point': 'home_card'});
  });

  test('여러 번 저장해도 첫 저장만 남긴다', () {
    final log = RecordInputLog.start(recordType: 'food', entryPoint: 'home_card')
      ..saved()
      ..saved();

    expect(events.map((e) => e.$1), ['record_input_start', 'record_input_saved']);
    expect(events.last.$2, {
      'record_type': log.recordType,
      'entry_point': log.entryPoint,
      'duration_ms': isA<int>(),
      'duration_bucket': '0_5s',
    });
  });

  test('시간은 구간의 아래 끝을 포함한다', () {
    String bucket(int ms) =>
        AnalyticsService.durationBucket(Duration(milliseconds: ms));

    expect([0, 4999, 5000, 9999, 10000, 19999, 20000, 39999, 40000].map(bucket), [
      '0_5s', '0_5s', '5_10s', '5_10s', '10_20s', '10_20s', //
      '20_40s', '20_40s', '40s_plus',
    ]);
  });
}
