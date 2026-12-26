import 'package:flutter/widgets.dart';

/// 휴대폰의 "동작 줄이기"를 `MediaQuery.disableAnimations`로 알린다.
///
/// Android는 그 값을 바로 켜지만 iOS는 `reduceMotion`으로만 알려 준다. 앱의 움직임은 모두
/// `disableAnimations`를 보므로 앱 맨 위에서 한 번 합친다.
class ReducedMotion extends StatefulWidget {
  const ReducedMotion({super.key, required this.child});

  final Widget child;

  @override
  State<ReducedMotion> createState() => _ReducedMotionState();
}

class _ReducedMotionState extends State<ReducedMotion>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAccessibilityFeatures() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final reduce = WidgetsBinding
        .instance.platformDispatcher.accessibilityFeatures.reduceMotion;
    return MediaQuery(
      data: media.copyWith(disableAnimations: media.disableAnimations || reduce),
      child: widget.child,
    );
  }
}
