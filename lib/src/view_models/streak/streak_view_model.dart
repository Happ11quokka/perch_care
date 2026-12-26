import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/streak.dart';
import '../../providers/repository_providers.dart';
import '../../providers/today_provider.dart';
import '../../repositories/streak_repository.dart';
import '../base/user_scoped.dart';

/// 화면에 보여 줄 연속 기록.
class StreakState {
  const StreakState._(
    this._streak, {
    required this.today,
    required this.current,
    this.justCounted = false,
    bool celebrationPending = false,
  }) : _celebrationPending = celebrationPending;

  final Streak _streak;
  final DateTime today;

  /// 지금 이어지고 있는 일수. 끊겼거나 시작 전이면 0.
  final int current;

  /// 방금 저장한 체중으로 오늘이 더해졌는지 (`+1`).
  final bool justCounted;

  final bool _celebrationPending;

  int get best => _streak.best;
  bool get hasUncountedHistory => _streak.hasUncountedHistory;
  bool get countedToday => countedOn(today);
  bool countedOn(DateTime day) => _streak.countedOn(day);

  /// 이 새의 오늘 체중이 있는지.
  bool weighedToday(String petId) => _streak.weighedOn(petId, today);

  /// 오늘 축하할 일수에 닿았는지: 7, 30, 100일과 그 뒤 100일마다.
  bool get isMilestone =>
      countedToday &&
      (current == 7 || current == 30 || (current > 0 && current % 100 == 0));

  /// 연속 기록 시트를 저절로 열어야 하는지.
  bool get shouldCelebrate => _celebrationPending && isMilestone;
}

/// 연속 기록. 기기가 아는 값을 바로 보여 주고 서버가 센 값으로 맞춘다.
///
/// 이 기기에서 한 번도 받은 적이 없으면 null이다. 몇 일째인지 모르니 숫자를 지어내지 않는다.
class StreakViewModel extends AsyncNotifier<StreakState?>
    with UserScoped<StreakState?> {
  StreakRepository get _repo => ref.read(streakRepositoryProvider);
  int _requestId = 0;

  @override
  Future<StreakState?> build() async {
    // 앱으로 돌아올 때마다 갱신되므로 날짜가 정말 바뀌었을 때만 다시 만든다.
    ref.watch(todayProvider.select((day) => day));
    final changes = ref.watch(streakRepositoryProvider).changes;
    changes.addListener(refresh);
    ref.onDispose(() {
      changes.removeListener(refresh);
      _requestId++;
    });

    final streak = await _local();
    // build가 끝난 뒤에 시작해야 결과가 덮이지 않는다.
    unawaited(Future(refresh));
    return streak == null ? null : _show(streak);
  }

  /// 서버가 센 값으로 맞춘다. 못 받으면 기기가 아는 값을 보여 준다.
  Future<void> refresh() async {
    final request = ++_requestId;
    final local = await _local();
    if (request != _requestId) return;
    _replace(local);

    try {
      final streak = await _repo.fetch();
      if (streak != null && request == _requestId) _replace(streak);
    } catch (e) {
      if (kDebugMode) debugPrint('[Streak] fetch failed: $e');
    }
  }

  /// 체중을 저장한 뒤 부른다. 오늘 첫 체중이면 바로 하루 늘어난다.
  Future<void> weightSaved() async {
    final before = await future;
    final streak = await _local();
    if (before == null || streak == null) return;
    final after = _show(streak);
    final counted = !before.countedToday && after.countedToday;
    state = AsyncData(
      _show(
        streak,
        justCounted: counted,
        celebrationPending: counted || before._celebrationPending,
      ),
    );
  }

  /// 쉼터가 잰 체중으로 오늘이 늘어난 것을 기록 탭에서 봤다. 축하할 일수면 저장한 때처럼
  /// 연속 기록 시트를 연다. 서버가 센 값이 늦게 와도 기다린다.
  Future<void> shelterWeightSeen() async {
    await future;
    final shown = state.valueOrNull;
    if (shown == null) return;
    state = AsyncData(
      _show(
        shown._streak,
        justCounted: shown.justCounted,
        celebrationPending: true,
      ),
    );
  }

  /// 이 새의 [day] 체중을 모두 지운 뒤 부른다.
  Future<void> dayForgotten(
    String petId,
    DateTime day, {
    required bool someoneWeighed,
  }) async {
    await _repo.forgetDay(petId, day, someoneWeighed: someoneWeighed);
    await refresh();
  }

  /// 축하 시트를 열었으면 다시 저절로 열지 않는다.
  void celebrated() {
    final shown = state.valueOrNull;
    if (shown != null) {
      state = AsyncData(_show(shown._streak, justCounted: shown.justCounted));
    }
  }

  void _replace(Streak? streak) {
    final shown = state.valueOrNull;
    state = AsyncData(
      streak == null
          ? null
          : _show(
              streak,
              justCounted: shown?.justCounted ?? false,
              celebrationPending: shown?._celebrationPending ?? false,
            ),
    );
  }

  StreakState _show(
    Streak streak, {
    bool justCounted = false,
    bool celebrationPending = false,
  }) {
    return StreakState._(
      streak,
      today: ref.read(todayProvider),
      current: streak.currentAt(StreakEntry.now(ref.read(clockProvider)())),
      // 오늘 체중을 지웠으면 늘어난 것도 축하할 것도 없다.
      justCounted: justCounted && streak.countedOn(ref.read(todayProvider)),
      celebrationPending: celebrationPending,
    );
  }

  Future<Streak?> _local() async {
    try {
      return await _repo.local();
    } catch (e) {
      if (kDebugMode) debugPrint('[Streak] local failed: $e');
      return null;
    }
  }
}

final streakViewModelProvider =
    AsyncNotifierProvider<StreakViewModel, StreakState?>(StreakViewModel.new);
