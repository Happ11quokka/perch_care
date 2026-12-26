import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/hospital.dart';
import '../../router/app_tab.dart';
import '../../router/navigation_extensions.dart';
import '../../router/visit_summary_navigation.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/hospital/hospital_map_view_model.dart';
import '../../view_models/hospital/hospital_search_view_model.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/perch/perch.dart';
import 'hospital_card.dart';
import 'hospital_city_picker.dart';
import 'hospital_map_view.dart';
import 'hospital_parts.dart';
import 'hospital_text.dart';

/// 조류 진료 병원 찾기 (Figma M1, M2). `openHospitalSearch`로 연다.
///
/// 처음에는 전국 목록이고, 위치는 사용자가 눌렀을 때만 묻는다. 지도도 눌러야 열린다.
/// 열면 네이버와 통신하기 때문이다. 중국어권 병원이 있으면 한국과 나눠 보여 주고,
/// 그곳은 지도 대신 도시 약도로 찾는다.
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
    Future.microtask(() => viewModel.showNeed(HospitalNeed.emergency));
  }

  @override
  Widget build(BuildContext context) {
    final search = ref.watch(hospitalSearchViewModelProvider);
    final map = ref.watch(hospitalMapViewModelProvider);
    final korean = search.valueOrNull?.area == HospitalArea.korea;
    final onMap = korean && map.onMap;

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
                  _TitleRow(map: korean ? map : null),
                  if (search.valueOrNull case final state?) ...[
                    // 지도는 한국뿐이고, 글자가 크면 이 줄이 지도 자리를 다 차지한다.
                    if (state.hasChinese && !onMap) _AreaRow(state.area),
                    _FilterRow(state, onMap: onMap),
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
              error: (_, _) => const HospitalLoadFailed(),
              data: (state) => onMap
                  ? HospitalMapView(state, map)
                  : _Results(
                      state,
                      mapUnavailable: map == HospitalMapStatus.unavailable,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TitleRow extends ConsumerWidget {
  const _TitleRow({required this.map});

  /// 보여 줄 병원이 아직 없으면 null이고, 지도로 바꿀 수 없다.
  final HospitalMapStatus? map;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return PerchTopBar(
      padding: const EdgeInsets.only(left: AppSpacing.xs, right: AppSpacing.lg),
      leading: IconButton(
        tooltip: l10n.a11y_goBack,
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        onPressed: () => context.popOrGo(AppTab.angbaksa.path),
        icon: const PerchIcon(PerchIconData.back, size: 20),
      ),
      title: l10n.hospital_title,
      actions: [
        if (map case final map?)
          PerchSegment(
            style: PerchSegmentStyle.view,
            items: [
              PerchSegmentItem(value: true, label: l10n.hospital_viewMap),
              PerchSegmentItem(value: false, label: l10n.hospital_viewList),
            ],
            selected: map.onMap,
            onChanged: (toMap) {
              final viewModel = ref.read(hospitalMapViewModelProvider.notifier);
              toMap ? viewModel.open() : viewModel.close();
            },
          ),
      ],
    );
  }
}

class _AreaRow extends ConsumerWidget {
  const _AreaRow(this.selected);

  final HospitalArea selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: PerchSegment(
        items: [
          for (final area in HospitalArea.values)
            PerchSegmentItem(value: area, label: l10n.hospitalArea(area)),
        ],
        selected: selected,
        onChanged: (area) {
          ref.read(hospitalMapViewModelProvider.notifier).close();
          ref.read(hospitalSearchViewModelProvider.notifier).selectArea(area);
        },
      ),
    );
  }
}

class _FilterRow extends ConsumerWidget {
  const _FilterRow(this.state, {required this.onMap});

