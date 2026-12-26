/// 내 계정에 등록된 Lopi 쉼터.
class Shelter {
  const Shelter({
    required this.id,
    required this.serial,
    this.isVirtual = false,
    this.petIds = const [],
    this.lastSeenAt,
    this.batteryPercent,
    this.firmware,
    this.connected = true,
    this.lowBattery = false,
    this.todayCount = 0,
    this.alertsEnabled = true,
  });

  factory Shelter.fromJson(Map<String, dynamic> json) => Shelter(
    id: json['id'] as String,
    serial: json['serial'] as String,
    isVirtual: json['is_virtual'] as bool,
    petIds: (json['pet_ids'] as List).cast<String>(),
    lastSeenAt: switch (json['last_seen_at']) {
      final String at => DateTime.parse(at).toLocal(),
      _ => null,
    },
    batteryPercent: json['battery_percent'] as int?,
    firmware: json['firmware'] as String?,
    connected: json['connected'] as bool,
    lowBattery: json['low_battery'] as bool,
    todayCount: json['today_count'] as int,
    alertsEnabled: json['alerts_enabled'] as bool,
  );

  final String id;
  final String serial;

  /// 실제 기기가 아니라 시험용이다.
  final bool isVirtual;

  /// 이 쉼터를 쓰는 새. 비어 있으면 연결을 끝까지 마치지 않은 것이다.
  final List<String> petIds;

  /// 기기가 서버에 마지막으로 연락한 때 (이 휴대폰의 시간대).
  final DateTime? lastSeenAt;

  /// 기기가 알려 준 적이 없으면 null.
  final int? batteryPercent;
  final String? firmware;

  /// 끊겼는지와 배터리가 부족한지는 서버가 정한다.
  final bool connected;
  final bool lowBattery;

  /// 충전하거나 다시 연결해야 하는지.
  bool get needsAttention => !connected || lowBattery;

  /// 오늘 잰 횟수. 어느 새인지 모르는 값도 센다.
  final int todayCount;

  /// 누구인지 물을 때와 배터리가 부족할 때 알림을 받는지.
  final bool alertsEnabled;

  String get code => shelterCode(serial);
}

/// 화면에 보이는 기기 이름의 뒷부분. 일련번호의 마지막 네 글자다.
String shelterCode(String serial) =>
    serial.length <= 4 ? serial : serial.substring(serial.length - 4);
