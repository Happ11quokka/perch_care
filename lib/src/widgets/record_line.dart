import 'dart:math' as math;
import 'dart:ui';

/// 체중 그래프에서 기록을 잇는 규칙. 큰 그래프와 작은 그래프가 함께 쓴다.
///
/// 이웃한 기록은 실선으로, 기록이 없는 날을 건너면 `joinWithin`일까지 점선으로 잇고
/// 더 멀면 잇지 않는다. 점선이 지나는 날에는 값이 없다.
class RecordLine {
  /// [points]는 날짜순이고 `day`는 며칠째인지다. [step]은 이웃한 기록 사이의 날 수.
  RecordLine(
    Iterable<({int day, Offset at})> points, {
    required int joinWithin,
    int step = 1,
  }) {
    int? last;
    for (final (:day, :at) in points) {
      final apart = last == null ? null : day - last;
      if (apart == step) {
        runs.last.add(at);
      } else {
        if (apart != null && apart <= joinWithin) {
          _gaps.add((runs.last.last, at));
        }
        runs.add([at]);
      }
      last = day;
    }
  }

  /// 이웃한 기록끼리 묶은 점들. 묶음 안은 실선이다.
  final List<List<Offset>> runs = [];

  /// 기록이 없는 날을 건너 잇는 자리.
  final List<(Offset, Offset)> _gaps = [];

  void paint(Canvas canvas, Color color) {
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final run in runs) {
      if (run.length > 1) canvas.drawPath(Path()..addPolygon(run, false), line);
    }
    for (final (from, to) in _gaps) {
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
}