  final HospitalSearchState state;
  final bool onMap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final viewModel = ref.read(hospitalSearchViewModelProvider.notifier);
    final (:results, :confirmed, elsewhere: _) = state.shown;
    final count = results.length;
    final korean = state.area == HospitalArea.korea;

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
              for (final need in HospitalNeed.values)
                PerchChip(
                  label: l10n.hospitalNeed(need),
                  selected: state.need == need,
                  onSheet: true,
                  onTap: () =>
                      viewModel.showNeed(state.need == need ? null : need),
                ),
              if (korean) ...[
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
            ],
          ),
          Semantics(
            liveRegion: true,
            child: Text(
              // 전화해 볼 병원까지 그 진료를 하는 곳으로 세지 않는다.
              state.need != null && confirmed > 0
                  ? l10n.hospitalNeedCount(state.need!, confirmed)
                  : onMap || state.need != null
                  ? l10n.hospital_mapCount(count)
                  : state.position == null || !korean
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
  const _Results(this.state, {required this.mapUnavailable});

  final HospitalSearchState state;

  /// 지도를 열려다 못 열었다.
  final bool mapUnavailable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final viewModel = ref.read(hospitalSearchViewModelProvider.notifier);
    final emergency = state.emergencyOnly;
    final everyHospital = state.need == null;
    final korean = state.area == HospitalArea.korea;
    final (:results, :confirmed, :elsewhere) = state.shown;
    final callFirst = results.length - confirmed;
    final noneNearby = everyHospital && state.nearby && results.every((r) => r.meters == null);
    final hidden = everyHospital ? state.hiddenUnlocatedCount : 0;
    final caption = PerchText.caption.copyWith(color: AppColors.textSecondary);

    final visitSummary = HospitalLinkRow(
      label: l10n.hospital_visitSummary,
      onTap: () => openVisitSummary(context),
    );
    final before = [
      if (!korean)
        HospitalCityPicker(state: state, onSelected: viewModel.selectRegion),
      if (mapUnavailable) HospitalNotice(title: l10n.hospital_mapUnavailable),
      if (!everyHospital) HospitalNeedNotice(state),
      if (korean && state.locationPending)
        HospitalLocationNotice(state)
      else if (korean && state.position == null && state.region == null)
        _askForLocation(l10n, viewModel),
      if (emergency) visitSummary,
      if (everyHospital && results.isEmpty && !state.nearby)
        HospitalNotice(
          title: state.directory.hospitals.isEmpty
              ? l10n.hospital_listEmpty
              : l10n.hospital_regionEmpty,
        ),
      if (noneNearby)
        HospitalNotice(
          title: l10n.hospital_nearbyEmptyTitle,
          body: l10n.hospital_nearbyEmptyBody,
        ),
    ];
    final after = [
      if (!everyHospital)
        PerchButton.secondary(
          label: l10n.hospital_showAll,
          onPressed: () => viewModel.showNeed(null),
        ),
      if (state.nearby)
        HospitalNotice(
          title: everyHospital ? null : l10n.hospital_regionTitle,
          body: hidden > 0 ? l10n.hospital_unlocated(hidden) : null,
          child: HospitalRegionChips(
            state: state,
            onSelected: viewModel.selectRegion,
          ),
        ),
      if (korean) ...[
        if (state.position != null)
          Text(l10n.hospital_distanceNote, style: caption),
        HospitalSources(state.directory.attributions),
      ],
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
        key: ValueKey((state.area, state.nearby, state.region, state.need)),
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
              (i == 0 || i == confirmed || results[i - 1].meters != null);
          final startsCallFirst = i == confirmed;
          if (!startsUnlocated && !startsCallFirst) return card;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [
              if (startsCallFirst)
                HospitalCallFirstHeader(
                  state.need!,
                  count: callFirst,
                  elsewhere: elsewhere,
                ),
              if (startsUnlocated)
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

  /// 가까운 병원부터 보자고 권한다.
  Widget _askForLocation(
    AppLocalizations l10n,
    HospitalSearchViewModel viewModel,
  ) {
    final useLocation = PerchButton(
      label: l10n.hospital_locationUse,
      size: PerchButtonSize.medium,
      onPressed: viewModel.showNearby,
    );
    return HospitalNotice(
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

