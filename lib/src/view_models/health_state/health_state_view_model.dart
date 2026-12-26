import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/health_state.dart';
import '../../providers/repository_providers.dart';
import '../base/user_scoped.dart';
import '../pet/active_pet_view_model.dart';

/// 보고 있는 새의 건강 상태. 새가 없거나 아직 받지 못했으면 null이다.
///
/// 못 받아도 오류를 내지 않는다. 화면은 체중만 보여 주면 된다.
class HealthStateViewModel extends AsyncNotifier<HealthState?>
    with UserScoped<HealthState?> {
  int _requestId = 0;

  @override
  Future<HealthState?> build() async {
    ref.watch(activePetViewModelProvider.select(activePetContentKey));
    final petId = ref.read(activePetViewModelProvider).valueOrNull?.id;

    final arrived = ref.watch(healthStateRepositoryProvider).recordsArrived;
    arrived.addListener(refresh);
    ref.onDispose(() {
      arrived.removeListener(refresh);
      _requestId++;
    });
    return petId == null ? null : _fetch(petId);
  }

  /// 기록을 고치거나 지웠다. 앞선 기록으로 한 판정을 내리고 다시 받는다. 아직 서버에
  /// 없으면 도착했을 때 다시 받는다.
  Future<void> recordsChanged() async {
    _requestId++;
    await future;
    state = const AsyncData(null);
    await refresh();
  }

  /// 기록이 바뀌었을 때 다시 받는다. 실패하면 보던 상태를 그대로 둔다.
  Future<void> refresh() async {
    final request = ++_requestId;
    await future; // 처음 받는 중이면 끝난 뒤에 다시 받아야 그 답에 덮이지 않는다.
    final petId = ref.read(activePetViewModelProvider).valueOrNull?.id;
    if (petId == null || request != _requestId) return;
    final next = await _fetch(petId);
    // 늦게 온 앞 새나 앞 기록의 답은 버린다.
    if (next != null && request == _requestId) state = AsyncData(next);
  }

  Future<HealthState?> _fetch(String petId) async {
    try {
      return await ref.read(healthStateRepositoryProvider).fetch(petId);
    } catch (e) {
      if (kDebugMode) debugPrint('[HealthState] fetch failed: $e');
      return null;
    }
  }
}

final healthStateViewModelProvider =
    AsyncNotifierProvider<HealthStateViewModel, HealthState?>(
      HealthStateViewModel.new,
    );

/// 새마다 마지막으로 받은 기준. 상태를 새로 받으면 다시 읽는다.
final alertLimitsProvider =
    FutureProvider.autoDispose.family<AlertLimits?, String>((ref, petId) {
  ref.watch(healthStateViewModelProvider);
  return ref.watch(healthStateRepositoryProvider).alertLimits(petId);
});
