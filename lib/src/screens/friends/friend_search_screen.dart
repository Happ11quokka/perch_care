import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/friend.dart';
import '../../repositories/friend_repository.dart';
import '../../theme/colors.dart';
import '../../theme/large_text.dart';
import '../../theme/durations.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/friend/friend_search_view_model.dart';
import '../../view_models/friend/friends_view_model.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/perch/perch.dart';
import '../settings/settings_page.dart';
import 'friend_code.dart';
import 'friend_parts.dart';

/// 친구 코드로 찾기 (Figma F4). 네 글자를 다 적으면 바로 찾는다.
class FriendSearchScreen extends ConsumerStatefulWidget {
  const FriendSearchScreen({super.key});

  @override
  ConsumerState<FriendSearchScreen> createState() => _FriendSearchScreenState();
}

class _FriendSearchScreenState extends ConsumerState<FriendSearchScreen> {
  final _code = TextEditingController();

  FriendSearchViewModel get _viewModel =>
      ref.read(friendSearchViewModelProvider.notifier);

  @override
  void initState() {
    super.initState();
    _code.addListener(() => unawaited(_viewModel.typed(_code.text)));
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final search = ref.watch(friendSearchViewModelProvider);
    final caption =
        PerchText.caption.copyWith(color: AppColors.textSecondary);

    return SettingsPage(
      title: l10n.friend_find,
      titleAtStart: true,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        children: [
          PerchTextField(
            controller: _code,
            code: true,
            autofocus: true,
            label: l10n.friend_codeLabel,
            hint: 'PERCH-',
            maxLength: 20,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) {
              if (search.hasError) unawaited(_viewModel.retry());
            },
            // 글자가 크면 코드가 한 줄에 다 보이게 자리를 내준다.
            leading: usesLargeText(context)
                ? null
                : const PerchIcon(
                    PerchIconData.search,
                    color: AppColors.textSecondary,
                  ),
            trailing: ListenableBuilder(
              listenable: _code,
              builder: (_, _) => _code.text.isEmpty
                  ? const SizedBox.shrink()
                  : IconButton(
                      tooltip: l10n.friend_clear,
                      onPressed: _code.clear,
                      icon: const PerchIcon(
                        PerchIconData.close,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(l10n.friend_codeHint, style: caption),
          const SizedBox(height: AppSpacing.xxl),
          // 결과가 바뀌면 화면 읽기 기능이 읽어 준다.
          Semantics(liveRegion: true, child: _Result(search)),
          const _MyCode(),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.friend_shareNotice, style: caption),
          const _Blocked(),
        ],
      ),
    );
  }
}

class _Result extends ConsumerStatefulWidget {
  const _Result(this.search);

  final AsyncValue<FriendSearch?> search;

  @override
  ConsumerState<_Result> createState() => _ResultState();
}

class _ResultState extends ConsumerState<_Result> {
  bool _busy = false;

  FriendSearchViewModel get _viewModel =>
      ref.read(friendSearchViewModelProvider.notifier);

  /// [send]가 돌려준 문구를 보인다. null이면 화면의 결과가 말해 준다.
  Future<void> _run(Future<String?> Function() send) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    String? message;
    try {
      message = await send();
    } on FriendLimitReached {
      message = l10n.friend_searchLimit;
    } on FriendsFull {
      message = l10n.friend_limit;
    } catch (_) {
      message = l10n.friend_actionFailed;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (message != null) {
      PerchToast.show(context, message, duration: AppDurations.snackBarDisplay);
    }
  }

  void _request(String name) => _run(() async {
        final l10n = AppLocalizations.of(context);
        return switch (await _viewModel.request()) {
          FriendRelation.requested => l10n.friend_requestSent(name),
          FriendRelation.friend => l10n.friend_accepted(name),
          _ => null,
        };
      });

  void _accept(String name) => _run(() async {
        final l10n = AppLocalizations.of(context);
        return await _viewModel.accept() == null
            ? l10n.friend_requestGone
            : l10n.friend_accepted(name);
      });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final search = widget.search;

