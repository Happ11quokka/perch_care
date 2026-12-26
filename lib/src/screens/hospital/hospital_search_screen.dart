import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/hospital.dart';
import '../../router/app_tab.dart';
import '../../router/navigation_extensions.dart';
import '../../router/visit_summary_navigation.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/large_text.dart';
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
                    _FilterRow(state),
                    if (onMap || !usesTightText(context))
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.xs,
                          AppSpacing.lg,
                          AppSpacing.sm,
                        ),
                        child: _CountRow(state, onMap: onMap),
                      )
                    else
                      const SizedBox(height: AppSpacing.sm),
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

/// 옆으로 넘기는 필터 한 줄. 켠 필터는 앞으로 와서 화면 밖에 숨지 않는다. 글자가 크면 여러
/// 줄로 모두 보여 준다.
class _FilterRow extends ConsumerStatefulWidget {
  const _FilterRow(this.state);

  final HospitalSearchState state;

  @override
  ConsumerState<_FilterRow> createState() => _FilterRowState();
}

class _FilterRowState extends ConsumerState<_FilterRow> {
  final _scroll = ScrollController();

  /// 오른쪽 화면 밖에 필터가 더 있는지.
  bool _more = false;

  bool _measured(ScrollMetrics metrics) {
    final more = metrics.extentAfter > 0;
    if (more != _more) setState(() => _more = more);
    return false;
  }

  @override
  void didUpdateWidget(_FilterRow old) {
    super.didUpdateWidget(old);
    final HospitalSearchState(:need, :nearby, :region) = widget.state;
    final before = old.state;
    if ((need, nearby, region) == (before.need, before.nearby, before.region)) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final duration = AppDurations.of(context, AppDurations.quick);
      duration == Duration.zero
          ? _scroll.jumpTo(0)
          : _scroll.animateTo(0, duration: duration, curve: AppCurves.enter);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = widget.state;
    final viewModel = ref.read(hospitalSearchViewModelProvider.notifier);
    Widget chip(Object key, String label, bool selected, VoidCallback onTap) =>
        PerchChip(
          key: ValueKey(key),
          label: label,
          selected: selected,
          onSheet: true,
          onTap: onTap,
        );
    final filters = [
      for (final need in HospitalNeed.values)
        (
          on: state.need == need,
          chip: chip(
            need,
            l10n.hospitalNeed(need),
            state.need == need,
            () => viewModel.showNeed(state.need == need ? null : need),
          ),
        ),
      if (state.area == HospitalArea.korea) ...[
        (
          on: state.nearby,
          chip: chip(
            'nearby',
            l10n.hospital_nearMe,
            state.nearby,
            () => findNearbyHospitals(context, ref, state),
          ),
        ),
        (
          // 전국은 병원을 거르지 않아서 켠 필터가 아니다.
          on: !state.nearby && state.region != null,
          chip: chip(
            'region',
            l10n.hospital_regionChip(l10n.hospitalRegionName(state.region)),
            !state.nearby && state.region != null,
            () => pickHospitalRegion(context, ref, state),
          ),
        ),
      ],
    ];

    const padding = EdgeInsets.symmetric(horizontal: AppSpacing.lg);
    if (usesTightText(context)) {
      return Padding(
        padding: padding,
        child: Wrap(
          spacing: AppSpacing.sm,
          children: [for (final filter in filters) filter.chip],
        ),
      );
    }
    final row = SingleChildScrollView(
      controller: _scroll,
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          for (final filter in filters)
            if (filter.on) filter.chip,
          for (final filter in filters)
            if (!filter.on) filter.chip,
        ],
      ),
    );
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (changed) => _measured(changed.metrics),
      child: NotificationListener<ScrollUpdateNotification>(
        onNotification: (moved) => _measured(moved.metrics),
        child: Stack(
          alignment: AlignmentDirectional.centerStart,
          children: [
            row,
            // 칩이 화면 끝에 딱 맞게 끝나도 더 있다는 것을 안다.
            if (_more) const _MoreFilters(key: ValueKey('more-filters')),
          ],
        ),
      ),
    );
  }
}

/// 필터 줄의 오른쪽 끝을 흐리게 해 옆에 더 있다고 알린다.
class _MoreFilters extends StatelessWidget {
  const _MoreFilters({super.key});

  @override
  Widget build(BuildContext context) => PositionedDirectional(
        end: 0,
        top: 0,
        bottom: 0,
        width: 40,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: AlignmentDirectional.centerStart,
                end: AlignmentDirectional.centerEnd,
                colors: [
                  AppColors.surfaceCard.withValues(alpha: 0),
                  AppColors.surfaceCard,
                ],
              ),
            ),
          ),
        ),
      );
}

/// 병원 수와, 목록을 언제 받았는지.
class _CountRow extends StatelessWidget {
  const _CountRow(this.state, {required this.onMap});

  final HospitalSearchState state;
  final bool onMap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (:results, :confirmed, elsewhere: _) = state.shown;
    final count = results.length;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: AppSpacing.md,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            // 전화해 볼 병원까지 그 진료를 하는 곳으로 세지 않는다.
            state.need != null && confirmed > 0
                ? l10n.hospitalNeedCount(state.need!, confirmed)
                : onMap || state.need != null
                ? l10n.hospital_mapCount(count)
                : state.position == null || state.area != HospitalArea.korea
                ? l10n.hospital_sortName(count)
                : l10n.hospital_sortDistance(count),
            style: PerchText.caption.copyWith(color: AppColors.textSecondary),
          ),
        ),
        HospitalListAge(state),
      ],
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

    final cityPicker =
        HospitalCityPicker(state: state, onSelected: viewModel.selectRegion);

    // 급하면 첫 화면에서 바로 전화할 수 있게 병원 앞에는 짧은 안내만 둔다. 도시의 약도는
    // 병원 뒤로 가고, 앞에서는 시트로 고른다.
    final before = [
      // 글자가 크면 필터가 여러 줄이라, 머리에 두면 목록이 보일 자리가 없다.
      if (usesTightText(context)) _CountRow(state, onMap: false),
      if (!korean && !emergency) cityPicker,
      if (mapUnavailable) HospitalNotice(title: l10n.hospital_mapUnavailable),
      if (!everyHospital) HospitalNeedNotice(state),
      if (!korean && emergency)
        HospitalLinkRow(
          label: l10n.hospital_regionChip(
            state.region == null
                ? l10n.hospital_cityAll
                : l10n.hospitalRegionName(state.region),
          ),
          onTap: () => pickHospitalRegion(context, ref, state),
        ),
      if (korean && state.locationPending)
        HospitalLocationNotice(state)
      else if (korean && state.position == null && state.region == null)
        if (emergency)
          HospitalLocationLine(state)
        else
          HospitalNotice(
            title: l10n.hospital_locationTitle,
            body: l10n.hospital_locationReason,
            child: PerchButton(
              label: l10n.hospital_locationUse,
              size: PerchButtonSize.medium,
              onPressed: viewModel.showNearby,
            ),
          ),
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
      if (!korean && emergency) cityPicker,
      if (emergency)
        HospitalLinkRow(
          label: l10n.hospital_visitSummary,
          onTap: () => openVisitSummary(context),
        ),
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
}

