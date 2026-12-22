import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../router/route_names.dart';
import '../../theme/colors.dart';
import '../../view_models/notification/notification_view_model.dart';
import '../../widgets/perch/perch.dart';

/// 알림함을 여는 종 버튼. 읽지 않은 알림이 있으면 점이 보인다.
class NotificationBell extends ConsumerStatefulWidget {
  const NotificationBell({super.key});

  static const double size = 44;

  @override
  ConsumerState<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends ConsumerState<NotificationBell> {
  late final AppLifecycleListener _lifecycle;
  bool _wasVisible = true;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 탭은 닫히지 않고 남으므로 다시 보일 때 새로 읽는다.
    final isVisible = TickerMode.valuesOf(context).enabled;
    if (isVisible && !_wasVisible) _refresh();
    _wasVisible = isVisible;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _refresh() =>
      unawaited(ref.read(notificationViewModelProvider.notifier).refresh());

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final unread = ref.watch(hasUnreadNotificationsProvider);
    return SizedBox.square(
      dimension: NotificationBell.size,
      child: Stack(
        children: [
          Positioned.fill(
            child: IconButton(
              tooltip: unread
                  ? l10n.notification_openUnread
                  : l10n.notification_title,
              onPressed: () {
                _refresh();
                context.pushNamed(RouteNames.notification);
              },
              icon: const PerchIcon(PerchIconData.bell),
            ),
          ),
          if (unread)
            const Positioned(
              left: 29,
              top: 10,
              child: IgnorePointer(child: UnreadDot()),
            ),
        ],
      ),
    );
  }
}

/// 안 읽음 점.
class UnreadDot extends StatelessWidget {
  const UnreadDot({super.key});

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.textPrimary,
        shape: BoxShape.circle,
      ),
      child: SizedBox.square(dimension: 6),
    );
  }
}
