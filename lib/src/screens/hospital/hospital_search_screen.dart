import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../repositories/location_repository.dart';
import '../../router/app_tab.dart';
import '../../router/navigation_extensions.dart';
import '../../router/visit_summary_navigation.dart';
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
class HospitalSearchScreen extends ConsumerStatefulWidget {
  const HospitalSearchScreen({super.key, this.emergency = false});

  /// 응급 필터를 켜고 연다.
  final bool emergency;

  @override
  ConsumerState<HospitalSearchScreen> createState() =>
      _HospitalSearchScreenState();
}

class _HospitalSearchScreenState extends ConsumerState<HospitalSearchScreen> {
  @override
  void initState() {
    super.initState();
    if (!widget.emergency) return;
    final viewModel = ref.read(hospitalSearchViewModelProvider.notifier);
    // 화면을 그리는 중에는 상태를 바꿀 수 없다. 목록은 이보다 늦게 온다.
    Future.microtask(() => viewModel.showEmergencyOnly(true));
  }

  @override
  Widget build(BuildContext context) {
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
                  if (search.valueOrNull case final state?) ...[
                    _FilterRow(state),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        0,
                        AppSpacing.lg,
                        AppSpacing.sm,
                      ),
                      child: HospitalListAge(state),
                    ),
                  ],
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
        AppSpacing.xs,
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.md,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              PerchChip(
                label: l10n.hospital_emergency,
                selected: state.emergencyOnly,
                onSheet: true,
                onTap: () => viewModel.showEmergencyOnly(!state.emergencyOnly),
              ),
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
              state.emergencyOnly
                  ? l10n.hospital_emergencyCount(count)
                  : state.position == null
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
    final emergency = state.emergencyOnly;
    final confirmed = state.results;
    final callFirst =
        emergency && confirmed.isEmpty ? state.callFirst : null;
    final results = callFirst?.results ?? confirmed;
    final elsewhere = callFirst?.elsewhere ?? false;
    final noneNearby = !emergency && state.nearby && results.every((r) => r.meters == null);
    final hidden = emergency ? 0 : state.hiddenUnlocatedCount;
    final caption = PerchText.caption.copyWith(color: AppColors.textSecondary);

    final locationCard = _locationCard(l10n, viewModel);
    final visitSummary = HospitalLinkRow(
      label: l10n.hospital_visitSummary,
      onTap: () => openVisitSummary(context),
    );
    final before = [
      if (callFirst != null)
        _NoneConfirmed(state, callable: results.isNotEmpty)
      else if (emergency)
        _Notice(body: l10n.emergency_callBefore),
      ?locationCard,
      if (emergency) visitSummary,
      if (callFirst != null && results.isNotEmpty)
        _CallFirstHeader(count: results.length, elsewhere: elsewhere),
      if (!emergency && results.isEmpty && !state.nearby)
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
      if (emergency)
        PerchButton.secondary(
          label: l10n.hospital_showAll,
          onPressed: () => viewModel.showEmergencyOnly(false),
        ),
      if (state.nearby)
        _Notice(
          title: emergency ? l10n.hospital_regionTitle : null,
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
        key: ValueKey((state.nearby, state.region, emergency)),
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
            emergency: emergency,
          );
          final startsUnlocated = state.nearby &&
              !elsewhere &&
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
    final useLocation = PerchButton(
      label: l10n.hospital_locationUse,
      size: PerchButtonSize.medium,
      onPressed: viewModel.showNearby,
    );
    return _Notice(
      title: l10n.hospital_locationTitle,
      body: l10n.hospital_locationReason,
      // 급하면 위치를 허용하지 않고도 한 번에 지역을 고를 수 있게 한다.
      child: state.emergencyOnly
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.md,
              children: [
                useLocation,
                HospitalRegionChips(
                  state: state,
                  onSelected: viewModel.selectRegion,
                ),
              ],
            )
          : useLocation,
    );
  }
}

/// 응급 필터에 맞는 병원이 없다. 확인된 곳이 거의 없는 동안에는 이것이 보통의 화면이다.
class _NoneConfirmed extends ConsumerWidget {
  const _NoneConfirmed(this.state, {required this.callable});

  final HospitalSearchState state;

  /// 아래에 전화해 볼 병원이 있다.
  final bool callable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    if (state.directory.hospitals.isEmpty) {
      return _Notice(title: l10n.hospital_listEmpty);
    }
    final total = state.confirmedTotal;
    return _Notice(
      title: total == 0
          ? l10n.hospital_emergencyNoneTitle
          : l10n.hospital_emergencyNoneHereTitle,
      body: callable
          ? l10n.hospital_emergencyNoneBody
          : total == 0
          ? l10n.hospital_emergencyNoPhones
          : null,
      child: total == 0
          ? null
          : PerchButton.secondary(
              label: l10n.hospital_emergencySeeConfirmed(total),
              size: PerchButtonSize.small,
              onPressed: () => ref
                  .read(hospitalSearchViewModelProvider.notifier)
                  .selectRegion(null),
            ),
    );
  }
}

/// 확인된 목록이 아니라는 것을 카드 앞에서 밝힌다.
class _CallFirstHeader extends StatelessWidget {
  const _CallFirstHeader({required this.count, required this.elsewhere});

  final int count;
  final bool elsewhere;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.xs,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.hospital_callFirstTitle(count),
            style: PerchText.titleS.copyWith(color: AppColors.textPrimary),
          ),
        ),
        if (elsewhere)
          Text(
            l10n.hospital_callFirstElsewhere,
            style: PerchText.bodyS.copyWith(color: AppColors.textSecondary),
          ),
      ],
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
