import 'package:flutter_timezone/flutter_timezone.dart';

/// 이 기기의 시간대 이름. 예: `Asia/Seoul`.
Future<String> currentDeviceTimezone() async =>
    (await FlutterTimezone.getLocalTimezone()).identifier;
