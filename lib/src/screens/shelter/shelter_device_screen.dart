import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/shelter.dart';
import '../../models/shelter_reading.dart';
import '../../providers/pet_providers.dart';
import '../../providers/service_providers.dart';
import '../../router/app_tab.dart';
import '../../router/navigation_extensions.dart';
import '../../router/routes/shelter_routes.dart';
import '../../services/shelter/virtual_shelter.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/shelter/shelter_readings_view_model.dart';
import '../../view_models/shelter/shelters_view_model.dart';
import '../../widgets/perch/perch.dart';
import 'shelter_step_layout.dart';
import 'virtual_shelter_panel.dart';

/// 쉼터 하나의 상태와 설정 (Figma D10).
class ShelterDeviceScreen extends ConsumerStatefulWidget {
  const ShelterDeviceScreen({super.key, required this.shelterId});

  final String shelterId;

  @override
  ConsumerState<ShelterDeviceScreen> createState() =>
      _ShelterDeviceScreenState();
}

class _ShelterDeviceScreenState extends ConsumerState<ShelterDeviceScreen> {
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // 배터리와 연결 상태는 받아 둔 뒤에 바뀌었을 수 있다.
    Future.microtask(_refresh);
  }

  void _refresh() {
    if (!mounted) return;
    ref.invalidate(sheltersViewModelProvider);
    ref.invalidate(shelterQuestionsProvider);
    ref.invalidate(shelterReadingsProvider);
  }

  List<ShelterQuestion> get _questions => [
    for (final question
        in ref.watch(shelterQuestionsProvider).valueOrNull ??
            const <ShelterQuestion>[])
      if (question.shelterId == widget.shelterId) question,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shelters = ref.watch(sheltersViewModelProvider);
    final shelter = shelters.valueOrNull
        ?.where((shelter) => shelter.id == widget.shelterId)
        .firstOrNull;
    final link = ref.watch(shelterLinkProvider);

    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      body: SafeArea(
        child: Column(
          children: [
            ShelterHeader(
              title: l10n.shelter_name,
              onBack: () => context.popOrGo(AppTab.profile.path),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  if (shelter != null)
                    for (final child in [
                      _StatusCard(shelter: shelter),
                      _settings(shelter, _questions),
                      _Fold(
                        title: l10n.shelter_carryTitle,
                        children: [_FoldText(l10n.shelter_carryBody)],
                      ),
                      _Fold(
                        title: l10n.shelter_info,
                        children: [
                          _Info(l10n.shelter_infoSerial, shelter.serial),
                          _Info(
                            l10n.shelter_infoFirmware,
                            shelter.firmware ?? l10n.shelter_infoUnknown,
                          ),
                        ],
                      ),
                      if (shelter.isVirtual && link is VirtualShelter)
                        VirtualShelterPanel(device: link, onSent: _refresh),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: child,
                      )
                  else if (shelters.isLoading)
                    const Center(child: SearchingDots())
                  else if (shelters.hasError)
                    PerchButton.secondary(
                      label: l10n.hc_retry,
                      onPressed: _refresh,
                    )
                  else
                    ShelterStepNote(
                      l10n.shelter_notRegistered,
                      align: TextAlign.center,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _settings(Shelter shelter, List<ShelterQuestion> questions) {
    final l10n = AppLocalizations.of(context);
    final names = {
      for (final pet in ref.watch(petListViewModelProvider).valueOrNull ?? [])
        pet.id: pet.name,
    };
    final id = {'shelterId': shelter.id};
    void open(String route) =>
        context.pushNamed(route, pathParameters: id, extra: shelter);

    return ShelterRows(
      children: [
        ShelterRow(
          title: l10n.shelter_readings,
          value: questions.isEmpty
              ? null
              : l10n.shelter_readingsWaiting(questions.length),
          onTap: () => open(ShelterRouteNames.readings),
        ),
        ShelterRow(
          title: l10n.shelter_whichBirds,
          value: [for (final id in shelter.petIds) ?names[id]].join(' · '),
          onTap: () => open(ShelterRouteNames.birds),
        ),
        ShelterRow(
          title: l10n.shelter_zeroAgain,
          onTap: () => open(ShelterRouteNames.zero),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Row(
            spacing: AppSpacing.sm,
            children: [
              Expanded(
                child: ExcludeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.shelter_alerts,
                        style: PerchText.body.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                      ShelterStepNote(l10n.shelter_alertsBody),
                    ],
                  ),
                ),
              ),
              PerchToggle(
                value: shelter.alertsEnabled,
                semanticLabel:
                    '${l10n.shelter_alerts}, ${l10n.shelter_alertsBody}',
                onChanged: _saving
                    ? null
                    : (on) => _save(
                        () => ref
                            .read(sheltersViewModelProvider.notifier)
                            .setAlerts(shelter.id, on),
                      ),
              ),
            ],
          ),
        ),
        ShelterRow(
          title: l10n.shelter_unlink,
          danger: true,
          onTap: _saving ? null : () => _unlink(shelter, questions),
        ),
      ],
    );
  }

  /// 서버가 받았으면 true.
  Future<bool> _save(Future<void> Function() save) async {
    setState(() => _saving = true);
    try {
      await save();
      return true;
    } catch (_) {
      if (mounted) {
        PerchToast.show(
          context,
          AppLocalizations.of(context).shelter_changeFailed,
          duration: AppDurations.snackBarDisplay,
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _unlink(Shelter shelter, List<ShelterQuestion> questions) async {
    final l10n = AppLocalizations.of(context);
    final waiting = questions.fold(0, (n, q) => n + q.readings.length);
    final confirmed = await showPerchConfirmDialog(
      context,
      title: l10n.shelter_unlinkTitle,
      message: [
        l10n.shelter_unlinkBody,
        if (waiting > 0) l10n.shelter_unlinkWaiting(waiting),
      ].join('\n'),
      confirmLabel: l10n.shelter_unlinkAction,
    );
    if (!confirmed || !mounted) return;
    final done = await _save(
      () => ref.read(sheltersViewModelProvider.notifier).unlink(shelter.id),
    );
    if (!done || !mounted) return;
    PerchToast.show(context, l10n.shelter_unlinked);
    context.popOrGo(AppTab.profile.path);
  }
}

/// 그림, 이름, 지금 상태. 충전하거나 다시 연결해야 하면 무엇을 할지도 적는다.
class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.shelter});

  final Shelter shelter;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lastSeen = shelter.lastSeenAt;
    final status = [
      shelterStatusText(l10n, shelter),
      if (!shelter.connected && lastSeen != null)
        l10n.shelter_lastSeen(
          DateFormat.MMMd(l10n.localeName).add_jm().format(lastSeen),
        ),
      l10n.shelter_todayCount(shelter.todayCount),
    ].join(' · ');
    return PerchCard(
      child: Column(
        spacing: AppSpacing.sm,
        children: [
          ShelterImage.full.build(width: 120),
          Text(
            l10n.shelter_nameWithCode(shelter.code),
            textAlign: TextAlign.center,
            style: PerchText.titleS.copyWith(color: AppColors.textPrimary),
          ),
          Text.rich(
            TextSpan(
              children: [
                if (shelter.needsAttention)
                  const WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Padding(
                      padding: EdgeInsetsDirectional.only(end: 6),
                      child: ShelterAttentionDot(),
                    ),
                  ),
                TextSpan(text: status),
              ],
            ),
            textAlign: TextAlign.center,
            style: PerchText.caption.copyWith(color: AppColors.textSecondary),
          ),
          if (shelter.needsAttention)
            Text(
              shelter.connected
                  ? l10n.shelter_chargeSoon
                  : l10n.shelter_reconnectHelp,
              textAlign: TextAlign.center,
              style: PerchText.bodyS.copyWith(color: AppColors.textPrimary),
            ),
        ],
      ),
    );
  }
}

/// 누르면 펼쳐지는 카드.
class _Fold extends StatefulWidget {
  const _Fold({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  State<_Fold> createState() => _FoldState();
}

class _FoldState extends State<_Fold> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final duration = AppDurations.of(context, AppDurations.quick);
    return PerchCard(
      padding: EdgeInsets.zero,
      child: Material(
        type: MaterialType.transparency,
        child: ExpansionTile(
          onExpansionChanged: (open) => setState(() => _open = open),
          expansionAnimationStyle: AnimationStyle(duration: duration),
          shape: const Border(),
          collapsedShape: const Border(),
          tilePadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          childrenPadding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          title: Text(
            widget.title,
            style: PerchText.button.copyWith(color: AppColors.textPrimary),
          ),
          trailing: AnimatedRotation(
            turns: _open ? 0.5 : 0,
            duration: duration,
            child: const PerchIcon(
              PerchIconData.chevronDown,
              color: AppColors.textSecondary,
            ),
          ),
          children: widget.children,
        ),
      ),
    );
  }
}

class _FoldText extends StatelessWidget {
  const _FoldText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: PerchText.bodyS.copyWith(color: AppColors.textSecondary),
  );
}

class _Info extends StatelessWidget {
  const _Info(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
    child: MergeSemantics(
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: AppSpacing.md,
        children: [
          _FoldText(label),
          Text(
            value,
            style: PerchText.bodyS.copyWith(color: AppColors.textPrimary),
          ),
        ],
      ),
    ),
  );
}
