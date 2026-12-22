import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/today_provider.dart';

/// 화면을 켜 둔 채 자정이 지나거나 앱으로 돌아왔을 때 [todayProvider]를 맞춘다.
class TodayWatcher extends ConsumerStatefulWidget {
  const TodayWatcher({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<TodayWatcher> createState() => _TodayWatcherState();
}

class _TodayWatcherState extends ConsumerState<TodayWatcher> {
  // 앱이 멈춰 있는 동안에는 타이머가 흐르지 않아 돌아올 때도 확인한다.
  late final AppLifecycleListener _lifecycle;
  Timer? _midnight;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    // 첫 빌드가 끝난 뒤에야 provider를 바꿀 수 있다.
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _midnight?.cancel();
    super.dispose();
  }

  void _refresh() {
    if (!mounted) return;
    ref.read(todayProvider.notifier).refresh();
    final now = ref.read(clockProvider)();
    _midnight?.cancel();
    _midnight = Timer(
      DateTime(now.year, now.month, now.day + 1).difference(now),
      _refresh,
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
