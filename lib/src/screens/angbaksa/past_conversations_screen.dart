import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/consultation.dart';
import '../../providers/today_provider.dart';
import '../../router/app_tab.dart';
import '../../router/chat_navigation.dart';
import '../../router/navigation_extensions.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/angbaksa/past_conversations_view_model.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/perch/perch.dart';
import 'conversation_bird_name.dart';

/// 지난 대화 (A6). 출시된 앱에서 나눈 대화도 함께 보인다. 지우기는 대화 화면에 있다.
class PastConversationsScreen extends ConsumerStatefulWidget {
  const PastConversationsScreen({super.key});

  @override
  ConsumerState<PastConversationsScreen> createState() =>
      _PastConversationsScreenState();
}

class _PastConversationsScreenState
    extends ConsumerState<PastConversationsScreen> {
  bool _wasVisible = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 대화나 다른 탭에서 돌아오면 다시 읽는다. 그사이 묻거나 지웠을 수 있다.
    // 못 읽으면 보던 목록을 둔다.
    final isVisible = TickerMode.valuesOf(context).enabled;
    if (isVisible && !_wasVisible) {
      unawaited(
        ref.read(pastConversationsViewModelProvider.notifier).refresh(),
      );
    }
    _wasVisible = isVisible;
  }

  Future<void> _refresh() async {
    final refreshed =
        await ref.read(pastConversationsViewModelProvider.notifier).refresh();
    if (!refreshed && mounted) {
      PerchToast.show(
        context,
        AppLocalizations.of(context).angbaksa_pastLoadFailed,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final past = ref.watch(pastConversationsViewModelProvider);
    final shown = past.valueOrNull;

    final Widget body;
    if (shown != null && shown.conversations.isNotEmpty) {
      final conversations = shown.conversations;
      body = RefreshIndicator.adaptive(
        color: AppColors.brandPrimary,
        onRefresh: _refresh,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
          ),
          itemCount: conversations.length + (shown.hasMore ? 1 : 0),
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) => i == conversations.length
              ? _More(
                  key: ValueKey(conversations.length),
                  load: ref
                      .read(pastConversationsViewModelProvider.notifier)
                      .loadMore,
                )
              : _ConversationRow(
                  key: ValueKey(conversations[i].id),
                  conversation: conversations[i],
                  onTap: () => unawaited(
                    openConversation(context, conversations[i].id),
                  ),
                ),
        ),
      );
    } else if (past.isLoading) {
      body = AppLoading.fullPage();
    } else if (shown == null) {
      body = EmptyStateWidget(
        icon: Icons.cloud_off_outlined,
        title: l10n.angbaksa_pastLoadFailed,
        subtitle: l10n.angbaksa_pastLoadFailedHint,
        actionLabel: l10n.hc_retry,
        onAction: () => ref.invalidate(pastConversationsViewModelProvider),
      );
    } else {
      body = EmptyStateWidget(
        icon: Icons.forum_outlined,
        title: l10n.angbaksa_pastEmpty,
        subtitle: l10n.angbaksa_pastEmptyHint,
        actionLabel: l10n.angbaksa_pastAsk,
        onAction: () => context.popOrGo(AppTab.angbaksa.path),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: l10n.a11y_goBack,
                      constraints:
                          const BoxConstraints(minWidth: 44, minHeight: 44),
                      onPressed: () => context.popOrGo(AppTab.angbaksa.path),
                      icon: const PerchIcon(PerchIconData.back),
                    ),
                    Expanded(
                      child: PerchBarTitle(l10n.angbaksa_pastChats),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

class _ConversationRow extends ConsumerWidget {
  const _ConversationRow({
    super.key,
    required this.conversation,
    required this.onTap,
  });

  final ConversationSummary conversation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final at = conversation.lastMessageAt;
    final format = at.year == ref.watch(todayProvider).year
        ? DateFormat.MMMd(l10n.localeName)
        : DateFormat.yMMMd(l10n.localeName);
    final small = PerchText.caption.copyWith(color: AppColors.textSecondary);
    return PerchCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: 14,
      ),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.xs,
        children: [
          Row(
            spacing: AppSpacing.sm,
            children: [
              Expanded(
                child: Text(
                  conversation.birds
                      .map((bird) => bird.displayName(l10n))
                      .join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: small,
                ),
              ),
              Text(format.format(at), style: small),
            ],
          ),
          // 사용자가 쓴 글이다. 서식으로 읽지 않는다.
          Text(
            conversation.title.isEmpty
                ? l10n.angbaksa_untitled
                : conversation.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: PerchText.label.copyWith(color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }
}

/// 목록의 끝. 화면 가까이 오면 다음 쪽을 부르고, 실패하면 다시 누르게 한다.
class _More extends StatefulWidget {
  const _More({super.key, required this.load});

  final Future<bool> Function() load;

  @override
  State<_More> createState() => _MoreState();
}

class _MoreState extends State<_More> {
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final loaded = await widget.load();
    if (mounted) setState(() => _failed = !loaded);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (!_failed) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Column(
      children: [
        Text(
          l10n.angbaksa_pastLoadFailed,
          textAlign: TextAlign.center,
          style: PerchText.caption.copyWith(color: AppColors.textSecondary),
        ),
        PerchButton.text(
          label: l10n.hc_retry,
          onPressed: () {
            setState(() => _failed = false);
            unawaited(_load());
          },
        ),
      ],
    );
  }
}
