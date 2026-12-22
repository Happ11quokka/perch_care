import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../services/shelter/virtual_shelter.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';
import 'shelter_step_layout.dart';

/// 가상 쉼터에 새가 앉은 것처럼 해 보는 시험 도구. 테스트 사용자만 가상 기기가 있다.
///
/// 기기 쪽 동작이라 ViewModel을 거치지 않는다. 실제 연결 방식이 들어오면 지운다.
class VirtualShelterPanel extends StatefulWidget {
  const VirtualShelterPanel({
    super.key,
    required this.device,
    required this.onSent,
  });

  final VirtualShelter device;

  /// 서버가 받았을 수 있으니 화면을 새로 읽는다.
  final VoidCallback onSent;

  @override
  State<VirtualShelterPanel> createState() => _VirtualShelterPanelState();
}

class _VirtualShelterPanelState extends State<VirtualShelterPanel> {
  int _tenths = 400;
  bool _sending = false;

  void _change(int tenths) =>
      setState(() => _tenths = (_tenths + tenths).clamp(1, 20000));

  Future<void> _sit() async {
    setState(() => _sending = true);
    final result = await widget.device.sit(_tenths / 10);
    if (!mounted) return;
    setState(() => _sending = false);
    widget.onSent();
    final l10n = AppLocalizations.of(context);
    PerchToast.show(context, switch (result) {
      VirtualSitResult.saved => l10n.shelter_virtualSaved,
      VirtualSitResult.waiting => l10n.shelter_virtualWaiting,
      VirtualSitResult.ignored => l10n.shelter_virtualIgnored,
      VirtualSitResult.queued => l10n.shelter_virtualQueued,
      VirtualSitResult.cutOff => l10n.shelter_notRegistered,
    }, duration: AppDurations.snackBarDisplay);
  }

  Future<void> _reportBattery(int percent) async {
    setState(() => _sending = true);
    final sent = await widget.device.reportBattery(percent);
    if (!mounted) return;
    setState(() => _sending = false);
    widget.onSent();
    final l10n = AppLocalizations.of(context);
    PerchToast.show(
      context,
      sent ? l10n.shelter_virtualSent : l10n.shelter_virtualNotSent,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PerchCard(
      child: Column(
        spacing: AppSpacing.md,
        children: [
          Text(
            l10n.shelter_virtualTitle,
            style: PerchText.titleS.copyWith(color: AppColors.textPrimary),
          ),
          ShelterStepNote(l10n.shelter_virtualBody, align: TextAlign.center),
          Text(
            '${(_tenths / 10).toStringAsFixed(1)}g',
            style: PerchText.displayNum.copyWith(color: AppColors.textPrimary),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpacing.sm,
            children: [
              for (final (label, tenths) in [
                ('−10', -100),
                ('−1', -10),
                ('−0.1', -1),
                ('+0.1', 1),
                ('+1', 10),
                ('+10', 100),
              ])
                PerchChip(
                  label: label,
                  selected: false,
                  onSheet: true,
                  onTap: () => _change(tenths),
                ),
            ],
          ),
          PerchButton(
            label: l10n.shelter_virtualSit,
            onPressed: _sending ? null : _sit,
          ),
          ShelterStepNote(l10n.shelter_virtualBattery, align: TextAlign.center),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpacing.sm,
            children: [
              for (final percent in const [100, 20, 5])
                PerchChip(
                  label: '$percent%',
                  selected: false,
                  onSheet: true,
                  onTap: () {
                    if (!_sending) _reportBattery(percent);
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}
