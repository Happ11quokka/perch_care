import 'package:go_router/go_router.dart';

import '../../data/terms_content.dart';
import '../../screens/faq/faq_screen.dart';
import '../../screens/friends/friend_sharing_screen.dart';
import '../../screens/settings/delete_account_screen.dart';
import '../../screens/settings/linked_accounts_screen.dart';
import '../../screens/settings/notification_settings_screen.dart';
import '../../screens/settings/profile_edit_screen.dart';
import '../../screens/settings/settings_screen.dart';
import '../../screens/terms/terms_detail_screen.dart';
import '../route_helpers.dart';
import '../route_names.dart';

const notificationSettingsRoute = 'notification-settings';

abstract final class SettingsRouteNames {
  static const String settings = 'settings';
  static const String friendSharing = 'friend-sharing';
  static const String linkedAccounts = 'linked-accounts';
  static const String deleteAccount = 'delete-account';
}

/// 프로필 수정, 설정, 도움말. 프로필 탭의 아래 화면이고 탭바를 덮는다.
final List<RouteBase> settingsRoutes = [
  GoRoute(
    path: 'edit',
    name: RouteNames.profileSetup,
    parentNavigatorKey: rootNavigatorKey,
    builder: (context, state) => const ProfileEditScreen(),
  ),
  GoRoute(
    path: 'terms/detail',
    name: RouteNames.termsDetail,
    parentNavigatorKey: rootNavigatorKey,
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
    parentNavigatorKey: rootNavigatorKey,
    builder: (context, state) => const FaqScreen(),
  ),
  GoRoute(
    path: 'settings',
    name: SettingsRouteNames.settings,
    parentNavigatorKey: rootNavigatorKey,
    builder: (context, state) => const SettingsScreen(),
    routes: [
      GoRoute(
        path: 'notifications',
        name: notificationSettingsRoute,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const NotificationSettingsScreen(),
      ),
      GoRoute(
        path: 'friends',
        name: SettingsRouteNames.friendSharing,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const FriendSharingScreen(),
      ),
      GoRoute(
        path: 'accounts',
        name: SettingsRouteNames.linkedAccounts,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const LinkedAccountsScreen(),
      ),
      GoRoute(
        path: 'delete-account',
        name: SettingsRouteNames.deleteAccount,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const DeleteAccountScreen(),
      ),
    ],
  ),
];
