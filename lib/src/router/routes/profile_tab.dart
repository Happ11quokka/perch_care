import 'package:go_router/go_router.dart';

import '../../screens/profile/profile_screen.dart';
import '../app_tab.dart';
import '../route_helpers.dart';
import 'bird_routes.dart';
import 'friend_routes.dart';
import 'settings_routes.dart';
import 'shelter_routes.dart';

/// 프로필 탭.
final GoRoute profileTabRoute = tabRootRoute(
  AppTab.profile,
  const ProfileScreen(),
  routes: [...birdRoutes, ...friendRoutes, ...shelterRoutes, ...settingsRoutes],
);
