import 'package:flutter/widgets.dart';

import '../theme/durations.dart';

/// 펼치고 접는 내용의 높이를 부드럽게 바꾼다.
///
/// 움직임 줄이기를 켰으면 바로 바뀐다. [AnimatedSize]는 시간이 0이면 배치하는 도중에
/// 끝나 오류를 내므로, 그때는 쓰지 않는다.
class ExpandingSize extends StatelessWidget {
  const ExpandingSize({
    super.key,
    this.curve = AppCurves.enter,
    required this.child,
  });

  final Curve curve;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final duration = AppDurations.of(context, AppDurations.quick);
    if (duration == Duration.zero) return child;
    return AnimatedSize(
      duration: duration,
      curve: curve,
      alignment: Alignment.topCenter,
      child: child,
    );
  }
}
