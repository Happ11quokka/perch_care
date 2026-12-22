import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../models/visit_summary.dart';
import '../../theme/colors.dart';
import '../../theme/typography.dart';

/// 30일 체중 그래프 (Figma "Chart · 체중" 월). 가로는 실제 날짜 간격이고, 마지막으로
/// 잰 날을 주황 알약으로 보여 준다. 누를 수 없다.
///
/// 값은 카드의 글이 알려 주므로 화면 읽기에서는 뺀다.
class VisitWeightChart extends StatelessWidget {
  const VisitWeightChart({
    super.key,
    required this.days,
    required this.start,
    required this.end,
  });

  /// 비어 있지 않고 오래된 순이다.
  final List<VisitWeightDay> days;
  final DateTime start;
  final DateTime end;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    return ExcludeSemantics(
      child: SizedBox(
        width: double.infinity,
        height: _ChartPainter.heightFor(scaler),
        child: CustomPaint(
          painter: _ChartPainter(
            days: days,
            start: start,
            end: end,
            scaler: scaler,
          ),
        ),
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.days,
    required this.start,
    required this.end,
    required this.scaler,
  });

  final List<VisitWeightDay> days;
  final DateTime start;
  final DateTime end;
  final TextScaler scaler;

  static const double _plotHeight = 98;
  static const double _gap = 10;
  static const double _pillWidth = 52;
  static const int _labelEvery = 6;

  static double _valueHeight(TextScaler s) =>
      s.scale(PerchText.chartValue.fontSize!) * PerchText.chartValue.height!;
  static double _labelHeight(TextScaler s) =>
      s.scale(PerchText.caption.fontSize!) * PerchText.caption.height!;

  static double heightFor(TextScaler s) =>
      _valueHeight(s) + _labelHeight(s) + _plotHeight + _gap * 4;

  static int _daysBetween(DateTime a, DateTime b) =>
      DateTime.utc(b.year, b.month, b.day)
          .difference(DateTime.utc(a.year, a.month, a.day))
          .inDays;

  static String _dateText(DateTime d) => '${d.month}/${d.day}';

  TextPainter _text(String text, TextStyle style, Color color) => TextPainter(
        text: TextSpan(text: text, style: style.copyWith(color: color)),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();

  @override
  void paint(Canvas canvas, Size size) {
    final last = days.last;
    final value = _text(
      '${last.weight.toStringAsFixed(1)}g',
      PerchText.chartValue,
      AppColors.onBrandPrimary,
    );
    final lastLabel = _text(
      _dateText(last.date),
      PerchText.caption,
      AppColors.onBrandPrimary,
    );
    final pillWidth = math.max(_pillWidth, value.width + 16);

    final span = math.max(_daysBetween(start, end), 1);
    double xOf(DateTime day) =>
        pillWidth / 2 +
        _daysBetween(start, day) / span * (size.width - pillWidth);

    final plotTop = _gap * 2 + value.height;
    final plotBottom = plotTop + _plotHeight;
    final weights = days.map((d) => d.weight);
    final low = weights.reduce(math.min);
    final high = weights.reduce(math.max);
    // 평소의 작은 변동이 큰 변화처럼 보이지 않게, 세로 범위는 적어도 체중의 10%로
    // 둔다. 공유 링크의 그래프와 같다.
    final middle = (low + high) / 2;
    final half = math.max((high - low) / 2 * 1.2, middle * 0.05);
    double yOf(double weight) =>
        plotTop + (middle + half - weight) / (2 * half) * _plotHeight;

    final lastX = xOf(last.date);
    final pill = RRect.fromRectAndRadius(
      Rect.fromLTRB(
        lastX - pillWidth / 2,
        0,
        lastX + pillWidth / 2,
        size.height,
      ),
      const Radius.circular(999),
    );

    // 날짜 눈금. 알약이나 다른 날짜와 겹치면 뺀다.
    final labelTop = plotBottom + _gap;
    final taken = <Rect>[pill.outerRect];
    final grid = Paint()
      ..color = AppColors.surfaceDivider
      ..strokeWidth = 1;
    for (var i = 0; i <= span; i += _labelEvery) {
      final day = DateTime(start.year, start.month, start.day + i);
      final label =
          _text(_dateText(day), PerchText.caption, AppColors.textSecondary);
      final x = xOf(day);
      final box = Rect.fromCenter(
        center: Offset(x, labelTop + label.height / 2),
        width: label.width + 8,
        height: label.height,
      );
      if (taken.any(box.overlaps)) continue;
      taken.add(box);
      canvas.drawLine(Offset(x, plotTop), Offset(x, plotBottom), grid);
      label.paint(canvas, Offset(x - label.width / 2, labelTop));
    }

    final points = [for (final d in days) Offset(xOf(d.date), yOf(d.weight))];
    _drawPoints(canvas, points, AppColors.textSecondary);

    canvas.drawRRect(
      pill,
      Paint()
        ..shader = AppColors.brandGradientVertical.createShader(pill.outerRect),
    );
    canvas
      ..save()
      ..clipRRect(pill);
    _drawPoints(canvas, points, AppColors.onBrandPrimary);
    canvas.restore();

    canvas
      ..drawCircle(points.last, 9, Paint()..color = AppColors.onBrandPrimary)
      ..drawCircle(
        points.last,
        13,
        Paint()
          ..color = AppColors.onBrandPrimary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    value.paint(canvas, Offset(lastX - value.width / 2, _gap));
    lastLabel.paint(canvas, Offset(lastX - lastLabel.width / 2, labelTop));
  }

  /// 잰 날에 점을 찍고, 사흘 이상이면 점선으로 잇는다.
  void _drawPoints(Canvas canvas, List<Offset> points, Color color) {
    final fill = Paint()..color = color;
    for (final point in points) {
      canvas.drawCircle(point, 3, fill);
    }
    if (points.length < 3) return;

    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final path = Path()..addPolygon(points, false);
    for (final ui.PathMetric metric in path.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += 12) {
        canvas.drawPath(metric.extractPath(at, at + 6), line);
      }
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.days != days ||
      old.start != start ||
      old.end != end ||
      old.scaler != scaler;
}
