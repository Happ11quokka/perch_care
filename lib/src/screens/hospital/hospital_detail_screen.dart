import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/hospital.dart';
import '../../providers/today_provider.dart';
import '../../router/navigation_extensions.dart';
import '../../router/app_tab.dart';
import '../../router/route_names.dart';
import '../../router/visit_summary_navigation.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/auth/session_view_model.dart';
import '../../view_models/hospital/hospital_search_view_model.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/perch/perch.dart';
import 'hospital_actions.dart';
import 'hospital_parts.dart';
import 'hospital_report_sheet.dart';
import 'hospital_text.dart';

/// 병원 정보 (Figma M3). `openHospitalDetail`로 연다.
class HospitalDetailScreen extends ConsumerWidget {
  const HospitalDetailScreen({super.key, required this.hospitalId});

  final String hospitalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final search = ref.watch(hospitalSearchViewModelProvider);

    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _Header(),
            Expanded(
              child: search.when(
                skipLoadingOnReload: true,
                loading: AppLoading.fullPage,
                error: (_, _) => const HospitalLoadFailed(),
                data: (state) {
                  final hospital = state.directory.hospitals
                      .where((h) => h.id == hospitalId)
                      .firstOrNull;
                  return hospital == null
                      ? HospitalMessage(l10n.hospital_detailMissing)
                      : _Detail(hospital, state);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(
        children: [
          const SizedBox(width: AppSpacing.lg),
          IconButton(
            tooltip: l10n.a11y_goBack,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            onPressed: () => context.popOrGo(AppTab.angbaksa.path),
            icon: const PerchIcon(PerchIconData.back),
          ),
          Expanded(
            child: PerchBarTitle(l10n.hospital_detailTitle, textAlign: TextAlign.center),
          ),
          const SizedBox(width: 48 + AppSpacing.lg),
        ],
      ),
    );
  }
}

final _labelStyle = PerchText.label.copyWith(color: AppColors.textSecondary);
final _bodyStyle = PerchText.body.copyWith(color: AppColors.textPrimary);
final _smallStyle = PerchText.bodyS.copyWith(color: AppColors.textPrimary);
final _quietStyle = PerchText.bodyS.copyWith(color: AppColors.textSecondary);

class _Detail extends ConsumerWidget {
  const _Detail(this.hospital, this.state);

  final Hospital hospital;
  final HospitalSearchState state;

