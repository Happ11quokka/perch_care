import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../repositories/location_repository.dart';
import '../../router/app_tab.dart';
import '../../router/navigation_extensions.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/hospital/hospital_search_view_model.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/perch/perch.dart';
import 'hospital_card.dart';
import 'hospital_parts.dart';
import 'hospital_text.dart';

/// 조류 진료 병원 찾기 (Figma M2). `openHospitalSearch`로 연다.
///
/// 처음에는 전국 목록이고, 위치는 사용자가 눌렀을 때만 묻는다.
class HospitalSearchScreen extends ConsumerWidget {
  const HospitalSearchScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final search = ref.watch(hospitalSearchViewModelProvider);

    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: AppColors.surfaceCard,
            child: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _TitleRow(),
                  if (search.valueOrNull case final state?) _FilterRow(state),
                ],
              ),
            ),
          ),
          Expanded(
            child: search.when(
              skipLoadingOnReload: true,
              loading: AppLoading.fullPage,
              error: (_, _) => HospitalMessage(
                l10n.hospital_loadFailed,
                onRetry: () => ref.invalidate(hospitalSearchViewModelProvider),
              ),
              data: _Results.new,
            ),
          ),
        ],
      ),
    );
  }
}

class _TitleRow extends StatelessWidget {
  const _TitleRow();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(
        children: [
          const SizedBox(width: AppSpacing.xs),
          IconButton(
            tooltip: l10n.a11y_goBack,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            onPressed: () => context.popOrGo(AppTab.angbaksa.path),
            icon: const PerchIcon(PerchIconData.back, size: 20),
          ),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                l10n.hospital_title,
                style: PerchText.titleS.copyWith(color: AppColors.textPrimary),
              ),
            ),
          ),
          // 자리: 지도·목록 전환 (#40)
          const SizedBox(width: AppSpacing.lg),
        ],
      ),
    );
  }
}

class _FilterRow extends ConsumerWidget {
  const _FilterRow(this.state);

