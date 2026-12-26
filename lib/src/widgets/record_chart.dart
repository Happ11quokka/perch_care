import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../l10n/app_localizations.dart';
import '../theme/colors.dart';
import '../theme/typography.dart';

/// 하루 값의 흐름 (Figma "Chart · 체중"). 가로는 실제 날짜 간격이고, 고른 날을 주황
/// 알약으로 보여 준다.
///
/// 이웃한 날은 실선으로, 기록이 없는 날을 건너면 [joinWithin]일까지 점선으로 잇는다.
/// 점은 기록한 날에만 있다. 값은 화면의 글이 알려 주므로 화면 읽기에서는 빠지고,
/// 요약은 쓰는 쪽이 `Semantics`로 준다.
class RecordChart extends StatelessWidget {
  const RecordChart({
    super.key,
    required this.days,
    required this.start,
    required this.end,
    required this.selected,
    required this.unit,
    this.fromZero = false,
    this.drawLine = true,
    this.joinWithin = 1,
    this.weeklyAverages,
    this.onSelectDay,
  });

  /// 날짜순. 키는 그날의 현지 자정이다.
  final Map<DateTime, double> days;
  final DateTime start;
  final DateTime end;
  final DateTime selected;

  /// 고른 날의 값을 글로 바꾼다.
  final String Function(double value) unit;

  /// 세로축을 0에서 시작한다. 아니면 값의 둘레만 보여 준다.
  final bool fromZero;
  final bool drawLine;

  /// 두 기록 사이가 이 날수까지면 기록이 없는 날을 건너 점선으로 잇는다. 1이면 이웃한
  /// 날만 잇는다.
  final int joinWithin;

  /// 주면 하루 값 대신 이것을 잇는다. 고른 날은 그날의 값을 보여 준다. 키는 그 주의
  /// 가운데 날이고 기록이 없는 주는 없다.
  final Map<DateTime, double>? weeklyAverages;

