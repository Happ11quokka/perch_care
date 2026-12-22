import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';
import 'perch/perch.dart';

/// 고른 날짜. 날짜를 모르면 [day]가 null이다.
typedef PickedBirdDate = ({int year, int month, int? day});

/// 생일이나 가족이 된 날을 연·월·일 휠로 고르는 시트. 고르지 않고 닫으면 null.
///
/// - [dayOptional]이면 일 휠 맨 위에 "모름"이 있고 처음에 그것이 골라져 있다.
/// - [onClear]를 주면 고른 값을 지우는 버튼이 [clearLabel]로 보인다.
Future<PickedBirdDate?> showBirdDatePicker(
  BuildContext context, {
  required String title,
  required DateTime first,
  required DateTime last,
  PickedBirdDate? initial,
  bool dayOptional = false,
  String? clearLabel,
  VoidCallback? onClear,
}) {
  return showPerchBottomSheet<PickedBirdDate>(
    context,
    builder: (_) => _BirdDatePickerSheet(
      title: title,
      first: first,
      last: last,
      initial: initial ??
          (
            year: last.year,
            month: last.month,
            day: dayOptional ? null : last.day,
          ),
      dayOptional: dayOptional,
      clearLabel: clearLabel,
      onClear: onClear,
    ),
  );
}

class _BirdDatePickerSheet extends StatefulWidget {
  const _BirdDatePickerSheet({
    required this.title,
    required this.first,
    required this.last,
    required this.initial,
    required this.dayOptional,
    required this.clearLabel,
    required this.onClear,
  });

  final String title;
  final DateTime first;
  final DateTime last;
  final PickedBirdDate initial;
  final bool dayOptional;
  final String? clearLabel;
  final VoidCallback? onClear;

  @override
  State<_BirdDatePickerSheet> createState() => _BirdDatePickerSheetState();
}

class _BirdDatePickerSheetState extends State<_BirdDatePickerSheet> {
  /// 일 휠의 "모름".
  static const int _unknownDay = 0;

  late int _year = widget.initial.year;
  late int _month = widget.initial.month;
  late int _day = widget.initial.day ?? _unknownDay;

  late final _yearWheel =
      FixedExtentScrollController(initialItem: _years.indexOf(_year));
  late final _monthWheel =
      FixedExtentScrollController(initialItem: _months.indexOf(_month));
  late final _dayWheel =
      FixedExtentScrollController(initialItem: _days.indexOf(_day));

  List<int> get _years => _range(widget.first.year, widget.last.year);

  List<int> get _months => _range(
        _year == widget.first.year ? widget.first.month : 1,
        _year == widget.last.year ? widget.last.month : 12,
      );

  List<int> get _days {
    final isFirst =
        _year == widget.first.year && _month == widget.first.month;
    final isLast = _year == widget.last.year && _month == widget.last.month;
    return [
      if (widget.dayOptional) _unknownDay,
      ..._range(
        isFirst ? widget.first.day : 1,
        isLast ? widget.last.day : DateUtils.getDaysInMonth(_year, _month),
      ),
    ];
  }

  static List<int> _range(int from, int to) =>
      [for (var i = from; i <= to; i++) i];

  @override
  void dispose() {
    _yearWheel.dispose();
    _monthWheel.dispose();
    _dayWheel.dispose();
    super.dispose();
  }

  void _change({int? year, int? month, int? day}) {
    setState(() {
      _year = year ?? _year;
      _month = (month ?? _month).clamp(_months.first, _months.last);
      _day = (day ?? _day).clamp(_days.first, _days.last);
    });
    // 고를 수 있는 달·일이 바뀌면 같은 값이 다른 자리로 간다.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (year != null) _align(_monthWheel, _months.indexOf(_month));
      if (day == null) _align(_dayWheel, _days.indexOf(_day));
    });
  }

  void _align(FixedExtentScrollController wheel, int index) {
    if (wheel.selectedItem != index) wheel.jumpToItem(index);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = l10n.localeName;
    final yearWheel = _wheel(
      _yearWheel,
      _years,
      (y) => DateFormat.y(locale).format(DateTime(y)),
      (y) => _change(year: y),
    );
    final monthWheel = _wheel(
      _monthWheel,
      _months,
      (m) => DateFormat.MMM(locale).format(DateTime(_year, m)),
      (m) => _change(month: m),
    );
    final dayWheel = _wheel(
      _dayWheel,
      _days,
      (d) => d == _unknownDay
          ? l10n.birdRegister_dayUnknown
          : DateFormat.d(locale).format(DateTime(_year, _month, d)),
      (d) => _change(day: d),
    );
    return PerchBottomSheet(
      title: widget.title,
      actions: [
        PerchButton(
          label: l10n.common_confirm,
          onPressed: () => Navigator.of(context).pop((
            year: _year,
            month: _month,
            day: _day == _unknownDay ? null : _day,
          )),
        ),
        if (widget.onClear != null)
          PerchButton.text(
            label: widget.clearLabel!,
            onPressed: () {
              widget.onClear!();
              Navigator.of(context).pop();
            },
          ),
      ],
      child: SizedBox(
        height: 200,
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3,
          child: Row(
            children: locale == 'en'
                ? [monthWheel, dayWheel, yearWheel]
                : [yearWheel, monthWheel, dayWheel],
          ),
        ),
      ),
    );
  }

  Widget _wheel(
    FixedExtentScrollController controller,
    List<int> values,
    String Function(int) label,
    ValueChanged<int> onChanged,
  ) {
    return Expanded(
      child: CupertinoPicker.builder(
        scrollController: controller,
        itemExtent: 44,
        childCount: values.length,
        onSelectedItemChanged: (index) => onChanged(values[index]),
        itemBuilder: (_, index) => Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label(values[index]),
              style:
                  PerchText.pickerNumMd.copyWith(color: AppColors.textPrimary),
            ),
          ),
        ),
      ),
    );
  }
}
