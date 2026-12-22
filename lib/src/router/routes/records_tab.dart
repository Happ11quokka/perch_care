import 'package:go_router/go_router.dart';

import '../../screens/first_use/reminder_prompt_host.dart';
import '../../screens/records/records_home_screen.dart';
import '../app_tab.dart';
import '../route_helpers.dart';
import 'food_routes.dart';
import 'graph_routes.dart';
import 'health_routes.dart';
import 'health_check_routes.dart';
import 'notification_routes.dart';
import 'weight_routes.dart';

/// 기록 탭.
final GoRoute recordsTabRoute = tabRootRoute(
  AppTab.records,
  const ReminderPromptHost(child: RecordsHomeScreen()),
  routes: [
    ...weightRoutes,
    ...foodRoutes,
    ...graphRoutes,
    ...healthRoutes,
    ...healthCheckRoutes,
    ...notificationRoutes,
  ],
);
