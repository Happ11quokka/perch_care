import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/usage_stats.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/usage_stats_repository.dart';
import '../first_use/first_use_view_model.dart';

/// 이용 통계를 지금 모으는지. 로그인한 사용자가 동의했고 끄지 않았을 때만 모은다.
///
/// 앱 시작, 로그인·로그아웃, 약관에 동의한 뒤, 앱 복귀 때 다시 정한다. 스플래시가 켠다.
class UsageStatsViewModel extends Notifier<UsageStats> {
  UsageStatsRepository get _repo => ref.read(usageStatsRepositoryProvider);

  /// 지금 상태의 주인.
  String? _user;

  /// 늦게 온 앞의 답을 버린다.
  int _latest = 0;

  /// 서버가 마지막으로 알려 준 것.
  UsageStats _saved = UsageStats.unknown;

  /// 앞에서 바꾼 것의 저장. 다음 요청은 이것이 끝난 뒤에 보낸다.
  Future<void> _saving = Future.value();

  @override
  UsageStats build() {
    final user = _repo.currentUserId..addListener(_refresh);
    final lifecycle = AppLifecycleListener(onResume: _refresh);
    ref.listen(firstUseViewModelProvider, (_, _) => _refresh());
    ref.onDispose(() {
      user.removeListener(_refresh);
      lifecycle.dispose();
    });
    scheduleMicrotask(_refresh);
    return UsageStats.unknown;
  }

  Future<void> _refresh() async {
    final request = ++_latest;
    final user = _repo.currentUserId.value;
    if (user == null) {
      _user = null;
      return _set(_saved = UsageStats.unknown);
    }
    if (user != _user) {
      // 앞 사람의 답으로 모으지 않는다.
      _user = user;
      _saved = UsageStats.unknown;
      state = _saved;
      await _repo.apply(null, _saved);
      final known = await _repo.lastKnown(user);
      if (request != _latest) return;
      if (known != null) await _set(_saved = known);
    }
    try {
      await _saving;
      final stats = await _repo.fetch();
      if (request == _latest) await _set(_saved = stats);
    } catch (e) {
      debugPrint('[UsageStats] fetch failed: $e');
    }
  }

  /// 끄면 바로 멈춘다. 저장하지 못하면 되돌리고 예외를 던진다.
  Future<void> setEnabled(bool enabled) {
    final request = ++_latest;
    final user = _user;
    final before = _saving;
    final saving = () async {
      await _set(UsageStats(consented: state.consented, enabled: enabled));
      await before;
      if (user != _user) return;
      try {
        final stats = await _repo.setEnabled(enabled);
        if (user != _user) return;
        _saved = stats;
        if (request == _latest) await _set(stats);
      } catch (_) {
        if (request == _latest) await _set(_saved);
        rethrow;
      }
    }();
    _saving = saving.catchError((_) {});
    return saving;
  }

  Future<void> _set(UsageStats stats) {
    state = stats;
    return _repo.apply(_user, stats);
  }
}

final usageStatsViewModelProvider =
    NotifierProvider<UsageStatsViewModel, UsageStats>(UsageStatsViewModel.new);