  bool get _korean => hospital.area == HospitalArea.korea;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    const gap = SizedBox(height: 14);
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xl + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        _summary(context, ref, l10n),
        gap,
        _facts(context, ref, l10n),
        gap,
        // 한국어를 못 읽는 사용자가 택시 기사에게 보여 준다.
        if (l10n.localeName != 'ko' && _korean) ...[
          HospitalLinkRow(
            label: l10n.hospital_showDriver,
            onTap: () => _showToDriver(context, l10n),
          ),
          gap,
        ],
        HospitalLinkRow(
          label: l10n.hospital_visitSummary,
          onTap: () => openVisitSummary(context),
        ),
        gap,
        HospitalLinkRow(
          label: l10n.hospital_report,
          // 신고는 로그인해야 받는다.
          onTap: () => ref.read(sessionViewModelProvider)
              ? context.pushNamed(RouteNames.login)
              : showHospitalReportSheet(context, hospital),
        ),
        const SizedBox(height: AppSpacing.xxl),
        HospitalListAge(state),
        if (_korean) ...[
          const SizedBox(height: AppSpacing.lg),
          HospitalSources(state.directory.attributions),
        ],
      ],
    );
  }

  Widget _summary(BuildContext context, WidgetRef ref, AppLocalizations l10n) {
    final distance = l10n.hospitalDistance(state, hospital);
    final region = hospital.region;
    final now = ref.watch(clockProvider)();
    final outdated = l10n.hospitalOutdated(hospital, now);
    final night = l10n.hospitalNightCare(hospital, now) ??
        l10n.hospital_nightUnknown;
    final verifiedOn = hospital.verifiedOn;
    final hasPhone = hospital.phone != null;
    return PerchCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          Text(
            hospital.name,
            locale: hospital.textLocale,
            style: PerchText.titleM.copyWith(color: AppColors.textPrimary),
          ),
          Text(
            [
              ?distance,
              if (region != null) l10n.hospitalRegionName(region),
              night,
            ].join(' · '),
            style: _quietStyle,
          ),
          if (l10n.hospitalVisit(hospital, now) case final visit?)
            Text(visit, style: _quietStyle),
          if (hospital.phoneConsultAt(now) case final consult?)
            Text(
              consult ? l10n.hospital_consultYes : l10n.hospital_consultNo,
              style: _quietStyle,
            ),
          if (outdated != null) ...[
            Text(
              outdated,
              style: PerchText.label.copyWith(color: AppColors.textPrimary),
            ),
            Text(l10n.hospital_outdatedBody, style: _quietStyle),
          ] else if (hospital.confirmed) ...[
            if (verifiedOn != null)
              Text(
                l10n.hospital_confirmedOn(
                  DateFormat.yMMMd(l10n.localeName).format(verifiedOn),
                ),
                style: _smallStyle,
              ),
          ] else ...[
            Text(
              l10n.hospital_pending,
              style: PerchText.label.copyWith(color: AppColors.textPrimary),
            ),
            Text(l10n.hospital_pendingBody, style: _quietStyle),
          ],
          if (!hasPhone) Text(l10n.hospital_noPhoneBody, style: _quietStyle),
          PerchEqualRow(
            children: [
              if (hasPhone)
                PerchButton(
                  label: l10n.hospital_callAction,
                  size: PerchButtonSize.medium,
                  onPressed: () => callHospital(context, ref, hospital),
                ),
              PerchButton.secondary(
                label: l10n.hospitalMapAction(hospital),
                size: PerchButtonSize.medium,
                onPressed: () => showHospitalDirections(context, ref, hospital),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _facts(BuildContext context, WidgetRef ref, AppLocalizations l10n) {
    final now = ref.watch(clockProvider)();
    final status = hospital.status.at(now);
    final today = status.today;
    final breaks = today == null ? null : l10n.hospitalBreaks(today);
    final address = hospital.address;
    final phone = hospital.phone;
    final outdated = hospital.confirmationOutdatedAt(now);

    return PerchCard(
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Text(
            _korean ? l10n.hospital_todayHours : l10n.hospital_todayHoursLocal,
            style: _labelStyle,
          ),
          Text(
            l10n.hospitalStatus(hospital.birdStatusAt(now), now),
            style: _bodyStyle,
          ),
          if (today != null)
            Text(
              [l10n.hospitalHours(today), ?breaks].join('\n'),
              style: _smallStyle,
            ),
          if (status.isHoliday)
            Text(
              _korean ? l10n.hospital_holiday : l10n.hospital_holidayLocal,
              style: _quietStyle,
            ),
          if (today != null)
            Text(
              outdated
                  ? l10n.hospital_hoursOutdated
                  : status.birdHours
                  ? l10n.hospital_hoursBird
                  : l10n.hospital_hoursHospitalOnly,
              style: _quietStyle,
            )
          else
            Text(l10n.hospital_hoursUnknownBody, style: _quietStyle),
          if (hospital.hoursText case final text?)
            Text(text, locale: hospital.textLocale, style: _quietStyle),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColors.surfaceDivider,
          ),
          Row(
            children: [
              Expanded(child: Text(l10n.hospital_address, style: _labelStyle)),
              TextButton(
                onPressed: () => copyHospitalAddress(context, hospital),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  minimumSize: const Size(44, 44),
                  textStyle: PerchText.label,
                ),
                child: Text(l10n.hospital_copy),
              ),
            ],
          ),
          if (address != null)
            Text(address, locale: hospital.textLocale, style: _smallStyle),
          if (!hospital.addressComplete)
            Text(
              address == null
                  ? l10n.hospital_addressUnknown
                  : l10n.hospital_addressPartial,
              style: _quietStyle,
            ),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColors.surfaceDivider,
          ),
          Text(l10n.hospital_phone, style: _labelStyle),
          if (phone == null)
            Text(l10n.hospital_noPhone, style: _smallStyle)
          else ...[
            Text(phone, style: _smallStyle),
            if (hospital.phoneConfirmed && outdated)
              Text(l10n.hospital_phoneOutdated, style: _quietStyle),
            if (!hospital.phoneConfirmed)
              Text(
                '${l10n.hospital_phoneUnconfirmed}. '
                '${l10n.hospital_phoneUnconfirmedBody}',
                style: _quietStyle,
              ),
          ],
        ],
      ),
    );
  }

  void _showToDriver(BuildContext context, AppLocalizations l10n) {
    showPerchBottomSheet<void>(
      context,
      builder: (sheet) => PerchBottomSheet(
        actions: [
          PerchButton.secondary(
            label: l10n.common_close,
            onPressed: () => Navigator.pop(sheet),
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.lg,
          children: [
            Text(l10n.hospital_showDriverBody, style: _quietStyle),
            Text(
              hospital.name,
              locale: hospital.textLocale,
              style: PerchText.titleL.copyWith(color: AppColors.textPrimary),
            ),
            if (hospital.address case final address?)
              Text(
                address,
                locale: hospital.textLocale,
                style: PerchText.titleM.copyWith(color: AppColors.textPrimary),
              ),
            if (!hospital.addressComplete)
              Text(
                hospital.address == null
                    ? l10n.hospital_addressUnknown
                    : l10n.hospital_addressPartial,
                style: _quietStyle,
              ),
            if (hospital.phone case final phone?)
              Text(
                phone,
                style: PerchText.titleS.copyWith(color: AppColors.textPrimary),
              ),
          ],
        ),
      ),
    );
  }
}
