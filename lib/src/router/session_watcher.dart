import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../view_models/auth/session_view_model.dart';
import '../widgets/perch/perch_bottom_sheet.dart';
import 'route_paths.dart';
import 'routes/auth_routes.dart';

/// 최상위 Navigator에 열려 있는 시트와 창. 로그인 화면 아래에 깔린 것도 닫을 수 있다.
class OpenPopups extends NavigatorObserver {
  final _open = <Route<dynamic>>[];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute) _open.add(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _open.remove(route);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _open.remove(route);

  /// [keepMarked]면 적던 시트는 둔다.
  static void close(GoRouter router, {required bool keepMarked}) {
    final navigator = router.routerDelegate.navigatorKey.currentState;
    final popups = navigator?.widget.observers.whereType<OpenPopups>();
    for (final route in [...?popups?.expand((popups) => popups._open)]) {
      if (!(keepMarked && isKeptSheet(route))) navigator!.removeRoute(route);
    }
  }
}

/// 쓰던 중에 로그인이 풀리면 로그인 화면으로 덮는다. 안내는 로그인 화면이 한다.
///
/// 아래의 화면은 적던 것까지 그대로 있다. 같은 사람이 다시 로그인하면
/// [returnToCovered]로 돌아가고, 다른 사람이면 비운다([NewForEachPerson]). 아래에 열려
/// 있던 시트와 창은 닫고, 적던 시트는 같은 사람일 때만 남긴다([OpenPopups]).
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
    ref.listenManual(sessionViewModelProvider, (_, expired) {
      if (!expired) OpenPopups.close(widget.router, keepMarked: true);
      _checkSoon();
    });
    ref.listenManual(
      personProvider,
      (_, _) => OpenPopups.close(widget.router, keepMarked: false),
    );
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
    unawaited(widget.router.push(RoutePaths.login));
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// 로그인 화면이 덮은 화면으로 돌아간다. 덮은 화면이 없으면 false.
bool returnToCovered(GoRouter router) {
  final shown = router.routerDelegate.currentConfiguration;
  final login = shown.matches
      .whereType<ImperativeRouteMatch>()
      .where((page) => page.matchedLocation == RoutePaths.login)
      .firstOrNull;
  if (login == null) return false;
  router.restore(shown.remove(login));
  return true;
}

/// 다른 사람이 로그인하면 [child]를 새로 만든다.
///
/// 탭 화면은 로그인 화면 아래에도 이동한 뒤에도 같은 것이라, 앞 사람이 적던 글과 보던
/// 자리가 남는다. 안에 GlobalKey가 있어 key만 바꾸면 옮겨지므로 한 프레임 동안 뺀다.
class NewForEachPerson extends ConsumerStatefulWidget {
  const NewForEachPerson({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<NewForEachPerson> createState() => _NewForEachPersonState();
}

class _NewForEachPersonState extends ConsumerState<NewForEachPerson> {
  bool _away = false;

  void _renew() {
    setState(() => _away = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _away = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(personProvider, (_, _) => _renew());
    return _away ? const SizedBox.shrink() : widget.child;
  }
}
