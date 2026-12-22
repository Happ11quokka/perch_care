import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/shadows.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';

/// 화면 아래에 잠깐 뜨는 안내 막대. 한 번에 하나만 보인다.
///
/// 개편 화면에서 쓴다. 기존 화면은 `AppSnackBar`를 그대로 쓴다.
class PerchToast {
  PerchToast._();

  static OverlayEntry? _current;

  static void show(
    BuildContext context,
    String message, {
    Duration duration = AppDurations.toastDisplay,
  }) {
    _current?.remove();
    // 탭이나 화면이 바뀌어도 남도록 앱 최상위 Overlay에 넣는다.
    final overlay = Overlay.of(context, rootOverlay: true);
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _ToastBar(
        message: message,
        duration: duration,
        onDone: () {
          if (_current != entry) return;
          entry.remove();
          _current = null;
        },
        onDisposed: () {
          if (_current == entry) _current = null;
        },
      ),
    );
    _current = entry;
    overlay.insert(entry);
  }
}

class _ToastBar extends StatefulWidget {
  const _ToastBar({
    required this.message,
    required this.duration,
    required this.onDone,
    required this.onDisposed,
  });

  final String message;
  final Duration duration;
  final VoidCallback onDone;
  final VoidCallback onDisposed;

  @override
  State<_ToastBar> createState() => _ToastBarState();
}

class _ToastBarState extends State<_ToastBar> {
  /// 하단 탭바(64) 위 12.
  static const double _aboveTabBar = 76;

  bool _visible = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _visible = true);
    });
    _timer = Timer(widget.duration, () {
      setState(() => _visible = false);
      _timer = Timer(AppDurations.of(context, AppDurations.quick), widget.onDone);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.onDisposed();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Positioned(
      left: AppSpacing.xl,
      right: AppSpacing.xl,
      bottom: math.max(
        media.viewPadding.bottom + _aboveTabBar,
        media.viewInsets.bottom + AppSpacing.lg,
      ),
      child: IgnorePointer(
        child: AnimatedOpacity(
          opacity: _visible ? 1 : 0,
          duration: AppDurations.of(context, AppDurations.quick),
          child: Center(
            heightFactor: 1,
            child: Semantics(
              container: true,
              liveRegion: true,
              child: Material(
                type: MaterialType.transparency,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl,
                    vertical: AppSpacing.md,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.textPrimary,
                    // 한 줄이면 알약, 여러 줄이면 둥근 상자가 된다.
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: AppShadows.soft,
                  ),
                  child: Text(
                    widget.message,
                    textAlign: TextAlign.center,
                    style: PerchText.bodyS.copyWith(color: AppColors.white),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
