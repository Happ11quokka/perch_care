import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/notification.dart';
import '../../router/navigation_extensions.dart';
import '../../router/notification_navigation.dart';
import '../../router/route_paths.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/large_text.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/notification/notification_view_model.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/perch/perch.dart';
import 'notification_actions.dart';
import 'notification_bell.dart';

/// 알림함 (Figma L1).
class NotificationScreen extends ConsumerWidget {
  const NotificationScreen({super.key, this.actionsOf = notificationActions});

  /// 종류별 버튼. 테스트에서만 바꾼다.
  final NotificationActions actionsOf;

  Future<void> _markAllAsRead(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(notificationViewModelProvider.notifier).markAllAsRead();
    } catch (_) {
      if (!context.mounted) return;
      PerchToast.show(
        context,
        AppLocalizations.of(context).notification_markReadFailed,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final notifications = ref.watch(notificationViewModelProvider);
    final list = notifications.valueOrNull;

    final Widget body;
    if (list != null && list.isNotEmpty) {
      body = _Groups(list, actionsOf: actionsOf);
    } else if (notifications.isLoading) {
      body = AppLoading.fullPage();
    } else if (list == null) {
      body = EmptyStateWidget(
        icon: Icons.cloud_off_outlined,
        title: l10n.notification_loadFailed,
        actionLabel: l10n.hc_retry,
        onAction: () => ref.invalidate(notificationViewModelProvider),
      );
    } else {
      body = EmptyStateWidget(
        icon: Icons.notifications_none,
        title: l10n.notification_empty,
        subtitle: l10n.notification_emptyHint,
      );
    }

    final back = SizedBox.square(
      dimension: 44,
      child: IconButton(
        tooltip: l10n.a11y_goBack,
        onPressed: () => context.popOrGo(RoutePaths.records),
        icon: const PerchIcon(PerchIconData.back),
      ),
    );
    final markAllRead = ref.watch(hasUnreadNotificationsProvider)
        ? PerchButton.text(
            label: l10n.notification_markAllRead,
            onPressed: () => _markAllAsRead(context, ref),
          )
        : null;

    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (usesTightText(context))
              PerchTopBar(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                leading: back,
                title: l10n.notification_title,
                actions: [?markAllRead],
              )
            else
              SizedBox(
                height: 56,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                  child: NavigationToolbar(
                    leading: Center(widthFactor: 1, child: back),
                    middle: PerchBarTitle(l10n.notification_title),
                    trailing: markAllRead == null
                        ? null
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [markAllRead],
                          ),
                  ),
                ),
              ),
            Expanded(
              child: RefreshIndicator.adaptive(
                color: AppColors.brandPrimary,
                onRefresh: () =>
                    ref.read(notificationViewModelProvider.notifier).refresh(),
                child: body is _Groups
                    ? body
                    : CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: body,
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _Day { today, yesterday, earlier }

_Day _dayOf(DateTime time, DateTime now) {
  if (!time.isBefore(DateTime(now.year, now.month, now.day))) return _Day.today;
  return time.isBefore(DateTime(now.year, now.month, now.day - 1))
      ? _Day.earlier
      : _Day.yesterday;
}

/// 오늘, 어제, 이전으로 나눈 목록. 받은 순서(최신이 먼저)를 지킨다.
class _Groups extends StatelessWidget {
  const _Groups(this.notifications, {required this.actionsOf});

  final List<AppNotification> notifications;
  final NotificationActions actionsOf;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    final groups = {
      for (final day in _Day.values)
        day: [
          for (final n in notifications)
            if (_dayOf(n.timestamp, now) == day) n,
        ],
    };

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        for (final MapEntry(key: day, value: items) in groups.entries)
          if (items.isNotEmpty) ...[
            Semantics(
              header: true,
              child: Text(
                switch (day) {
                  _Day.today => l10n.notification_today,
                  _Day.yesterday => l10n.notification_yesterday,
                  _Day.earlier => l10n.notification_earlier,
                },
                style: PerchText.label.copyWith(color: AppColors.textSecondary),
              ),
            ),
            for (final n in items)
              Padding(
                key: ValueKey(n.id),
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: _NotificationRow(n, day: day, actionsOf: actionsOf),
              ),
            const SizedBox(height: AppSpacing.md),
          ],
      ],
    );
  }
}

/// 제목만으로 뜻이 통해 설명을 보이지 않는 종류. 푸시에는 설명이 그대로 있다.
///
/// 요청은 무엇이 공유되는지 알고 답해야 하고, 모르는 종류는 제목으로 충분한지
/// 알 수 없으므로 여기에 넣지 않는다.
bool _titleSaysItAll(Map<String, dynamic> data) => const {
      'daily_reminder',
      'weekly_insight',
      // data가 저장되기 전의 기록 알림과 주간 요약.
      'reminder',
      'insight',
      'friend_poke',
      'friend_cheer',
    }.contains(data['type']);

