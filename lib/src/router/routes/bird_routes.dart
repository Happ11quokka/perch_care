import 'package:go_router/go_router.dart';
import '../../screens/profile/pet_profile_detail_screen.dart';
import '../route_names.dart';

/// 새 프로필.
final List<RouteBase> birdRoutes = [
  GoRoute(
    path: 'pet/detail',
    name: RouteNames.petProfileDetail,
    builder: (context, state) => const PetProfileDetailScreen(),
  ),
];