  final HospitalSearchState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final viewModel = ref.read(hospitalSearchViewModelProvider.notifier);
    final count = state.results.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.md,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              // 자리: 응급 진료 칩 (#41)
              PerchChip(
                label: l10n.hospital_nearMe,
                selected: state.nearby,
                onSheet: true,
                onTap: () async {
                  // 시스템 창이 뜨기 전에 위치를 어디에 쓰는지 먼저 알린다.
                  if (state.position == null) {
                    final agreed = await _askForLocation(context);
                    if (agreed != true) return;
                  }
                  await viewModel.showNearby();
                },
              ),
              PerchChip(
                label: l10n.hospital_regionChip(
                  l10n.hospitalRegionName(state.region),
                ),
                selected: !state.nearby,
                onSheet: true,
                onTap: () => showPerchBottomSheet<void>(
                  context,
                  builder: (sheet) => PerchBottomSheet(
                    title: l10n.hospital_regionTitle,
                    child: HospitalRegionChips(
                      state: state,
                      onSelected: (region) {
                        viewModel.selectRegion(region);
                        Navigator.pop(sheet);
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
          Semantics(
            liveRegion: true,
            child: Text(
              state.position == null
                  ? l10n.hospital_sortName(count)
                  : l10n.hospital_sortDistance(count),
              style: PerchText.caption.copyWith(color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Future<bool?> _askForLocation(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return showPerchBottomSheet<bool>(
      context,
      builder: (sheet) => PerchBottomSheet(
        title: l10n.hospital_locationTitle,
        actions: [
          PerchButton(
            label: l10n.hospital_locationUse,
            onPressed: () => Navigator.pop(sheet, true),
          ),
          PerchButton.text(
            label: l10n.common_cancel,
            onPressed: () => Navigator.pop(sheet),
          ),
        ],
        child: Text(
          l10n.hospital_locationReason,
          style: PerchText.bodyS.copyWith(color: AppColors.textSecondary),
        ),
      ),
    );
  }
}

class _Results extends ConsumerWidget {
  const _Results(this.state);

  final HospitalSearchState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final viewModel = ref.read(hospitalSearchViewModelProvider.notifier);
    final results = state.results;
    final noneNearby = state.nearby && results.every((r) => r.meters == null);
    final hidden = state.hiddenUnlocatedCount;
    final caption = PerchText.caption.copyWith(color: AppColors.textSecondary);

    final locationCard = _locationCard(l10n, viewModel);
    final before = [
      ?locationCard,
      if (results.isEmpty && !state.nearby)
        _Notice(
          title: state.directory.hospitals.isEmpty
              ? l10n.hospital_listEmpty
              : l10n.hospital_regionEmpty,
        ),
      if (noneNearby)
        _Notice(
          title: l10n.hospital_nearbyEmptyTitle,
          body: l10n.hospital_nearbyEmptyBody,
        ),
    ];
    final after = [
      if (state.nearby)
        _Notice(
          body: hidden > 0 ? l10n.hospital_unlocated(hidden) : null,
          child: HospitalRegionChips(
            state: state,
            onSelected: viewModel.selectRegion,
          ),
        ),
      if (state.position != null) Text(l10n.hospital_distanceNote, style: caption),
      HospitalSources(state.directory.attributions),
    ];

    return RefreshIndicator(
      color: AppColors.brandPrimary,
      onRefresh: () async {
        if (state.nearby) viewModel.showNearby();
        final refreshed = await viewModel.refresh();
        if (!refreshed && context.mounted) {
          PerchToast.show(context, l10n.hospital_refreshFailed);
        }
      },
      child: ListView.separated(
        // 조건을 바꾸면 맨 위부터 보여 준다.
        key: ValueKey((state.nearby, state.region)),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.xxl + MediaQuery.paddingOf(context).bottom,
        ),
        itemCount: before.length + results.length + after.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.lg),
        itemBuilder: (context, index) {
          if (index < before.length) return before[index];
          final i = index - before.length;
          if (i >= results.length) return after[i - results.length];
          final hospital = results[i].hospital;
          final card = HospitalCard(
            hospital,
            key: ValueKey(hospital.id),
            distance: l10n.hospitalDistance(state, hospital),
          );
          final startsUnlocated = state.nearby &&
              results[i].meters == null &&
              (i == 0 || results[i - 1].meters != null);
          if (!startsUnlocated) return card;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [
              Text(
                l10n.hospital_nearRegions,
                style:
                    PerchText.label.copyWith(color: AppColors.textSecondary),
              ),
              card,
            ],
          );
        },
      ),
    );
  }

  /// 위치를 묻거나, 찾는 중이거나, 못 찾은 까닭. 위치를 알면 없다.
  Widget? _locationCard(
    AppLocalizations l10n,
    HospitalSearchViewModel viewModel,
  ) {
    if (state.locating) {
      return state.position != null
          ? null
          : _Notice(
              title: l10n.hospital_locating,
              child: const LinearProgressIndicator(
                color: AppColors.brandPrimary,
                backgroundColor: AppColors.surfaceSunken,
              ),
            );
    }
    if (state.locationProblem case final problem?) {
      final inSettings =
          problem == LocationProblem.blocked || problem == LocationProblem.off;
      return _Notice(
        title: switch (problem) {
          LocationProblem.denied => l10n.hospital_locationDenied,
          LocationProblem.blocked => l10n.hospital_locationBlocked,
          LocationProblem.off => l10n.hospital_locationOff,
          LocationProblem.notFound => l10n.hospital_locationNotFound,
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.md,
          children: [
            HospitalRegionChips(
              state: state,
              onSelected: viewModel.selectRegion,
            ),
            if (problem != LocationProblem.denied)
              PerchButton.secondary(
                label: inSettings ? l10n.hospital_openSettings : l10n.hc_retry,
                size: PerchButtonSize.small,
                onPressed: inSettings
                    ? viewModel.openLocationSettings
                    : viewModel.showNearby,
              ),
          ],
        ),
      );
    }
    if (state.position != null || state.region != null) return null;
    return _Notice(
      title: l10n.hospital_locationTitle,
      body: l10n.hospital_locationReason,
      child: PerchButton(
        label: l10n.hospital_locationUse,
        size: PerchButtonSize.medium,
        onPressed: viewModel.showNearby,
      ),
    );
  }
}

/// 목록 사이의 안내 카드.
class _Notice extends StatelessWidget {
  const _Notice({this.title, this.body, this.child});

  final String? title;
  final String? body;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return PerchCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          if (title case final title?)
            Semantics(
              liveRegion: true,
              child: Text(
                title,
                style: PerchText.label.copyWith(color: AppColors.textPrimary),
              ),
            ),
          if (body case final body?)
            Text(
              body,
              style: PerchText.bodyS.copyWith(color: AppColors.textSecondary),
            ),
          ?child,
        ],
      ),
    );
  }
}
