import 'package:go_router/go_router.dart';

import '../../models/app_feature.dart';
import '../../screens/shelter/shelter_device_screen.dart';
import '../../screens/shelter/shelter_intro_screen.dart';
import '../../screens/shelter/shelter_setup_screen.dart';
import '../feature_guard.dart';
import '../route_helpers.dart';

abstract final class ShelterRouteNames {
  static const String intro = 'shelter-intro';
  static const String connect = 'shelter-connect';
  static const String device = 'shelter-device';
}

/// Lopi 쉼터. 스위치가 꺼지면 아래 화면까지 모두 열리지 않는다.
final List<RouteBase> shelterRoutes = [
  GoRoute(
    path: 'shelter',
    name: ShelterRouteNames.intro,
    parentNavigatorKey: rootNavigatorKey,
    redirect: featureGuard(AppFeature.shelter),
    builder: (context, state) => const ShelterIntroScreen(),
    routes: [
      GoRoute(
        path: 'connect',
        name: ShelterRouteNames.connect,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const ShelterSetupScreen(),
      ),
      GoRoute(
        path: 'device/:shelterId',
        name: ShelterRouteNames.device,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            ShelterDeviceScreen(shelterId: state.pathParameters['shelterId']!),
      ),
    ],
  ),
];
