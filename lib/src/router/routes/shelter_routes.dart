import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../models/app_feature.dart';
import '../../models/pet.dart';
import '../../screens/shelter/shelter_device_screen.dart';
import '../../screens/shelter/shelter_intro_screen.dart';
import '../../screens/shelter/shelter_setup_screen.dart';
import '../feature_guard.dart';
import '../route_helpers.dart';
import 'bird_routes.dart';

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
        builder: (context, state) => ShelterSetupScreen(
          onExit: switch (state.extra) {
            final Pet bird => (context) => openFirstWeight(context, bird),
            _ => null,
          },
        ),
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

/// 첫 새를 등록한 뒤 쉼터가 있다고 답했다. 연결을 마치거나 닫으면 [bird]의 첫 체중으로 간다.
/// 연결의 첫 단계에서 뒤로 가면 질문으로 돌아온다. 쉼터 기능이 꺼져 있으면 부르지 않는다.
void connectFirstShelter(BuildContext context, Pet bird) =>
    context.pushNamed(ShelterRouteNames.connect, extra: bird);
