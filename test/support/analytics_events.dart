import 'package:flutter_test/flutter_test.dart';
import 'package:perch_care/src/services/analytics/analytics_service.dart';

/// 이 테스트 동안 보낸 이벤트. 이름 뒤에 값을 붙여 한 줄로 적는다.
List<String> recordAnalyticsEvents() {
  final events = <String>[];
  AnalyticsService.instance.debugOnEvent = (name, parameters) => events.add(
        [
          name,
          for (final MapEntry(:key, :value) in parameters.entries)
            // 걸린 시간은 record_input_log_test가 본다.
            if (!key.startsWith('duration_')) '$key=$value',
        ].join(' '),
      );
  addTearDown(() => AnalyticsService.instance.debugOnEvent = null);
  return events;
}
