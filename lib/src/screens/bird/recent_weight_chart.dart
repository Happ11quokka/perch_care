import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/colors.dart';

/// 며칠에 걸친 체중의 작은 선 그래프 (Figma B1). 마지막 값만 주황 점으로 찍는다.
///
/// 값은 옆의 글이 말하므로 화면 읽기에서는 뺀다.
class RecentWeightChart extends StatelessWidget {
  const RecentWeightChart(this.points, {super.key});

  /// 첫날부터 며칠째인지와 체중. 앞의 날이 먼저이고 두 개 이상이다.
  final List<({int day, double weight})> points;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: 56,
        width: double.infinity,
        child: CustomPaint(painter: _Painter(points)),
      ),
    );
  }
}

class _Painter extends CustomPainter {
  const _Painter(this.points);

  static const double _inset = 6;

  /// 이보다 작은 변화는 크게 그리지 않는다. 저울의 흔들림이 큰 일처럼 보인다.
  static const double _minRange = 2;

  final List<({int day, double weight})> points;

  @override
  void paint(Canvas canvas, Size size) {
    final weights = [for (final p in points) p.weight];
    final low = weights.reduce(math.min);
    final high = weights.reduce(math.max);
    final middle = (low + high) / 2;
    final range = math.max(high - low, _minRange);
    final first = points.first.day;
    final days = points.last.day - first;

    final spots = [
      for (final (:day, :weight) in points)
        Offset(
          _inset + (size.width - _inset * 2) * (day - first) / days,
          size.height / 2 -
              (weight - middle) / range * (size.height - _inset * 2),
        ),
    ];
    canvas.drawPath(
      Path()..addPolygon(spots, false),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = AppColors.textPrimary,
    );
    canvas.drawCircle(spots.last, 5, Paint()..color = AppColors.brandPrimary);
  }

  @override
  bool shouldRepaint(_Painter old) => old.points != points;
}