  /// 누른 자리의 날. 한 주가 넘는 기간에서는 가장 가까운 기록이 있는 날이다.
  final ValueChanged<DateTime>? onSelectDay;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final layout = _Layout(this, constraints.maxWidth, scaler);
          return GestureDetector(
            onTapUp: onSelectDay == null
                ? null
                : (tap) {
                    final day = layout.dayAt(tap.localPosition.dx);
                    if (day != null && day != selected) onSelectDay!(day);
                  },
            child: RepaintBoundary(
              child: CustomPaint(
                size: Size(constraints.maxWidth, layout.height),
                painter: _ChartPainter(layout),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 그래프 아래의 "29일 기록 중". 날 수만 진하다.
class RecordedDaysText extends StatelessWidget {
  const RecordedDaysText({
    super.key,
    required this.days,
    required this.sentence,
  });

  final int days;

  /// 날 수("29일")를 넣은 문장.
  final String Function(String days) sentence;

  /// 날 수의 자리. 새 이름에 들어갈 수 없는 글자다.
  static const _mark = '\u0000';

  @override
  Widget build(BuildContext context) {
    final [before, after] = sentence(_mark).split(_mark);
    return Text.rich(
      TextSpan(
        text: before,
        children: [
          TextSpan(
            text: AppLocalizations.of(context).graph_dayCount(days),
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
          TextSpan(text: after),
        ],
      ),
      textAlign: TextAlign.center,
      style: PerchText.bodyS.copyWith(color: AppColors.textSecondary),
    );
  }
}

int _daysBetween(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day)
        .difference(DateTime.utc(a.year, a.month, a.day))
        .inDays;

/// 그리기와 누르기가 함께 쓰는 자리 계산.
class _Layout {
  _Layout(this.chart, this.width, this.scaler) {
    final grams = chart.days[chart.selected];
    value = _text(
      grams == null ? '–' : chart.unit(grams),
      PerchText.chartValue,
      AppColors.onBrandPrimary,
    );
    selectedLabel = _text(
      _dateText(chart.selected),
      PerchText.caption,
      AppColors.onBrandPrimary,
    );
    pillWidth = math.max(
      _minPillWidth,
      math.max(value.width, selectedLabel.width) + 16,
    );
    if (chart.days.isEmpty) return;

    final shown = [..._points.values, ?grams];
    final low = shown.reduce(math.min);
    final high = shown.reduce(math.max);
    if (chart.fromZero) {
      _bottom = 0;
      _top = high > 0 ? high : 1;
    } else {
      // 평소의 작은 변동이 큰 변화처럼 보이지 않게, 세로 범위는 적어도 체중의 10%로
      // 둔다. 병원 방문 요약 링크의 그래프와 같다.
      final middle = (low + high) / 2;
      final half = math.max((high - low) / 2 * 1.2, middle * 0.05);
      _bottom = middle - half;
      _top = middle + half;
    }
    _connect();
  }

  static const double _plotHeight = 98;
  static const double _minPillWidth = 52;
  static const double gap = 10;

  /// 점 사이가 이보다 좁으면 점마다 찍지 않는다.
  static const double _dotSpacing = 6;

  final RecordChart chart;
  final double width;
  final TextScaler scaler;

  late final TextPainter value;
  late final TextPainter selectedLabel;
  late final double pillWidth;
  double _bottom = 0;
  double _top = 1;

  late final int span = math.max(_daysBetween(chart.start, chart.end), 1);
  late final double dayWidth = (width - pillWidth) / span;
  late final double plotTop = gap * 2 + value.height;
  late final double plotBottom = plotTop + _plotHeight;
  late final double labelTop = plotBottom + gap;
  late final double height = labelTop + selectedLabel.height + gap;
  bool get showsEveryDot => dayWidth * _step >= _dotSpacing;

  Map<DateTime, double> get _points => chart.weeklyAverages ?? chart.days;

  /// 이웃한 점 사이의 날 수.
  int get _step => chart.weeklyAverages == null ? 1 : DateTime.daysPerWeek;

  /// 날짜 눈금의 간격(일).
  int get labelEvery => switch (span) {
        < 7 => 1,
        < 31 => 6,
        _ => (span / 5).ceil(),
      };

  double xOf(DateTime day) =>
      pillWidth / 2 + _daysBetween(chart.start, day) * dayWidth;

  double yOf(double value) =>
      plotBottom - (value - _bottom) / (_top - _bottom) * _plotHeight;

  DateTime? dayAt(double x) {
    final index = ((x - pillWidth / 2) / dayWidth).round().clamp(0, span);
    final start = chart.start;
    final day = DateTime(start.year, start.month, start.day + index);
    if (span < 7) return day;
    DateTime? nearest;
    for (final d in chart.days.keys) {
      if (nearest == null ||
          _daysBetween(d, day).abs() < _daysBetween(nearest, day).abs()) {
        nearest = d;
      }
    }
    return nearest;
  }

  TextPainter dateLabel(DateTime day) =>
      _text(_dateText(day), PerchText.caption, AppColors.textSecondary);

  String _dateText(DateTime day) =>
      DateFormat(span > 365 ? 'yy.MM' : 'M/d').format(day);

  TextPainter _text(String text, TextStyle style, Color color) => TextPainter(
        text: TextSpan(text: text, style: style.copyWith(color: color)),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();

  /// 이웃한 날(주)의 기록끼리 묶은 점들. 묶음 안은 실선이다.
  final List<List<Offset>> runs = [];

  /// 기록이 없는 날을 건너 잇는 자리.
  final List<(Offset, Offset)> gaps = [];

  void _connect() {
    DateTime? last;
    for (final MapEntry(key: day, value: value) in _points.entries) {
      final point = Offset(xOf(day), yOf(value));
      final apart = last == null ? null : _daysBetween(last, day);
      if (apart == _step) {
        runs.last.add(point);
      } else {
        if (apart != null && apart <= chart.joinWithin) {
          gaps.add((runs.last.last, point));
        }
        runs.add([point]);
      }
      last = day;
    }
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter(this.layout);

  final _Layout layout;

  @override
  void paint(Canvas canvas, Size size) {
    final chart = layout.chart;
    final x = layout.xOf(chart.selected);
    final pill = RRect.fromRectAndRadius(
      Rect.fromLTRB(
        x - layout.pillWidth / 2,
        0,
        x + layout.pillWidth / 2,
        size.height,
      ),
      const Radius.circular(999),
    );

    _drawDates(canvas, pill.outerRect);
    _drawRecords(canvas, AppColors.textSecondary);

    canvas.drawRRect(
      pill,
      Paint()
        ..shader = AppColors.chartPillGradient.createShader(pill.outerRect),
    );
    canvas
      ..save()
      ..clipRRect(pill);
    _drawRecords(canvas, AppColors.onBrandPrimary);
    canvas.restore();

    if (chart.days[chart.selected] case final value?) {
      final point = Offset(x, layout.yOf(value));
      canvas
        ..drawCircle(point, 9, Paint()..color = AppColors.onBrandPrimary)
        ..drawCircle(
          point,
          13,
          Paint()
            ..color = AppColors.onBrandPrimary
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
    }
    final value = layout.value;
    final label = layout.selectedLabel;
    value.paint(canvas, Offset(x - value.width / 2, _Layout.gap));
    label.paint(canvas, Offset(x - label.width / 2, layout.labelTop));
  }

  /// 날짜 눈금. 알약이나 다른 날짜와 겹치면 뺀다.
  void _drawDates(Canvas canvas, Rect pill) {
    final taken = <Rect>[pill];
    final grid = Paint()
      ..color = AppColors.lineDefault
      ..strokeWidth = 1;
    final start = layout.chart.start;
    for (var i = 0; i <= layout.span; i += layout.labelEvery) {
      final day = DateTime(start.year, start.month, start.day + i);
      final label = layout.dateLabel(day);
      final x = layout.xOf(day);
      final box = Rect.fromCenter(
        center: Offset(x, layout.labelTop + label.height / 2),
        width: label.width + 8,
        height: label.height,
      );
      if (taken.any(box.overlaps)) continue;
      taken.add(box);
      canvas.drawLine(
        Offset(x, layout.plotTop),
        Offset(x, layout.plotBottom),
        grid,
      );
      label.paint(canvas, Offset(x - label.width / 2, layout.labelTop));
    }
  }

  void _drawRecords(Canvas canvas, Color color) {
    final fill = Paint()..color = color;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final run in layout.runs) {
      final joined = layout.chart.drawLine && run.length > 1;
      if (layout.showsEveryDot || !joined) {
        for (final point in run) {
          canvas.drawCircle(point, 3, fill);
        }
      }
      if (joined) canvas.drawPath(Path()..addPolygon(run, false), line);
    }
    if (!layout.chart.drawLine) return;
    for (final (from, to) in layout.gaps) {
      final length = (to - from).distance;
      // 좁은 틈에서도 끊긴 선으로 보이게 적어도 두 토막을 그린다.
      final dash = math.min(6.0, length / 3);
      for (var at = 0.0; at < length; at += dash * 2) {
        canvas.drawLine(
          Offset.lerp(from, to, at / length)!,
          Offset.lerp(from, to, math.min(at + dash, length) / length)!,
          line,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) {
    final (a, b) = (layout.chart, old.layout.chart);
    return a.days != b.days ||
        a.weeklyAverages != b.weeklyAverages ||
        a.start != b.start ||
        a.end != b.end ||
        a.selected != b.selected ||
        a.drawLine != b.drawLine ||
        a.joinWithin != b.joinWithin ||
        layout.scaler != old.layout.scaler;
  }
}
