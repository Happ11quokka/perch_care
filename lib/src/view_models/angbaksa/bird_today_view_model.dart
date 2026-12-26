import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/day_progress.dart';
import '../../models/health_state.dart';
import '../../models/meal.dart';
import '../../models/weight_history.dart';
import '../../models/weight_record.dart';
import '../../providers/repository_providers.dart';
import '../../providers/today_provider.dart';

/// 앵박사가 먼저 건넬 말을 정하는 데 쓰는 한 마리의 최근 기록.
class BirdToday {
  const BirdToday({
    required this.weights,
    this.health,
    this.checkedServer = false,
    this.shelterWeighedFoodLeft = false,
  });

  final WeightHistory weights;

  /// [weights]와 오늘 적은 기운까지 넣고 계산한 상태. 모르거나 아직 앞선 판정이면 null이다.
  final HealthState? health;

  /// 서버 기록까지 확인했는지. false면 다른 기기에서 잰 체중이 아직 빠져 있을 수 있다.
  /// 서버에 닿지 못해도 더 기다리지 않도록 true가 된다.
  final bool checkedServer;

  /// 오늘 체중을 쉼터가 쟀고, 오늘 사료를 적지도 건너뛰지도 않았는지.
  final bool shelterWeighedFoodLeft;
}

/// 새 하나의 최근 기록. 활성 새가 아니어도 읽는다.
///
/// 기기에 있는 기록을 먼저 주고, 서버 기록과 건강 상태는 뒤에서 함께 받는다.
class BirdTodayViewModel
    extends AutoDisposeFamilyAsyncNotifier<BirdToday, String> {
  int _latest = 0;

  /// 체중 이력을 서버에서 한 번이라도 받았는지.
  bool _receivedWeights = false;

  /// 마지막으로 받은 상태.
  HealthState? _received;

  @override
  Future<BirdToday> build(String petId) async {
    final arrived = ref.watch(healthStateRepositoryProvider).recordsArrived;
    arrived.addListener(refresh);
    ref.onDispose(() {
      arrived.removeListener(refresh);
      _latest++;
    });
    final local =
        await ref.read(weightRepositoryProvider).fetchLocal(petId: petId);
    // build가 끝난 뒤에 시작해야 결과가 덮이지 않는다.
    final request = _latest;
    unawaited(
      Future(() async {
        if (request == _latest) await refresh();
      }),
    );
    return BirdToday(weights: WeightHistory(local, _receivedWeights));
  }

  /// 서버에서 다시 받는다. 실패한 쪽은 보던 것을 그대로 둔다.
  Future<void> refresh() async {
    final request = ++_latest;
    final (records, health) = await (_records(), _health()).wait;
    final day = ref.read(todayProvider);
    final today =
        await ref.read(dailyRecordRepositoryProvider).fetchLocal(arg, day);
    if (request != _latest) return; // 늦게 온 앞 요청의 답은 버린다.
    final before = state.valueOrNull;
    final weights = records == null
        ? before?.weights ?? const WeightHistory()
        : WeightHistory(records, true);
    final limits =
        await ref.read(healthStateRepositoryProvider).alertLimits(arg);
    // 쉼터가 잰 날에만 묻는다. 다른 날의 말에는 사료가 쓰이지 않는다.
    final foodLeft = weights.on(day)?.source == 'shelter' &&
        !today.skipped.contains(RecordStep.food) &&
        !(await _meals()).hasAny(day);
    if (request != _latest) return;
    _received = health ?? _received;
    state = AsyncData(
      BirdToday(
        weights: weights,
        health: healthNow(
          arg,
          weights,
          received: _received,
          limits: limits,
          todayMood: today.note?.mood,
        ),
        checkedServer: true,
        shelterWeighedFoodLeft: foodLeft,
      ),
    );
  }

  Future<List<WeightRecord>?> _records() async {
    try {
      final records =
          await ref.read(weightRepositoryProvider).fetchAll(petId: arg);
      _receivedWeights = true;
      return records;
    } catch (e) {
      if (kDebugMode) debugPrint('[BirdToday] weights failed: $e');
      return null;
    }
  }

  /// 서버에 닿지 못하면 기기에 있는 것.
  Future<MealHistory> _meals() async {
    final meals = ref.read(mealRepositoryProvider);
    try {
      return MealHistory(await meals.fetchRecent(petId: arg));
    } catch (e) {
      if (kDebugMode) debugPrint('[BirdToday] meals failed: $e');
      return MealHistory(await meals.fetchLocal(petId: arg));
    }
  }

  Future<HealthState?> _health() async {
    try {
      return await ref.read(healthStateRepositoryProvider).fetch(arg);
    } catch (e) {
      if (kDebugMode) debugPrint('[BirdToday] health failed: $e');
      return null;
    }
  }
}

final birdTodayViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<BirdTodayViewModel, BirdToday, String>(BirdTodayViewModel.new);
