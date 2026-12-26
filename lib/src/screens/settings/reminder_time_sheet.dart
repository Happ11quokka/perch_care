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
String reminderSavedText(BuildContext context, TimeOfDay time) =>
    AppLocalizations.of(context).reminderSheet_saved(_choiceText(context, time));

/// 시트의 "오후 8시". 24시간제의 중국어만 정각도 "20:00"이다.
String _choiceText(BuildContext context, TimeOfDay time) {
  final l10n = AppLocalizations.of(context);
  return time.minute == 0 && !_isChinese(l10n)
      ? _hourText(l10n, time)
      : reminderClockText(context, time);
}

/// 고른 시간. 한국어와 영어는 휴대폰의 시각 모양이다. 휴대폰의 중국어는 밤 9시도
/// "下午"라고 해서, 중국어는 24시간제가 아니면 시트의 "晚上8点"처럼 때를 나눠 부른다.
String reminderClockText(BuildContext context, TimeOfDay time) {
  final l10n = AppLocalizations.of(context);
  if (!_isChinese(l10n) || MediaQuery.alwaysUse24HourFormatOf(context)) {
    return time.format(context);
  }
  if (time.minute == 0) return _hourText(l10n, time);
  final minute = '${time.minute}'.padLeft(2, '0');
  return '${_period(l10n, time)}${_hour(l10n, time)}:$minute';
}

String _hourText(AppLocalizations l10n, TimeOfDay time) =>
    l10n.reminderSheet_hour(_period(l10n, time), _hour(l10n, time));

String _period(AppLocalizations l10n, TimeOfDay time) =>
    l10n.reminderSheet_period(switch (time.hour) {
      < 6 => 'dawn',
      < 12 => 'morning',
      12 => 'noon',
      < 18 => 'afternoon',
      _ => 'evening',
    });

/// 자정은 "오전 12시"이고 중국어로는 "凌晨0点"이다.
int _hour(AppLocalizations l10n, TimeOfDay time) => switch (time.hour) {
      0 => _isChinese(l10n) ? 0 : 12,
      12 => 12,
      final hour => hour % 12,
    };

bool _isChinese(AppLocalizations l10n) => l10n.localeName.startsWith('zh');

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
                label: _choiceText(context, _morning),
                selected: _time == _morning,
                onSheet: true,
                onTap: () => setState(() => _time = _morning),
              ),
              PerchChip(
                label: _choiceText(context, _evening),
                selected: _time == _evening,
                onSheet: true,
                onTap: () => setState(() => _time = _evening),
              ),
              PerchChip(
                label: _isCustom
                    ? reminderClockText(context, _time)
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
