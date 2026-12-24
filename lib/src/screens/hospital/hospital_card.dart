import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/hospital.dart';
import '../../providers/today_provider.dart';
import '../../router/hospital_navigation.dart';
import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';
import '../../widgets/pressable_scale.dart';
import 'hospital_actions.dart';
import 'hospital_text.dart';

/// 목록이나 지도 아래의 병원 하나 (Figma "HospitalCard"). 누르면 상세를 연다.
class HospitalCard extends ConsumerWidget {
  const HospitalCard(
    this.hospital, {
    super.key,
    this.distance,
    this.emergency = false,
    this.onMap = false,
  });

  final Hospital hospital;

  /// 내 위치를 모르면 null.
  final String? distance;

  /// 급해서 찾는 중이다. 병원이 문을 연 것만으로 "진료 중"이라고 하지 않는다.
  final bool emergency;

  /// 지도에서 고른 병원이다. 화면에 하나뿐이라 전화를 주 버튼으로 보여 준다.
  final bool onMap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(clockProvider)();
    final status = hospital.birdStatusAt(now);
    // 쉬는 중이어도 전화와 길찾기는 쓸 수 있어 글씨는 흐리게 하지 않는다.
    final closed = status.state == HospitalOpenState.closed;
    final quiet = PerchText.bodyS.copyWith(color: AppColors.textSecondary);
    final night = l10n.hospitalNightCare(hospital, now);
    final visit = l10n.hospitalVisit(hospital, now);

    return Semantics(
      container: true,
      button: true,
      child: PressableScale(
        onTap: () => openHospitalDetail(context, hospital.id),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: closed ? AppColors.surfaceSunken : AppColors.surfaceCard,
            borderRadius: AppRadius.radiusLg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.xs,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                spacing: AppSpacing.md,
                children: [
                  Expanded(
                    child: Text(
                      hospital.name,
                      locale: hospital.textLocale,
                      style: PerchText.titleS.copyWith(
                        color: closed
                            ? AppColors.textSecondary
                            : AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (distance case final distance?)
                    Text(
                      distance,
                      style: PerchText.label
                          .copyWith(color: AppColors.textSecondary),
                    ),
                ],
              ),
              Text(
                emergency
                    ? l10n.hospitalEmergencyStatus(status, now)
                    : l10n.hospitalStatus(status, now),
                style: status.state == HospitalOpenState.open
                    ? quiet.copyWith(color: AppColors.textPrimary)
                    : quiet,
              ),
              if (!hospital.confirmed) Text(l10n.hospital_pending, style: quiet),
              if (l10n.hospitalOutdated(hospital, now) case final outdated?)
                Text(outdated, style: quiet),
              if (night != null) Text(night, style: quiet),
              if (visit != null) Text(visit, style: quiet),
              if (hospital.phoneConsultAt(now) == true)
                Text(l10n.hospital_consultYes, style: quiet),
              if (hospital.phone == null)
                Text(l10n.hospital_noPhone, style: quiet)
              else if (!hospital.phoneConfirmed)
                Text(l10n.hospital_phoneUnconfirmed, style: quiet),
              const SizedBox(height: AppSpacing.xs),
              PerchEqualRow(
                children: [
                  if (hospital.phone != null)
                    _CardAction(
                      icon: PerchIconData.phone,
                      label: l10n.hospital_call,
                      onSunken: closed,
                      primary: onMap,
                      onTap: () => callHospital(context, ref, hospital),
                    ),
                  _CardAction(
                    icon: PerchIconData.directions,
                    label: l10n.hospitalMapAction(hospital),
                    onSunken: closed,
                    onTap: () => showHospitalDirections(context, ref, hospital),
                  ),
                  if (hospital.area == HospitalArea.chinese)
                    _CardAction(
                      icon: PerchIconData.copy,
                      label: l10n.hospital_copyAddress,
                      onSunken: closed,
                      onTap: () => copyHospitalAddress(context, hospital),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardAction extends StatelessWidget {
  const _CardAction({
    required this.icon,
    required this.label,
    required this.onSunken,
    this.primary = false,
    required this.onTap,
  });

  final PerchIconData icon;
  final String label;
  final bool onSunken;
  final bool primary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = primary ? AppColors.onBrandPrimary : AppColors.textPrimary;
    return Semantics(
      container: true,
      button: true,
      child: PressableScale(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: onSunken ? AppColors.surfacePage : AppColors.surfaceSunken,
            gradient: primary ? AppColors.brandGradient : null,
            borderRadius: AppRadius.radiusMd,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: AppSpacing.xs,
            children: [
              PerchIcon(icon, color: color),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: PerchText.label.copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
