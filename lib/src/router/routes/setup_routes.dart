import 'package:go_router/go_router.dart';

import '../../screens/profile_setup/profile_setup_screen.dart';
import '../route_names.dart';

/// 내 프로필 수정. 프로필 탭에서 연다. 가입 직후의 설정은 first_use_routes에 있다.
final List<RouteBase> setupRoutes = [
  GoRoute(
    path: 'profile/setup',
    name: RouteNames.profileSetup,
    builder: (context, state) => const ProfileSetupScreen(),
  ),
];
