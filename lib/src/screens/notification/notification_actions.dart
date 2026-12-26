import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/notification.dart';
import '../../view_models/friend/friends_view_model.dart';

/// 알림함 안에서 바로 하는 동작. 수락, 거절 같은 버튼 하나.
class NotificationAction {
  const NotificationAction({
    required this.label,
    required this.run,
    this.primary = false,
  });

  final String label;

  /// 주황 버튼. 한 알림에 하나만 쓴다.
  final bool primary;

  /// 서버에 보낸다. 실패하면 예외를 던진다.
  ///
  /// 끝나면 알림함을 다시 읽는다. 그때 버튼이 사라지도록 서버는 같은 요청에서
  /// 그 알림의 종류와 문구를 결과("친구가 됐어요")로 바꾸거나 알림을 지운다.
  final Future<void> Function() run;
}

typedef NotificationActions = List<NotificationAction> Function(
  AppLocalizations l10n,
  WidgetRef ref,
  AppNotification notification,
);

/// 종류(`notification.data['type']`)별 버튼. 버튼이 있는 종류는 여기에 더한다.
///
/// 버튼이 있는 알림은 눌러도 화면이 열리지 않고, 동작을 마치면 읽음이 된다.
List<NotificationAction> notificationActions(
  AppLocalizations l10n,
  WidgetRef ref,
  AppNotification notification,
) =>
    switch (notification.data) {
      {'type': 'friend_request', 'request_id': final String requestId} => [
          NotificationAction(
            label: l10n.friend_accept,
            primary: true,
            run: () => ref
                .read(friendsViewModelProvider.notifier)
                .accept(requestId),
          ),
          NotificationAction(
            label: l10n.friend_decline,
            run: () => ref
                .read(friendsViewModelProvider.notifier)
                .decline(requestId),
          ),
        ],
      {'type': 'together_request', 'actor_id': final String friendId} => [
          NotificationAction(
            label: l10n.friend_accept,
            primary: true,
            run: () => ref
                .read(friendsViewModelProvider.notifier)
                .startTogether(friendId),
          ),
          NotificationAction(
            label: l10n.friend_decline,
            run: () => ref
                .read(friendsViewModelProvider.notifier)
                .declineTogether(friendId),
          ),
        ],
      _ => const [],
    };
