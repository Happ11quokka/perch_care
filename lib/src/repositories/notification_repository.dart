import 'package:flutter/foundation.dart';

import '../models/notification.dart';
import '../services/api/token_service.dart';
import '../services/notification/notification_service.dart';
import '../services/push/push_notification_service.dart';

/// 알림 Repository — ViewModel/Screen이 `NotificationService`를 직접 알지 못하도록 래핑한다.
///
/// `getUnreadCount`는 현재 호출부가 없어 YAGNI로 제외. 안 읽음 표시는 목록에서 정한다.
abstract class NotificationRepository {
  /// 로그인한 사용자. 바뀌면 알린다.
  ValueListenable<String?> get currentUserId;

  /// 푸시를 눌러 이미 본 알림의 id. 새로 누르면 알린다.
  ValueListenable<Set<String>> get openedFromPush;

  Future<List<AppNotification>> fetch({int? limit, bool unreadOnly = false});
  Future<void> markAsRead(String id);
  Future<void> markAllAsRead();
  Future<void> delete(String id);
  Stream<List<AppNotification>> subscribe();
}

class NotificationRepositoryImpl implements NotificationRepository {
  NotificationRepositoryImpl({NotificationService? service})
      : _service = service ?? NotificationService.instance;

  final NotificationService _service;

  @override
  ValueListenable<String?> get currentUserId =>
      TokenService.instance.currentUserId;

  @override
  ValueListenable<Set<String>> get openedFromPush =>
      PushNotificationService.instance.openedNotificationIds;

  @override
  Future<List<AppNotification>> fetch({
    int? limit,
    bool unreadOnly = false,
  }) async =>
      _service.fetchNotifications(limit: limit, unreadOnly: unreadOnly);

  @override
  Future<void> markAsRead(String id) => _service.markAsRead(id);

  @override
  Future<void> markAllAsRead() => _service.markAllAsRead();

  @override
  Future<void> delete(String id) => _service.deleteNotification(id);

  @override
  Stream<List<AppNotification>> subscribe() =>
      _service.subscribeToNotifications();
}