/// 알림 한 줄. 누르면 관련 화면을 열고, 옆으로 밀면 지운다.
class _NotificationRow extends ConsumerStatefulWidget {
  const _NotificationRow(
    this.notification, {
    required this.day,
    required this.actionsOf,
  });

  final AppNotification notification;
  final _Day day;
  final NotificationActions actionsOf;

  @override
  ConsumerState<_NotificationRow> createState() => _NotificationRowState();
}

class _NotificationRowState extends ConsumerState<_NotificationRow> {
  bool _busy = false;

  NotificationViewModel get _viewModel =>
      ref.read(notificationViewModelProvider.notifier);

  void _open() {
    final notification = widget.notification;
    if (!notification.isRead) {
      unawaited(_viewModel.markAsRead(notification.id));
    }
    NotificationNavigation.open(GoRouter.of(context), notification.data);
  }

  Future<void> _run(NotificationAction action) async {
    final viewModel = _viewModel;
    setState(() => _busy = true);
    try {
      await action.run();
      unawaited(viewModel.markAsRead(widget.notification.id));
      await viewModel.refresh();
    } catch (_) {
      if (mounted) {
        PerchToast.show(
          context,
          AppLocalizations.of(context).notification_actionFailed,
          duration: AppDurations.snackBarDisplay,
        );
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _delete() async {
    // 지우면 이 줄이 바로 사라지므로 토스트는 앱 최상위에 띄운다.
    final root = Navigator.of(context, rootNavigator: true).context;
    try {
      await _viewModel.delete(widget.notification.id);
    } catch (_) {
      if (!root.mounted) return;
      PerchToast.show(
        root,
        AppLocalizations.of(root).notification_deleteError,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final notification = widget.notification;
    final actions = widget.actionsOf(l10n, ref, notification);
    final secondary =
        PerchText.caption.copyWith(color: AppColors.textSecondary);

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Text(
          notification.title,
          style: PerchText.bodyS.copyWith(color: AppColors.textPrimary),
        ),
        if (notification.message.isNotEmpty &&
            !_titleSaysItAll(notification.data))
          Text(notification.message, style: secondary),
        Text(_time(context), style: secondary),
      ],
    );

    final row = Dismissible(
      key: ValueKey(notification.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => _delete(),
      background: Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        decoration: const BoxDecoration(
          color: AppColors.statusDanger,
          borderRadius: AppRadius.radiusLg,
        ),
        child: Text(
          l10n.common_delete,
          style: PerchText.label.copyWith(color: AppColors.white),
        ),
      ),
      child: PerchCard(
        onTap: actions.isEmpty ? _open : null,
        child: actions.isEmpty
            ? Row(
                spacing: 10,
                children: [
                  if (!notification.isRead)
                    Semantics(
                      label: l10n.notification_unread,
                      child: const UnreadDot(),
                    ),
                  Expanded(child: text),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 10,
                children: [
                  text,
                  Row(
                    spacing: AppSpacing.sm,
                    children: [
                      for (final action in actions)
                        Expanded(
                          child: (action.primary
                              ? PerchButton.new
                              : PerchButton.secondary)(
                            label: action.label,
                            size: PerchButtonSize.small,
                            onPressed: _busy ? null : () => _run(action),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
      ),
    );
    // 화면 읽기 기능으로는 밀 수 없으므로 동작으로도 준다.
    return Semantics(
      customSemanticsActions: {
        CustomSemanticsAction(label: l10n.common_delete): _delete,
      },
      child: row,
    );
  }

  String _time(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final time = widget.notification.timestamp;
    final now = DateTime.now();
    final clock = TimeOfDay.fromDateTime(time).format(context);
    switch (widget.day) {
      case _Day.today:
        // 휴대폰 시계가 서버보다 늦으면 음수다.
        final passed = now.difference(time);
        if (passed.inMinutes < 1) return l10n.notification_justNow;
        if (passed.inHours < 1) {
          return l10n.notification_minutesAgo(passed.inMinutes);
        }
        return l10n.notification_hoursAgo(passed.inHours);
      case _Day.yesterday:
        return l10n.notification_yesterdayAt(clock);
      case _Day.earlier:
        final dates = MaterialLocalizations.of(context);
        final date = time.year == now.year
            ? dates.formatShortMonthDay(time)
            : dates.formatShortDate(time);
        return '$date $clock';
    }
  }
}
