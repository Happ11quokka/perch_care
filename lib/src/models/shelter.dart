/// 내 계정에 등록된 Lopi 쉼터.
class Shelter {
  const Shelter({
    required this.id,
    required this.serial,
    this.isVirtual = false,
    this.petIds = const [],
  });

  factory Shelter.fromJson(Map<String, dynamic> json) => Shelter(
    id: json['id'] as String,
    serial: json['serial'] as String,
    isVirtual: json['is_virtual'] as bool,
    petIds: (json['pet_ids'] as List).cast<String>(),
  );

  final String id;
  final String serial;

  /// 실제 기기가 아니라 시험용이다.
  final bool isVirtual;

  /// 이 쉼터를 쓰는 새. 비어 있으면 연결을 끝까지 마치지 않은 것이다.
  final List<String> petIds;

  String get code => shelterCode(serial);
}

/// 화면에 보이는 기기 이름의 뒷부분. 일련번호의 마지막 네 글자다.
String shelterCode(String serial) =>
    serial.length <= 4 ? serial : serial.substring(serial.length - 4);
