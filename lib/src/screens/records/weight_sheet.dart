import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../providers/today_provider.dart';
import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';
import 'weight_dial.dart';

/// 시트에서 고른 체중. [time]이 null이면 시각 모름이다.
typedef WeightInput = ({double weight, DateTime date, TimeOfDay? time});

/// 체중 시트(S1)를 열고 `저장`을 누르면 고른 값을 돌려준다. 닫으면 null.
/// 저장은 부른 쪽이 한다.
///
/// [startLabel]은 다이얼 가운데 값의 설명이다. 무엇인지 모르면 null이다. [date]가 오늘이면
/// 시각은 저장하는 순간이고, 지난 날이면 [time]이나 사용자가 고른 시각이다. 고르지 않으면
/// 모름이다. 열어 둔 채 자정이 지나면 연 날과 연 시각이다.
/// 이미 있는 기록을 고칠 때([editing])는 오늘이어도 [time]을 그대로 둔다.
Future<WeightInput?> showWeightSheet(
  BuildContext context, {
  required String title,
  required double start,
  required String? startLabel,
  required DateTime date,
  TimeOfDay? time,
  bool editing = false,
}) {
  return showPerchBottomSheet<WeightInput>(
    context, keep: true,
    builder: (_) => _WeightSheet(
      title: title,
      start: start,
      startLabel: startLabel,
      date: date,
      time: time,
      editing: editing,
    ),
  );
}

class _WeightSheet extends StatefulWidget {
  const _WeightSheet({
    required this.title,
    required this.start,
    required this.startLabel,
    required this.date,
    required this.time,
    required this.editing,
  });

  final String title;
  final double start;
  final String? startLabel;
  final DateTime date;
  final TimeOfDay? time;
  final bool editing;

  @override
  State<_WeightSheet> createState() => _WeightSheetState();
}

class _WeightSheetState extends State<_WeightSheet> {
  static const int _min = 1; // 0.1g
  static const int _max = 50000; // 5kg

  late final int _center = (widget.start * 10).round().clamp(_min, _max);
  late int _tenths = _center;
  late TimeOfDay? _time = widget.time;

  late final DateTime Function() _clock =
      ProviderScope.containerOf(context, listen: false).read(clockProvider);
  late final DateTime _opened = _clock();

  /// 오늘 기록을 열었고 시각을 바꾸지 않았으면 저장하는 순간의 시각을 쓴다.
  late final bool _startedToday =
      !widget.editing && DateUtils.isSameDay(widget.date, _opened);

  final _typed = TextEditingController();
  final _typedFocus = FocusNode();
  bool _typing = false;

  @override
  void initState() {
    super.initState();
    _typedFocus.addListener(() {
      if (!_typedFocus.hasFocus && _typing) _finishTyping();
    });
  }

  @override
  void dispose() {
    _typed.dispose();
    _typedFocus.dispose();
    super.dispose();
  }

  void _step(int tenths) {
    // 숫자를 치던 중이면 친 값에서 이어 간다.
    if (_typing) _finishTyping();
    setState(() => _tenths = (_tenths + tenths).clamp(_min, _max));
  }

  void _startTyping() {
    _typed.text = (_tenths / 10).toStringAsFixed(1);
    _typed.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _typed.text.length,
    );
    setState(() => _typing = true);
    _typedFocus.requestFocus();
  }

  /// 읽을 수 없거나 0이면 입력하기 전 값으로 돌아가고 false다.
  bool _finishTyping() {
    final value = double.tryParse(_typed.text.replaceAll(',', '.'));
    final readable = value != null && value > 0;
    setState(() {
      _typing = false;
      if (readable) _tenths = (value * 10).round().clamp(_min, _max);
    });
    return readable;
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? TimeOfDay.now(),
    );
    if (picked == null || !mounted) return;
    final now = DateTime.now();
    final chosen = DateTime(
      widget.date.year,
      widget.date.month,
      widget.date.day,
      picked.hour,
      picked.minute,
    );
    if (chosen.isAfter(now)) {
      PerchToast.show(
        context,
        AppLocalizations.of(context).weightSheet_futureTime,
      );
      return;
    }
    setState(() => _time = picked);
  }

  void _save() {
    // 지운 칸으로는 저장하지 않는다. 되돌아간 숫자를 보고 다시 누르게 한다.
    if (_typing && !_finishTyping()) return;
    final now = _clock();
    final useNow = _time == null && _startedToday;
    final measured = DateUtils.isSameDay(now, widget.date) ? now : _opened;
    Navigator.of(context).pop<WeightInput>((
      // 시각만 고쳤으면 0.1g보다 작은 자리도 그대로 둔다.
      weight: _tenths == _center && widget.editing
          ? widget.start
          : _tenths / 10,
      date: widget.date,
      time: useNow ? TimeOfDay.fromDateTime(measured) : _time,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final time = _time ?? (_startedToday ? TimeOfDay.now() : null);

    return PerchBottomSheet(
      title: widget.title,
      actions: [PerchButton(label: l10n.common_save, onPressed: _save)],
      child: Column(
        children: [
          _number(l10n),
          const SizedBox(height: AppSpacing.md),
          WeightDial(center: _center, value: _tenths, onStep: _step),
          const SizedBox(height: AppSpacing.md),
          if (widget.startLabel case final label?)
            Text(
              label,
              textAlign: TextAlign.center,
              style: PerchText.bodyS.copyWith(color: AppColors.textSecondary),
            ),
          _TimePill(
            label: time == null
                ? l10n.weightSheet_chooseTime
                : l10n.weightSheet_changeTime(
                    MaterialLocalizations.of(context).formatTimeOfDay(time),
                  ),
            onTap: _pickTime,
          ),
        ],
      ),
    );
  }

  /// 큰 숫자. 누르면 직접 칠 수 있다.
  Widget _number(AppLocalizations l10n) {
    final style = PerchText.displayNum.copyWith(color: AppColors.textPrimary);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Flexible(
          child: _typing
              ? IntrinsicWidth(
                  child: Semantics(
                    label: l10n.dayDetail_weight,
                    child: TextField(
                      controller: _typed,
                      focusNode: _typedFocus,
                      style: style,
                      textAlign: TextAlign.center,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d{0,4}([.,]\d?)?'),
                        ),
                      ],
                      decoration: const InputDecoration(
                        isCollapsed: true,
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                      onSubmitted: (_) => _typedFocus.unfocus(),
                    ),
                  ),
                )
              : Semantics(
                  button: true,
                  hint: l10n.a11y_typeWeight,
                  child: GestureDetector(
                    onTap: _startTyping,
                    child: Text(
                      (_tenths / 10).toStringAsFixed(1),
                      style: style,
                    ),
                  ),
                ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          'g',
          style: PerchText.titleM.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

/// 측정 시각 알약. 보이는 높이는 26이고 누르는 영역은 48이다.
class _TimePill extends StatelessWidget {
  const _TimePill({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.surfaceSunken,
              borderRadius: AppRadius.radiusFull,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const PerchIcon(
                    PerchIconData.clock,
                    color: AppColors.textTertiary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      label,
                      style: PerchText.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
