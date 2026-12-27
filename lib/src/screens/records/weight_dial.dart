import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_localizations.dart';
import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';

/// 저울 모양 체중 다이얼 (Figma "Scale · 체중").
///
/// 값은 0.1g 단위 정수로 다룬다. 바늘은 [center]에서 얼마나 벗어났는지를 가리키고,
/// ±2g을 넘으면 눈금 끝에 멈추지만 값은 계속 바뀐다.
/// 끌기, 왼쪽·오른쪽 반 누르기, ±0.1 버튼(길게 누르면 계속)으로 바꾼다.
class WeightDial extends StatefulWidget {
  const WeightDial({
    super.key,
    required this.center,
    required this.value,
    required this.onStep,
  });

  final int center;
  final int value;

  /// 더하거나 뺄 0.1g의 수. 한 프레임에 여러 번 올 수 있다.
  final ValueChanged<int> onStep;

  @override
  State<WeightDial> createState() => _WeightDialState();
}

class _WeightDialState extends State<WeightDial> {
  /// 이만큼 끌면 0.1g. 한 번에 크게 움직이면(빠르게 끌면) 다섯 배로 친다.
  static const double _dragPerStep = 7;
  static const double _fastDrag = 14;

  /// 눈금 200과 양쪽 버튼 44.
  static const double _controlsWidth = 288;

  double _dragged = 0;
  Timer? _repeat;

  @override
  void dispose() {
    _repeat?.cancel();
    super.dispose();
  }

  void _step(int tenths) {
    if (tenths == 0) return;
    HapticFeedback.selectionClick();
    widget.onStep(tenths);
  }

  void _onDrag(DragUpdateDetails details) {
    final dx = details.delta.dx;
    _dragged += dx.abs() > _fastDrag ? dx * 5 : dx;
    final steps = (_dragged / _dragPerStep).truncate();
    _dragged -= steps * _dragPerStep;
    _step(steps);
  }

  void _startRepeat(int tenths) {
    _step(tenths);
    _repeat = Timer.periodic(
      const Duration(milliseconds: 80),
      (_) => _step(tenths),
    );
  }

  void _stopRepeat() => _repeat?.cancel();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final offset = widget.value - widget.center;
    String grams(int tenths) => '${(tenths / 10).toStringAsFixed(1)}g';

    // 좁은 화면에서는 눈금만 줄이고 버튼은 44를 지킨다.
    // 눈금 안 글자는 그림의 일부라 키우지 않는다.
    return MediaQuery.withNoTextScaling(
      child: LayoutBuilder(
        builder: (context, box) => Padding(
          // 버튼을 다이얼 가까이 둔다. 눈금이 줄어야 할 만큼 좁으면 여백부터 줄인다.
          padding: EdgeInsets.symmetric(
            horizontal: ((box.maxWidth - _controlsWidth) / 2).clamp(
              0,
              AppSpacing.md,
            ),
          ),
          child: _controls(l10n, offset, grams),
        ),
      ),
    );
  }

  Widget _controls(
    AppLocalizations l10n,
    int offset,
    String Function(int) grams,
  ) {
    return Row(
      children: [
        _button('−0.1', -1),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Semantics(
              container: true,
              slider: true,
              label: l10n.a11y_weightDial,
              value: grams(widget.value),
              increasedValue: grams(widget.value + 1),
              decreasedValue: grams(widget.value - 1),
              onIncrease: () => _step(1),
              onDecrease: () => _step(-1),
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (d) => _step(d.localPosition.dx < 100 ? -1 : 1),
                onHorizontalDragStart: (_) => _dragged = 0,
                onHorizontalDragUpdate: _onDrag,
                child: CustomPaint(
                  size: const Size(200, 150),
                  painter: _DialPainter(offset),
                ),
              ),
            ),
          ),
        ),
        _button('+0.1', 1),
      ],
    );
  }

  Widget _button(String label, int tenths) {
    return Semantics(
      container: true,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _step(tenths),
        onLongPressStart: (_) => _startRepeat(tenths),
        onLongPressEnd: (_) => _stopRepeat(),
        onLongPressCancel: _stopRepeat,
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.surfaceSunken,
            borderRadius: AppRadius.radiusFull,
          ),
          child: Text(
            label,
            style: PerchText.bodyS.copyWith(color: AppColors.textPrimary),
          ),
        ),
      ),
    );
  }
}

/// 200x150 안에 그린다. 눈금 하나가 0.1g, 6도다.
class _DialPainter extends CustomPainter {
  const _DialPainter(this.offset);

  final int offset;

  static const Offset _hub = Offset(100, 88);
  static const int _range = 20;
  static const double _tick = 6 * math.pi / 180;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawArc(
      Rect.fromCircle(center: _hub, radius: 64),
      -math.pi / 2 - _range * _tick,
      2 * _range * _tick,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round
        ..color = AppColors.surfaceSunken,
    );

    // 가운데에서 바늘까지 칠해 얼마나 달라졌는지 보인다.
    if (offset != 0) {
      canvas.drawArc(
        Rect.fromCircle(center: _hub, radius: 64),
        -math.pi / 2,
        offset.clamp(-_range, _range) * _tick,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..strokeCap = StrokeCap.round
          ..color = AppColors.brandPrimary,
      );
    }

    for (var i = -_range; i <= _range; i++) {
      final big = i % 5 == 0;
      final direction = _direction(i);
      final half = big ? 3.5 : 2.0;
      canvas.drawLine(
        _hub + direction * (76 - half),
        _hub + direction * (76 + half),
        Paint()
          ..strokeWidth = big ? 1.5 : 1
          ..color = big ? AppColors.textSecondary : AppColors.textTertiary,
      );
    }

    canvas.drawPath(
      Path()
        ..moveTo(95, 2)
        ..lineTo(105, 2)
        ..lineTo(100, 9)
        ..close(),
      Paint()..color = AppColors.textSecondary,
    );

    canvas.drawLine(
      _hub,
      _hub + _direction(offset.clamp(-_range, _range)) * 62,
      Paint()
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = AppColors.textPrimary,
    );
    canvas.drawCircle(_hub, 7, Paint()..color = AppColors.textPrimary);
    canvas.drawCircle(_hub, 5, Paint()..color = AppColors.surfaceCard);

    final sign = offset > 0 ? '+' : (offset < 0 ? '−' : '');
    _text(
      canvas,
      '$sign${(offset.abs() / 10).toStringAsFixed(1)}g',
      PerchText.bodyS,
      const Offset(100, 104),
    );
    _text(canvas, '−2g', PerchText.caption, const Offset(34, 128));
    _text(canvas, '+2g', PerchText.caption, const Offset(166, 128));
  }

  Offset _direction(int tenths) =>
      Offset(math.sin(tenths * _tick), -math.cos(tenths * _tick));

  void _text(Canvas canvas, String text, TextStyle style, Offset topCenter) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: style.copyWith(color: AppColors.textSecondary),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, topCenter - Offset(painter.width / 2, 0));
    painter.dispose();
  }

  @override
  bool shouldRepaint(_DialPainter old) => old.offset != offset;
}
