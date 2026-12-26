import 'package:flutter/material.dart';

import '../services/analytics/analytics_service.dart';

/// 탭 하나의 내비게이터에서 화면이 바뀔 때 화면 이름을 남긴다.
///
/// 루트의 관찰자는 탭 안의 화면을 보지 못한다. 탭으로 돌아올 때도 화면은
/// 그대로라 관찰자가 불리지 않으므로, 지금 화면을 기억했다가 [report]로 남긴다.
class BranchScreenObserver extends NavigatorObserver {
  final _pages = <Route<dynamic>>[];

  /// 지금까지 남긴 횟수. 탭을 옮긴 프레임에 이미 남겼는지 안다.
  int get reported => _reported;
  int _reported = 0;

  void report() {
    final name = _pages.isEmpty ? null : _pages.last.settings.name;
    if (name == null) return;
    _reported++;
    AnalyticsService.instance.logScreenView(name);
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is! PageRoute) return;
    // 로그아웃 뒤 다시 들어오면 내비게이터가 새로 만들어진다.
    if (previousRoute == null) _pages.clear();
    _pages.add(route);
    report();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final index = oldRoute == null ? -1 : _pages.indexOf(oldRoute);
    if (index != -1) _pages.removeAt(index);
    if (newRoute is! PageRoute) return;
    _pages.insert(index == -1 ? _pages.length : index, newRoute);
    report();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_pages.remove(route)) report();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _pages.remove(route);
  }
}

/// 이미 열어 둔 탭으로 돌아온 것을 남긴다. 처음 여는 탭은 관찰자가 남긴다.
class BranchScreenViews extends StatefulWidget {
  const BranchScreenViews({
    super.key,
    required this.currentIndex,
    required this.observers,
    required this.child,
  });

  final int currentIndex;

  /// 탭 순서대로.
  final List<BranchScreenObserver> observers;
  final Widget child;

  @override
  State<BranchScreenViews> createState() => _BranchScreenViewsState();
}

class _BranchScreenViewsState extends State<BranchScreenViews> {
  @override
  void didUpdateWidget(BranchScreenViews oldWidget) {
    super.didUpdateWidget(oldWidget);
    final index = widget.currentIndex;
    if (index == oldWidget.currentIndex) return;
    final observer = widget.observers[index];
    final before = observer.reported;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.currentIndex != index) return;
      if (observer.reported == before) observer.report();
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
