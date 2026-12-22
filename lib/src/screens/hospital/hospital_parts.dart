import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/hospital.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/hospital/hospital_search_view_model.dart';
import '../../widgets/perch/perch.dart';
import 'hospital_actions.dart';
import 'hospital_text.dart';

/// 지역 고르기. 위치를 쓸 수 없을 때도 이것으로 모든 병원을 찾을 수 있다.
class HospitalRegionChips extends StatelessWidget {
  const HospitalRegionChips({
    super.key,
    required this.state,
    required this.onSelected,
  });

  final HospitalSearchState state;
  final ValueChanged<HospitalRegion?> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget chip(HospitalRegion? region, int count) => PerchChip(
          label: l10n.hospital_regionCount(
            l10n.hospitalRegionName(region),
            '$count',
          ),
          selected: !state.nearby && state.region == region,
          onSheet: true,
          onTap: () => onSelected(region),
        );
    return Wrap(
      spacing: AppSpacing.sm,
      children: [
        chip(null, state.directory.hospitals.length),
        for (final (:region, :count) in state.regions) chip(region, count),
      ],
    );
  }
}

/// 자료의 출처와 라이선스. 병원 정보를 보여 주는 화면마다 둔다.
class HospitalSources extends ConsumerWidget {
  const HospitalSources(this.attributions, {super.key});

  final List<HospitalAttribution> attributions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final style = PerchText.caption.copyWith(color: AppColors.textSecondary);
    Widget link(String text, String url) => Semantics(
          link: true,
          child: InkWell(
            onTap: () => openHospitalLink(context, ref, url),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Align(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  text,
                  style: style.copyWith(decoration: TextDecoration.underline),
                ),
              ),
            ),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.hospital_sources,
          style: PerchText.label.copyWith(color: AppColors.textSecondary),
        ),
        for (final source in attributions)
          Wrap(
            spacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                [
                  for (final use in source.usedFor)
                    ?switch (use) {
                      'list' => l10n.hospital_sourceList,
                      'coordinates' => l10n.hospital_sourceCoordinates,
                      'phone' => l10n.hospital_sourcePhone,
                      _ => null,
                    },
                ].join(', '),
                style: style,
              ),
              link(source.name, source.url),
              if (source.licenseUrl case final url?)
                link(source.license, url)
              else
                Text(source.license, style: style),
              if (source.modified)
                Text(l10n.hospital_sourceModified, style: style),
            ],
          ),
      ],
    );
  }
}

/// 불러오지 못했거나 보여 줄 병원이 없을 때.
class HospitalMessage extends StatelessWidget {
  const HospitalMessage(this.text, {super.key, this.onRetry});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.lg,
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: PerchText.body.copyWith(color: AppColors.textPrimary),
            ),
            if (onRetry != null)
              IntrinsicWidth(
                child: PerchButton.secondary(
                  label: AppLocalizations.of(context).hc_retry,
                  size: PerchButtonSize.medium,
                  onPressed: onRetry,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
