import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../view_models/auth/session_view_model.dart';
import '../widgets/perch/perch_bottom_sheet.dart';
import 'route_paths.dart';
import 'routes/auth_routes.dart';

/// 쓰던 중에 로그인이 풀리면 로그인 화면으로 보낸다. 안내는 로그인 화면이 한다.
///
/// 적던 시트나 위급 시트가 열려 있으면 닫을 때까지 기다린다. 그 시트의 저장이 기기에
/// 끝날 시간을 두고 옮긴다. 로그인 없이 보는 화면이면 나갈 때까지 그대로 둔다.
class SessionWatcher extends ConsumerStatefulWidget {
  const SessionWatcher({super.key, required this.router, required this.child});

  final GoRouter router;
  final Widget child;

  static const afterSheet = Duration(seconds: 1);

  @override
  ConsumerState<SessionWatcher> createState() => _SessionWatcherState();
}

class _SessionWatcherState extends ConsumerState<SessionWatcher> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    openKeptSheets.addListener(_checkAfterSheet);
    widget.router.routerDelegate.addListener(_checkSoon);
    ref.listenManual(sessionViewModelProvider, (_, _) => _checkSoon());
  }

  @override
  void dispose() {
    _timer?.cancel();
    openKeptSheets.removeListener(_checkAfterSheet);
    widget.router.routerDelegate.removeListener(_checkSoon);
    super.dispose();
  }

  void _checkAfterSheet() => _checkIn(SessionWatcher.afterSheet);

  /// 화면을 옮기는 중에 또 옮기지 않게 한 박자 뒤에 본다.
  void _checkSoon() {
    if (_timer?.isActive ?? false) return;
    _checkIn(Duration.zero);
  }

  void _checkIn(Duration delay) {
    _timer?.cancel();
    if (ref.read(sessionViewModelProvider)) _timer = Timer(delay, _check);
  }

  void _check() {
    if (!ref.read(sessionViewModelProvider) || openKeptSheets.value > 0) return;
    final shown = widget.router.routerDelegate.currentConfiguration;
    if (shown.isEmpty || isPublicPath(shown.last.matchedLocation)) return;
    widget.router.go(RoutePaths.login);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
