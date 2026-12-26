import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';

/// 기록 알림 시간을 고르는 시트 (Figma S8). 고른 시간을, 닫으면 null을 돌려준다.
///
/// 저장과 권한 요청은 부른 쪽이 한다. 문구를 주지 않으면 알림 설정 화면용이다.
Future<TimeOfDay?> showReminderTimeSheet(
  BuildContext context, {
  required TimeOfDay initial,
  String? title,
  String? confirmLabel,
  String? dismissLabel,
}) {
  return showPerchBottomSheet<TimeOfDay>(
    context,
    builder: (_) => _ReminderTimeSheet(
      initial: initial,
      title: title,
      confirmLabel: confirmLabel,
      dismissLabel: dismissLabel,
    ),
  );
}

const _morning = TimeOfDay(hour: 9, minute: 0);
const _evening = TimeOfDay(hour: 20, minute: 0);

/// 시간을 저장한 뒤의 토스트 문구. 정각이면 시트의 "오후 8시"처럼 분을 뺀다.
String reminderSavedText(BuildContext context, TimeOfDay time) {
  final l10n = AppLocalizations.of(context);
  final names = MaterialLocalizations.of(context);
  return l10n.reminderSheet_saved(switch (time) {
    _morning => l10n.reminderSheet_morning,
    _evening => l10n.reminderSheet_evening,
    TimeOfDay(minute: 0) => l10n.reminderSheet_hour(
        time.period == DayPeriod.am
            ? names.anteMeridiemAbbreviation
            : names.postMeridiemAbbreviation,
        time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod,
      ),
    _ => time.format(context),
  });
}

class _ReminderTimeSheet extends StatefulWidget {
  const _ReminderTimeSheet({
    required this.initial,
    this.title,
    this.confirmLabel,
    this.dismissLabel,
  });

  final TimeOfDay initial;
  final String? title;
  final String? confirmLabel;
  final String? dismissLabel;

  @override
  State<_ReminderTimeSheet> createState() => _ReminderTimeSheetState();
}

class _ReminderTimeSheetState extends State<_ReminderTimeSheet> {
  late TimeOfDay _time = widget.initial;

  bool get _isCustom => _time != _morning && _time != _evening;

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null && mounted) setState(() => _time = picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PerchBottomSheet(
      title: widget.title ?? l10n.reminderSheet_title,
      actions: [
        PerchButton(
          label: widget.confirmLabel ?? l10n.common_save,
          onPressed: () => Navigator.of(context).pop(_time),
        ),
        if (widget.dismissLabel case final label?)
          PerchButton.text(
            label: label,
            onPressed: () => Navigator.of(context).pop(),
          ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.reminderSheet_message,
            style: PerchText.bodyS.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              PerchChip(
                label: l10n.reminderSheet_morning,
                selected: _time == _morning,
                onSheet: true,
                onTap: () => setState(() => _time = _morning),
              ),
              PerchChip(
                label: l10n.reminderSheet_evening,
                selected: _time == _evening,
                onSheet: true,
                onTap: () => setState(() => _time = _evening),
              ),
              PerchChip(
                label: _isCustom
                    ? _time.format(context)
                    : l10n.reminderSheet_custom,
                selected: _isCustom,
                onSheet: true,
                onTap: _pickTime,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
