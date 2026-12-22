import 'package:go_router/go_router.dart';

import '../../screens/ai_encyclopedia/ai_encyclopedia_screen.dart';
import '../app_tab.dart';
import '../route_helpers.dart';
import 'chat_routes.dart';
import 'hospital_routes.dart';
import 'setup_routes.dart';

/// 앵박사 탭. 앱을 열면 처음 보이는 탭이다.
final GoRoute angbaksaTabRoute = tabRootRoute(
  AppTab.angbaksa,
  const AIEncyclopediaScreen(),
  routes: [...setupRoutes, ...chatRoutes, ...hospitalRoutes],
);
