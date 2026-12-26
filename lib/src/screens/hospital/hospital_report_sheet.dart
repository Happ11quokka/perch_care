import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/hospital.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/hospital/hospital_search_view_model.dart';
import '../../widgets/perch/perch.dart';

/// 틀린 정보 알리기. 디자인에 없어 공통 부품으로 만들었다.
Future<void> showHospitalReportSheet(BuildContext context, Hospital hospital) =>
    showPerchBottomSheet<void>(
      context, keep: true,
      builder: (_) => _ReportSheet(hospital),
    );

class _ReportSheet extends ConsumerStatefulWidget {
  const _ReportSheet(this.hospital);

  final Hospital hospital;

  @override
  ConsumerState<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<_ReportSheet> {
  final _detail = TextEditingController();
  HospitalReportKind? _kind;
  bool _detailMissing = false;
  bool _sending = false;

  @override
  void dispose() {
    _detail.dispose();
    super.dispose();
  }

  Future<void> _send(HospitalReportKind kind) async {
    final l10n = AppLocalizations.of(context);
    final detail = _detail.text.trim();
    if (kind == HospitalReportKind.other && detail.isEmpty) {
      setState(() => _detailMissing = true);
      return;
    }
    setState(() => _sending = true);
    final outcome =
        await ref.read(hospitalSearchViewModelProvider.notifier).report(
              hospitalId: widget.hospital.id,
              kind: kind,
              detail: detail.isEmpty ? null : detail,
            );
    if (!mounted) return;
    PerchToast.show(
      context,
      switch (outcome) {
        HospitalReportOutcome.sent => l10n.hospital_reportSent,
        HospitalReportOutcome.dailyLimit => l10n.hospital_reportLimit,
        HospitalReportOutcome.failed => l10n.hospital_reportFailed,
      },
      duration: const Duration(seconds: 3),
    );
    // 실패하면 적은 글이 사라지지 않게 시트를 남긴다.
    if (outcome == HospitalReportOutcome.failed) {
      setState(() => _sending = false);
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final kind = _kind;
    return PerchBottomSheet(
      title: l10n.hospital_reportTitle,
      actions: [
        PerchButton(
          label: l10n.hospital_reportSend,
          onPressed: kind == null || _sending ? null : () => _send(kind),
        ),
        PerchButton.text(
          label: l10n.common_cancel,
          onPressed: () => Navigator.pop(context),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.lg,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              for (final option in HospitalReportKind.values)
                PerchChip(
                  label: switch (option) {
                    HospitalReportKind.phone => l10n.hospital_reportPhone,
                    HospitalReportKind.hours => l10n.hospital_reportHours,
                    HospitalReportKind.address => l10n.hospital_reportAddress,
                    HospitalReportKind.noBirds => l10n.hospital_reportNoBirds,
                    HospitalReportKind.closed => l10n.hospital_reportClosed,
                    HospitalReportKind.other => l10n.hospital_reportOther,
                  },
                  selected: option == kind,
                  onSheet: true,
                  onTap: _sending
                      ? null
                      : () => setState(() {
                            _kind = option;
                            _detailMissing = false;
                          }),
                ),
            ],
          ),
          PerchTextField(
            controller: _detail,
            hint: l10n.hospital_reportDetail,
            errorText:
                _detailMissing ? l10n.hospital_reportDetailRequired : null,
            onSheet: true,
            maxLines: 3,
            maxLength: 500,
            onChanged: (_) {
              if (_detailMissing) setState(() => _detailMissing = false);
            },
          ),
          Text(
            l10n.hospital_reportNote,
            style: PerchText.caption.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
