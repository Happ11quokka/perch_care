import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/ai_quota.dart';
import '../../providers/repository_providers.dart';
import '../../providers/today_provider.dart';

/// 이번 달 남은 질문과 사진 확인 수. 못 받았으면 null이고 오류를 내지 않는다.
///
/// null이거나 다시 시작할 때가 지났으면 남은 수를 보여 주지도, 질문을 막지도 않는다.
/// 한도는 서버가 지키므로 앱은 아는 것만 말한다.
class AiQuotaViewModel extends AutoDisposeAsyncNotifier<AiQuota?> {
  int _latest = 0;

  @override
  Future<AiQuota?> build() {
    ref.watch(todayProvider); // 매달 1일 0시에 다시 받는다.
    ref.onDispose(() => _latest++);
    return _fetch();
  }

  /// 다시 받는다. 실패하면 보던 값을 그대로 둔다.
  Future<AiQuota?> refresh() async {
    final request = ++_latest;
    await future; // 처음 받는 중이면 끝난 뒤에 받아야 그 답에 덮이지 않는다.
    final next = await _fetch();
    if (next != null && request == _latest) state = AsyncData(next);
    return next;
  }

  Future<AiQuota?> _fetch() async {
    try {
      return await ref.read(aiQuotaRepositoryProvider).fetch();
    } catch (e) {
      if (kDebugMode) debugPrint('[AiQuota] fetch failed: $e');
      return null;
    }
  }
}

final aiQuotaViewModelProvider =
    AsyncNotifierProvider.autoDispose<AiQuotaViewModel, AiQuota?>(
  AiQuotaViewModel.new,
);

/// 지금 믿을 수 있는 한도. 모르거나 다시 시작할 때가 지났으면 null이다.
final currentQuotaProvider = Provider.autoDispose<AiQuota?>((ref) {
  ref.watch(todayProvider);
  final quota = ref.watch(aiQuotaViewModelProvider).valueOrNull;
  final now = ref.read(clockProvider)();
  return quota != null && now.isBefore(quota.resetsAt) ? quota : null;
});
