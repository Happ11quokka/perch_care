import 'package:go_router/go_router.dart';

import '../../data/terms_content.dart';
import '../../screens/faq/faq_screen.dart';
import '../../screens/settings/notification_settings_screen.dart';
import '../../screens/terms/terms_detail_screen.dart';
import '../route_names.dart';

const notificationSettingsRoute = 'notification-settings';

/// 설정과 도움말.
final List<RouteBase> settingsRoutes = [
  GoRoute(
    path: 'terms/detail',
    name: RouteNames.termsDetail,
    builder: (context, state) {
      final termsType = state.extra is TermsType
          ? state.extra as TermsType
          : TermsType.termsOfService;
      return TermsDetailScreen(termsType: termsType);
    },
  ),
  GoRoute(
    path: 'faq',
    name: RouteNames.faq,
    builder: (context, state) => const FaqScreen(),
  ),
  GoRoute(
    path: 'settings/notifications',
    name: notificationSettingsRoute,
    builder: (context, state) => const NotificationSettingsScreen(),
  ),
];
