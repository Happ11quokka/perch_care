import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/app_feature.dart';
import '../../models/shelter.dart';
import '../../router/routes/shelter_routes.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/feature_switch/feature_switch_view_model.dart';
import '../../view_models/shelter/shelters_view_model.dart';
import '../../widgets/perch/perch.dart';
import 'shelter_step_layout.dart';

/// 프로필의 "내 기기" 묶음 (Figma P1 "DeviceRow"). 쉼터 스위치가 꺼지면 통째로 숨는다.
///
/// 보일 때만 위쪽에 묶음 사이 간격을 둔다. 좌우 여백은 프로필 화면이 준다.
class MySheltersSection extends ConsumerWidget {
  const MySheltersSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(featureEnabledProvider(AppFeature.shelter))) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    // 못 읽었으면 "연결하기"를 보이지 않는다. 이미 있는 기기를 없다고 하지 않으려는 것이다.
    final shelters = ref.watch(sheltersViewModelProvider).valueOrNull;
    if (shelters == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.sm,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.shelter_myDevices,
              style: PerchText.label.copyWith(color: AppColors.textSecondary),
            ),
          ),
          if (shelters.isEmpty)
            _DeviceRow(
              icon: PerchIconData.plus,
              title: l10n.shelter_addDevice,
              onTap: () => context.pushNamed(ShelterRouteNames.intro),
            ),
          for (final shelter in shelters)
            _DeviceRow(
              icon: PerchIconData.shelter,
              title: l10n.shelter_nameWithCode(shelter.code),
              subtitle: _status(l10n, shelter),
              attention:
                  shelter.petIds.isNotEmpty &&
                  (!shelter.connected || shelter.lowBattery),
              onTap: () => shelter.petIds.isEmpty
                  ? context.pushNamed(ShelterRouteNames.connect)
                  : context.pushNamed(
                      ShelterRouteNames.device,
                      pathParameters: {'shelterId': shelter.id},
                    ),
            ),
        ],
      ),
    );
  }
}

String _status(AppLocalizations l10n, Shelter shelter) {
  if (shelter.petIds.isEmpty) return l10n.shelter_setupUnfinished;
  if (!shelter.connected) return l10n.shelter_connectionLost;
  final battery = shelter.batteryPercent;
  if (battery == null) return l10n.shelter_connected;
  return shelter.lowBattery
      ? l10n.shelter_batteryLow(battery)
      : '${l10n.shelter_connected} · ${l10n.shelter_battery(battery)}';
}

class _DeviceRow extends StatelessWidget {
  const _DeviceRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.attention = false,
    required this.onTap,
  });

  final PerchIconData icon;
  final String title;
  final String? subtitle;

  /// 충전하거나 다시 연결해야 해서 주의 색 점을 붙인다.
  final bool attention;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => PerchCard(
    onTap: onTap,
    child: Row(
      spacing: AppSpacing.md,
      children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.surfaceSunken,
          ),
          child: PerchIcon(icon),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: PerchText.body.copyWith(color: AppColors.textPrimary),
              ),
              if (subtitle case final subtitle?)
                Row(
                  spacing: 6,
                  children: [
                    if (attention)
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.statusCaution,
                        ),
                        child: SizedBox.square(dimension: 6),
                      ),
                    Expanded(child: ShelterStepNote(subtitle)),
                  ],
                ),
            ],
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
