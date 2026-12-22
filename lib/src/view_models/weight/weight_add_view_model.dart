import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/weight_record.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/weight_repository.dart';
import '../../services/analytics/analytics_service.dart';
import '../angbaksa/bird_today_view_model.dart';
import '../records/records_home_view_model.dart';
import '../streak/streak_view_model.dart';
import 'weight_detail_view_model.dart';

/// 체중 추가 입력 ViewModel.
///
/// - View: 기록 탭의 체중 시트, `WeightAddScreen`, `WeightRecordScreen`
/// - 상태: `AsyncValue<void>` (진행 중/완료/에러)
/// - 기기에 남으면 성공이다. 서버 전송은 Repository가 뒤에서 한다.
class WeightAddViewModel extends AsyncNotifier<void> {
  WeightRepository get _repo => ref.read(weightRepositoryProvider);

  @override
  Future<void> build() async {}

  /// 측정 하나를 저장하고 체중을 보여 주는 화면을 갱신한다.
  Future<WeightRecord> saveRecord(WeightRecord record) async {
    state = const AsyncLoading<void>();
    try {
      final local = await _repo.saveRecord(record);
      try {
        AnalyticsService.instance.logWeightRecorded(record.petId);
      } catch (_) {
        // Firebase 미초기화(예: 테스트) 환경에서는 무시
      }
      ref.invalidate(recordsHomeViewModelProvider);
      ref.invalidate(weightDetailViewModelProvider);
      ref.invalidate(birdTodayViewModelProvider);
      await ref.read(streakViewModelProvider.notifier).weightSaved();
      state = const AsyncData(null);
      return local;
    } catch (e, st) {
      state = AsyncError<void>(e, st);
      rethrow;
    }
  }
}

final weightAddViewModelProvider =
    AsyncNotifierProvider<WeightAddViewModel, void>(WeightAddViewModel.new);
