import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../screens/pet/pet_add_screen.dart';
import '../../screens/profile_setup/profile_setup_complete_screen.dart';
import '../../screens/profile_setup/profile_setup_screen.dart';
import '../route_names.dart';

/// 가입 직후 설정. 새 추가는 bird_routes에 있다.
///
/// 끝나면 시작 탭으로 `go`하므로 시작 탭 아래에 둔다. 다른 탭 아래에 두면
/// 그 탭에 끝난 설정 화면이 남는다.
final List<RouteBase> setupRoutes = [
  GoRoute(
    path: 'pet/add',
    name: RouteNames.petAdd,
    builder: (context, state) {
      final extra = state.extra;
      final map = extra is Map<String, dynamic> ? extra : null;
      return PetAddScreen(
        petId: map?['petId'],
        isInitialSetup: map?['isInitialSetup'] == true,
      );
    },
  ),
  GoRoute(
    path: 'profile/setup',
    name: RouteNames.profileSetup,
    builder: (context, state) {
      final extra = state.extra;
      final map = extra is Map<String, dynamic> ? extra : null;
      return ProfileSetupScreen(
        isInitialSetup: map?['isInitialSetup'] as bool? ?? true,
      );
    },
  ),
  GoRoute(
    path: 'profile/setup/complete',
    name: RouteNames.profileSetupComplete,
    builder: (context, state) {
      final extra = state.extra;
      final map = extra is Map<String, dynamic> ? extra : null;
      return ProfileSetupCompleteScreen(
        petName:
            map?['petName'] ??
            AppLocalizations.of(context).common_defaultPetName,
      );
    },
  ),
];
