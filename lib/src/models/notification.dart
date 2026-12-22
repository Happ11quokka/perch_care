/// 알림함의 알림 하나.
class AppNotification {
  final String id;
  final String userId;
  final String? petId;
  final String title;
  final String message;

  /// 보낸 시각. 휴대폰의 시간대다.
  final DateTime timestamp;
  final bool isRead;

  /// 누르면 열 화면을 정하는 값. 푸시의 `data`와 같고 `type`이 늘 있다.
  /// 앱이 모르는 종류가 올 수 있다.
  final Map<String, dynamic> data;

  const AppNotification({
    required this.id,
    required this.userId,
    this.petId,
    required this.title,
    required this.message,
    required this.timestamp,
    this.isRead = false,
    this.data = const {},
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    return AppNotification(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      petId: json['pet_id'] as String?,
      title: json['title'] as String,
      message: json['message'] as String? ?? '',
      timestamp: DateTime.parse(json['created_at'] as String).toLocal(),
      isRead: json['is_read'] as bool? ?? false,
      data: {
        // 예전 알림에는 data가 없다.
        'type': json['type'],
        if (data is Map<String, dynamic>) ...data,
      },
    );
  }

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      userId: userId,
      petId: petId,
      title: title,
      message: message,
      timestamp: timestamp,
      isRead: isRead ?? this.isRead,
      data: data,
    );
  }
}
