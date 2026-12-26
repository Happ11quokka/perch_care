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

  /// 사용자가 켜고 끈 횟수. 더 나중에 고른 것이 있는지 안다.
  int _choices = 0;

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
      await _repo.pause();
      final known = await _repo.lastKnown(user);
      if (request != _latest) return;
      await _set(_saved = known ?? _saved);
    }
    try {
      await _saving;
      if (await _repo.isOffUnsent(user)) {
        // 끈 것이 먼저다. 서버의 답은 끄기 전의 것이다.
        if (request == _latest) await setEnabled(false);
        return;
      }
      final stats = await _repo.fetch();
      if (request == _latest) await _set(_saved = stats);
    } catch (e) {
      debugPrint('[UsageStats] fetch failed: $e');
    }
  }

  /// 끄면 이 휴대폰에서 바로 멈추고, 서버에 보내지 못했으면 다음에 다시 보낸다.
  /// 켠 것을 저장하지 못하면 되돌리고 예외를 던진다.
  Future<void> setEnabled(bool enabled) {
    final request = ++_latest;
    final choice = ++_choices;
    final user = _user;
    final before = _saving;
    final chosen = UsageStats(consented: state.consented, enabled: enabled);
    final saving = () async {
      await _set(chosen);
      if (user == null) return;
      if (!enabled) await _repo.setOffUnsent(user, true);
      await before;
      if (user != _user) return;
      try {
        final stats = await _repo.setEnabled(enabled);
        if (choice == _choices) await _repo.setOffUnsent(user, false);
        if (user != _user) return;
        _saved = stats;
        if (request == _latest) await _set(stats);
      } catch (e) {
        if (!enabled) {
          debugPrint('[UsageStats] off not sent: $e');
          await _repo.setOffUnsent(user, true);
          if (user == _user) _saved = chosen;
          return;
        }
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
