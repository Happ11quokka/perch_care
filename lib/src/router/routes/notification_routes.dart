import 'package:go_router/go_router.dart';
import '../../screens/notification/notification_screen.dart';
import '../route_helpers.dart';
import '../route_names.dart';

/// 알림함.
final List<RouteBase> notificationRoutes = [
  GoRoute(
    path: 'notification',
    name: RouteNames.notification,
    parentNavigatorKey: rootNavigatorKey,
    builder: (context, state) => const NotificationScreen(),
  ),
];