    final Widget content;
    if (search.isLoading) {
      content = Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: AppLoading.fullPage(),
      );
    } else if (search.hasError) {
      final limited = search.error is FriendLimitReached;
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          _message(limited ? l10n.friend_searchLimit : l10n.friend_searchFailed),
          if (!limited)
            PerchButton.secondary(
              label: l10n.hc_retry,
              onPressed: () => unawaited(_viewModel.retry()),
            ),
        ],
      );
    } else if (search.value case final found?) {
      final person = found.person;
      content = person == null
          ? _message(l10n.friend_notFound)
          : _person(l10n, person);
    } else {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Text(
            l10n.friend_searchResult,
            style: PerchText.caption.copyWith(color: AppColors.textSecondary),
          ),
          content,
        ],
      ),
    );
  }

  Widget _message(String text) => PerchCard(
        child: Text(
          text,
          style: PerchText.bodyS.copyWith(color: AppColors.textPrimary),
        ),
      );

  /// 친구가 되기 전에는 이름만 보인다.
  Widget _person(AppLocalizations l10n, FoundPerson person) {
    final name = personName(l10n, person.name);
    final button = switch (person.relation) {
      FriendRelation.none => PerchButton(
          label: l10n.friend_add,
          icon: const PerchIcon(
            PerchIconData.addFriend,
            color: AppColors.onBrandPrimary,
          ),
          onPressed: _busy ? null : () => _request(name),
        ),
      FriendRelation.received => PerchButton(
          label: l10n.friend_accept,
          onPressed: _busy ? null : () => _accept(name),
        ),
      FriendRelation.requested => _done(l10n.friend_requested),
      FriendRelation.friend => _done(l10n.friend_searchAlready),
      FriendRelation.self => _done(l10n.friend_searchSelf),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        PerchCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            spacing: AppSpacing.md,
            children: [
              const FriendThumb(),
              Expanded(
                child: Text(
                  person.relation == FriendRelation.received
                      ? l10n.friend_requestReceived(name)
                      : name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style:
                      PerchText.label.copyWith(color: AppColors.textPrimary),
                ),
              ),
            ],
          ),
        ),
        button,
      ],
    );
  }

  /// 누를 수 없지만 읽어야 하는 상태라 꺼진 버튼의 흐린 색을 쓰지 않는다.
  Widget _done(String label) => Container(
        constraints: const BoxConstraints(minHeight: 56),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: const BoxDecoration(
          color: AppColors.surfaceSunken,
          borderRadius: AppRadius.radiusLg,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: PerchText.button.copyWith(color: AppColors.textSecondary),
        ),
      );
}

/// 내 코드와 복사, 코드 바꾸기.
class _MyCode extends ConsumerWidget {
  const _MyCode();

  Future<void> _change(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showPerchConfirmDialog(
      context,
      title: l10n.friend_changeCodeTitle,
      message: l10n.friend_changeCodeBody,
      confirmLabel: l10n.friend_changeCodeConfirm,
      destructive: false,
    );
    if (!confirmed || !context.mounted) return;
    String message;
    try {
      await ref.read(friendCodeViewModelProvider.notifier).change();
      message = l10n.friend_codeChanged;
    } on FriendLimitReached {
      message = l10n.friend_changeCodeLimit;
    } catch (_) {
      message = l10n.friend_actionFailed;
    }
    if (context.mounted) {
      PerchToast.show(context, message, duration: AppDurations.snackBarDisplay);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(friendCodeViewModelProvider);
    final code = state.valueOrNull;
    if (code == null) {
      return state.hasError
          ? SettingsLoadFailed(
              message: l10n.friend_codeLoadFailed,
              onRetry: () => ref.invalidate(friendCodeViewModelProvider),
            )
          : const SizedBox(height: 68);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surfaceSunken,
            borderRadius: AppRadius.radiusLg,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.friend_myCodeBar(code),
                  style:
                      PerchText.bodyS.copyWith(color: AppColors.textSecondary),
                ),
              ),
              PerchButton.text(
                label: l10n.friend_copy,
                textStyle:
                    PerchText.label.copyWith(color: AppColors.textPrimary),
                onPressed: () => copyFriendCode(context, code),
              ),
            ],
          ),
        ),
        PerchButton.text(
          label: l10n.friend_changeCode,
          onPressed: () => _change(context, ref),
        ),
      ],
    );
  }
}

/// 차단한 사람. 있을 때만 보인다.
class _Blocked extends ConsumerWidget {
  const _Blocked();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final blocked =
        ref.watch(friendsViewModelProvider).valueOrNull?.blocked ?? const [];
    if (blocked.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxl),
      child: SettingsGroup(
        rows: [
          SettingsRow(
            label: l10n.friend_blockedCount(blocked.length),
            onTap: () => showPerchBottomSheet<void>(
              context,
              builder: (_) => const _BlockedSheet(),
            ),
          ),
        ],
      ),
    );
  }
}

class _BlockedSheet extends ConsumerWidget {
  const _BlockedSheet();

  Future<void> _unblock(
    BuildContext context,
    WidgetRef ref,
    PersonName person,
  ) async {
    final viewModel = ref.read(friendsViewModelProvider.notifier);
    try {
      await viewModel.unblock(person.id);
    } catch (_) {
      if (!context.mounted) return;
      PerchToast.show(
        context,
        AppLocalizations.of(context).friend_actionFailed,
      );
      return;
    }
    if (!context.mounted) return;
    final left = ref.read(friendsViewModelProvider).valueOrNull?.blocked;
    if (left != null && left.isEmpty) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final blocked =
        ref.watch(friendsViewModelProvider).valueOrNull?.blocked ?? const [];
    return PerchBottomSheet(
      title: l10n.friend_blockedTitle,
      child: Column(
        children: [
          for (final person in blocked)
            Row(
              children: [
                Expanded(
                  child: Text(
                    personName(l10n, person.name),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: PerchText.bodyS
                        .copyWith(color: AppColors.textPrimary),
                  ),
                ),
                PerchButton.text(
                  label: l10n.friend_unblock,
                  onPressed: () => _unblock(context, ref, person),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
