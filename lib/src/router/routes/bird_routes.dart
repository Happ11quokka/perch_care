import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/pet.dart';
import '../../screens/bird/bird_edit_screen.dart';
import '../../screens/bird/bird_photos_screen.dart';
import '../../screens/bird/bird_profile_screen.dart';
import '../../screens/pet/registration/bird_registration_screen.dart';
import '../../screens/profile/pet_profile_detail_screen.dart';
import '../../view_models/records/records_home_view_model.dart';
import '../app_tab.dart';
import '../navigation_extensions.dart';
import '../route_helpers.dart';
import '../route_names.dart';

abstract final class BirdRouteNames {
  static const String register = 'bird-register';
  static const String profile = 'bird-profile';
  static const String photos = 'bird-photos';
  static const String edit = 'bird-edit';
}

/// 새 프로필과 새 추가.
final List<RouteBase> birdRoutes = [
  GoRoute(
    path: 'pet/detail',
    name: RouteNames.petProfileDetail,
    builder: (context, state) => const PetProfileDetailScreen(),
  ),
  GoRoute(
    path: 'bird/new',
    name: BirdRouteNames.register,
    parentNavigatorKey: rootNavigatorKey,
    builder: (context, state) => BirdRegistrationScreen(
      onClose: () => context.popOrGo(AppTab.profile.path),
      onRecordFirstWeight: (pet) => openFirstWeight(context, pet),
      onLater: (_) => context.goNamed(RouteNames.records),
    ),
  ),
  // `bird/new`보다 뒤에 있어야 한다. `bird_navigation.dart`의 함수로 연다.
  GoRoute(
    path: 'bird/:id',
    name: BirdRouteNames.profile,
    parentNavigatorKey: rootNavigatorKey,
    builder: (context, state) =>
        BirdProfileScreen(petId: state.pathParameters['id']!),
    routes: [
      GoRoute(
        path: 'photos',
        name: BirdRouteNames.photos,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => BirdPhotosScreen(
          petId: state.pathParameters['id']!,
          openCheckId: state.uri.queryParameters['open'],
        ),
      ),
      GoRoute(
        path: 'edit',
        name: BirdRouteNames.edit,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            BirdEditScreen(petId: state.pathParameters['id']!),
      ),
    ],
  ),
];

/// [bird]의 체중을 기록하러 간다. [bird]는 이미 활성 새다.
///
/// 기록 탭으로 가고, 기록 탭이 이 새를 불러오면 체중 시트를 연다.
void openFirstWeight(BuildContext context, Pet bird) {
  ProviderScope.containerOf(context, listen: false)
      .read(recordsRequestProvider.notifier)
      .state = (petId: bird.id, task: RecordsTask.weigh);
  context.goNamed(RouteNames.records);
}
