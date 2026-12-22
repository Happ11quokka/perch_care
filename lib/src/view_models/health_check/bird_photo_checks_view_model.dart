import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/repository_providers.dart';
import '../../services/storage/health_check_storage_service.dart';
import 'health_check_history_view_model.dart';

/// 새 하나의 지난 사진 결과. 최근 것이 앞이다. 활성 새가 아니어도 읽는다.
class BirdPhotoChecksViewModel
    extends AutoDisposeFamilyAsyncNotifier<List<HealthCheckRecord>, String> {
  @override
  Future<List<HealthCheckRecord>> build(String arg) =>
      ref.watch(healthCheckRepositoryProvider).loadHistory(arg);

  /// 결과와 사진을 지운다. 서버가 지우지 못했으면 예외를 던지고 목록은 그대로다.
  Future<void> delete(HealthCheckRecord record) async {
    await ref.read(healthCheckRepositoryProvider).delete(record);
    state = AsyncData([
      for (final r in state.valueOrNull ?? const <HealthCheckRecord>[])
        if (r.id != record.id) r,
    ]);
    ref.invalidate(healthCheckHistoryViewModelProvider);
  }
}

final birdPhotoChecksViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<BirdPhotoChecksViewModel, List<HealthCheckRecord>, String>(
      BirdPhotoChecksViewModel.new,
    );
