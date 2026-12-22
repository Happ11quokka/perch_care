import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/day_progress.dart';
import '../../models/pet.dart';
import '../../providers/repository_providers.dart';
import '../../providers/today_provider.dart';
import '../pet/pet_list_view_model.dart';
import 'records_home_view_model.dart';

/// 오늘 체중이 있는 새들의 ID. 보고 있지 않은 새와 다른 기기의 기록도 센다.
///
/// 기기에 있는 기록을 바로 보여 주고, 기기에 없는 새만 서버에 물어본다.
class WeighedTodayViewModel extends AsyncNotifier<Set<String>> {
  /// 서버에만 있는 것으로 확인된 새. 다시 읽는 동안 체크가 깜빡이지 않게 기억한다.
  final _onServer = <String, DateTime>{};
  int _requestId = 0;

  @override
  Future<Set<String>> build() async {
    final request = ++_requestId;
    ref.onDispose(() => _requestId++);
    final today = ref.watch(todayProvider.select((day) => day));
    final pets = await ref.watch(petListViewModelProvider.future);
    final repo = ref.read(weightRepositoryProvider);

    final weighed = <String>{};
    for (final pet in pets) {
      final records = await repo.fetchLocal(petId: pet.id);
      if (records.any((r) => _isSameDay(r.date, today))) weighed.add(pet.id);
    }
    final unknown = [
      for (final pet in pets)
        if (!weighed.contains(pet.id)) pet.id,
    ];
    // build가 끝난 뒤에 시작해야 결과가 덮이지 않는다.
    unawaited(Future(() => _askServer(request, unknown, today)));
    return {
      ...weighed,
      for (final id in unknown)
        if (_onServer[id] == today) id,
    };
  }

  Future<void> _askServer(
    int request,
    List<String> petIds,
    DateTime today,
  ) async {
    if (request != _requestId) return;
    final repo = ref.read(weightRepositoryProvider);
    await Future.wait(petIds.map((id) async {
      try {
        final found =
            (await repo.getRecordsByDateRange(id, today, today)).isNotEmpty;
        if (request != _requestId) return;
        found ? _onServer[id] = today : _onServer.remove(id);
        final shown = state.valueOrNull ?? const <String>{};
        state = AsyncData(found ? {...shown, id} : ({...shown}..remove(id)));
      } catch (e) {
        if (kDebugMode) debugPrint('[WeighedToday] fetch failed: $e');
      }
    }));
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

final weighedTodayProvider =
    AsyncNotifierProvider<WeighedTodayViewModel, Set<String>>(
  WeighedTodayViewModel.new,
);

/// 기록 버튼이 할 일과 새 칩의 "오늘 기록함" 표시.
class DailyFlow {
  const DailyFlow({
    required this.step,
    required this.nextBird,
    required this.weighed,
  });

  /// 보고 있는 새에게 남은 첫 단계. 이 새를 마쳤으면 null이다.
  final RecordStep? step;

  /// 이 새 다음으로 오늘 체중이 없는 새. 칩 순서로 찾고 끝에 닿으면 처음으로 돌아간다.
  final Pet? nextBird;

  /// 오늘 체중이 있는 새들의 ID.
  final Set<String> weighed;
}

/// 보고 있는 새의 [DailyFlow]. 기록을 읽기 전이면 null.
final dailyFlowProvider = Provider.autoDispose<DailyFlow?>((ref) {
  final home = ref.watch(recordsHomeViewModelProvider).valueOrNull;
  final pet = home?.pet;
  if (home == null || pet == null) return null;

  final weighed = {...?ref.watch(weighedTodayProvider).valueOrNull};
  // 보고 있는 새는 화면에 보이는 체중을 따른다.
  home.nextStep == RecordStep.weight
      ? weighed.remove(pet.id)
      : weighed.add(pet.id);

  final pets = ref.watch(petListViewModelProvider).valueOrNull ?? const [];
  final at = pets.indexWhere((p) => p.id == pet.id);
  final following = [...pets.skip(at + 1), ...pets.take(at < 0 ? 0 : at)];
  return DailyFlow(
    step: home.nextStep,
    nextBird: following.where((p) => !weighed.contains(p.id)).firstOrNull,
    weighed: weighed,
  );
});
