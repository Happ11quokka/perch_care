import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../l10n/app_localizations.dart';
import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/hospital/hospital_map_view_model.dart';
import '../../view_models/hospital/hospital_search_view_model.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/perch/perch.dart';
import 'hospital_card.dart';
import 'hospital_map_canvas.dart';
import 'hospital_parts.dart';
import 'hospital_text.dart';

/// 병원 지도 (Figma M1, M1e). 목록과 같은 [HospitalSearchState]를 쓴다.
///
/// 핀을 누르면 아래에 요약이 나온다. 고르지 않았을 때는 지도에 없는 것을 알리고 목록으로
/// 잇는다. 지도 속은 화면 읽기로 고를 수 없어서 목록으로 안내한다.
class HospitalMapView extends ConsumerStatefulWidget {
  const HospitalMapView(this.state, this.status, {super.key});

  final HospitalSearchState state;
  final HospitalMapStatus status;

  @override
  ConsumerState<HospitalMapView> createState() => _HospitalMapViewState();
}

class _HospitalMapViewState extends ConsumerState<HospitalMapView> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = widget.state;
    final pins = state.pins;
    // 조건을 바꿔 지도에서 빠진 병원의 요약은 남기지 않는다.
    final selected = pins.any((p) => p.id == _selectedId)
        ? state.shown.results
            .firstWhere((r) => r.hospital.id == _selectedId)
            .hospital
        : null;

    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Semantics(
              container: true,
              label: l10n.hospital_mapReader,
              child: ExcludeSemantics(
                child: widget.status == HospitalMapStatus.opening
                    ? AppLoading.fullPage()
                    : ref.watch(hospitalMapCanvasProvider)(
                        pins: pins,
                        selectedId: selected?.id,
                        here: state.here,
                        area: state.mapArea,
                        areaKey: (
                          state.need,
                          state.region,
                          state.nearby ? state.position : null,
                        ),
                        onSelected: (id) => setState(() => _selectedId = id),
                        onLoaded: ref
                            .read(hospitalMapViewModelProvider.notifier)
                            .loaded,
                      ),
              ),
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: constraints.maxHeight / 2),
            child: DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: AppRadius.sheet,
              ),
              child: SingleChildScrollView(
                // 다른 병원을 고르면 맨 위부터 보여 준다.
                key: ValueKey(selected?.id),
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.md + MediaQuery.paddingOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (selected != null)
                      Semantics(
                        liveRegion: true,
                        child: HospitalCard(
                          selected,
                          distance: l10n.hospitalDistance(state, selected),
                          emergency: state.emergencyOnly,
                          onMap: true,
                        ),
                      ),
                    _Legend({for (final pin in pins) pin.kind}),
                    // 핀을 골라 전화하려는 때에도 보여야 한다. 확인된 곳이 없다는 안내가 보일 때는 거기에 있다.
                    if (state.emergencyOnly &&
                        (selected != null || state.shown.confirmed > 0))
                      HospitalNotice(body: l10n.emergency_callBefore),
                    if (selected == null) ..._notices(l10n, pins.length),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      child: HospitalSources(state.directory.attributions),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _notices(AppLocalizations l10n, int onMap) {
    final state = widget.state;
    final (:results, :confirmed, :elsewhere) = state.shown;
    final unplaced = state.shownWithoutPlace;
    return [
      if (widget.status == HospitalMapStatus.slow)
        HospitalNotice(title: l10n.hospital_mapSlow),
      if (state.locationPending) HospitalLocationNotice(state),
      if (state.need case final need? when !state.emergencyOnly || confirmed == 0) ...[
        HospitalNeedNotice(state),
        if (results.length > confirmed)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: HospitalCallFirstHeader(
              need,
              count: results.length - confirmed,
              elsewhere: elsewhere,
            ),
          ),
      ] else if (state.nearby &&
          onMap == 0 &&
          // 확인된 야간 병원의 위치를 모를 뿐인데 없다고 말하지 않는다.
          !(state.emergencyOnly && unplaced > 0))
        HospitalNotice(
          title: l10n.hospital_nearbyEmptyTitle,
          body: l10n.hospital_nearbyEmptyBody,
        )
      else if (results.isEmpty)
        HospitalNotice(
          title: state.directory.hospitals.isEmpty
              ? l10n.hospital_listEmpty
              : l10n.hospital_regionEmpty,
        ),
      HospitalNotice(
        body: unplaced > 0 ? l10n.hospital_mapUnlocated(unplaced) : null,
        child: PerchButton.secondary(
          label: l10n.hospital_mapShowList,
          size: PerchButtonSize.small,
          onPressed: ref.read(hospitalMapViewModelProvider.notifier).close,
        ),
      ),
    ];
  }
}

/// 핀의 뜻과, 지도를 누가 주고 무엇이 전달되는지. 지도를 보는 동안 늘 있다.
class _Legend extends StatelessWidget {
  const _Legend(this.kinds);

  /// 지금 지도에 있는 핀의 종류.
  final Set<HospitalPinKind> kinds;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = PerchText.caption.copyWith(color: AppColors.textSecondary);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          Wrap(
            spacing: AppSpacing.lg,
            runSpacing: AppSpacing.xs,
            children: [
              for (final kind in HospitalPinKind.values)
                if (kinds.contains(kind))
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: AppSpacing.xs,
                    children: [
                      SvgPicture.asset(
                        kind.asset(selected: false),
                        height: 20,
                        excludeFromSemantics: true,
                      ),
                      Flexible(
                        child: Text(
                          switch (kind) {
                            HospitalPinKind.confirmed =>
                              l10n.hospital_mapPinConfirmed,
                            HospitalPinKind.needsCheck =>
                              l10n.hospital_mapPinCheck,
                            HospitalPinKind.callFirst =>
                              l10n.hospital_mapPinCall,
                          },
                          style: style,
                        ),
                      ),
                    ],
                  ),
            ],
          ),
          Text(l10n.hospital_mapFromNaver, style: style),
        ],
      ),
    );
  }
}
