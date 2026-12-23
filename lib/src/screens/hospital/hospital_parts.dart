import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/hospital.dart';
import '../../router/route_names.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/auth/session_view_model.dart';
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
        chip(null, state.countIn(null)),
        for (final (:region, :count) in state.regions) chip(region, count),
      ],
    );
  }
}

/// 목록을 언제 받았는지. 휴대폰에 있던 목록이면 그렇다고 밝힌다.
class HospitalListAge extends StatelessWidget {
  const HospitalListAge(this.state, {super.key});

  final HospitalSearchState state;

  @override
  Widget build(BuildContext context) {
    final text = AppLocalizations.of(context).hospitalListAge(state);
    if (text == null) return const SizedBox.shrink();
    final outdated = state.freshness == HospitalListFreshness.outdated;
    return Semantics(
      liveRegion: outdated,
      child: Text(
        text,
        style: PerchText.caption.copyWith(
          color: outdated ? AppColors.textPrimary : AppColors.textSecondary,
        ),
      ),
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
  const HospitalMessage(this.text, {super.key, this.action, this.onRetry});

  final String text;

  /// [onRetry] 버튼의 이름. 없으면 '다시 시도'다.
  final String? action;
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
                  label: action ?? AppLocalizations.of(context).hc_retry,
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

/// 목록을 받지 못했고 휴대폰에도 없을 때. 로그인이 풀려서면 로그인을 안내한다.
class HospitalLoadFailed extends ConsumerWidget {
  const HospitalLoadFailed({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return ref.watch(sessionViewModelProvider)
        ? HospitalMessage(
            l10n.login_sessionExpired,
            action: l10n.login_button,
            onRetry: () => context.goNamed(RouteNames.login),
          )
        : HospitalMessage(
            l10n.hospital_loadFailed,
            onRetry: () => ref.invalidate(hospitalSearchViewModelProvider),
          );
  }
}

/// 다른 화면이나 시트를 여는 한 줄.
class HospitalLinkRow extends StatelessWidget {
  const HospitalLinkRow({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PerchCard(
      padding: const EdgeInsets.all(18),
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: PerchText.label.copyWith(color: AppColors.textPrimary),
            ),
          ),
          const PerchIcon(
            PerchIconData.chevronRight,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}
