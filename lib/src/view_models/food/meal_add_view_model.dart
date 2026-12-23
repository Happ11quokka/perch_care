import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/meal.dart';
import '../../providers/repository_providers.dart';
import '../../services/analytics/analytics_service.dart';
import '../angbaksa/bird_today_view_model.dart';
import '../records/records_calendar_view_model.dart';
import '../records/records_home_view_model.dart';

/// 사료 기록 저장. 기기에 남으면 성공이고, 서버 전송은 Repository가 뒤에서 한다.
class MealAddViewModel extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  /// 끼니 하나를 저장하고 사료를 보여 주는 화면을 갱신한다.
  Future<Meal> save(Meal meal) async {
    state = const AsyncLoading<void>();
    try {
      final saved = await ref.read(mealRepositoryProvider).save(meal);
      try {
        AnalyticsService.instance.logFoodRecorded(meal.petId, 1);
      } catch (_) {
        // Firebase 미초기화(예: 테스트) 환경에서는 무시
      }
      ref.invalidate(recordsHomeViewModelProvider);
      ref.invalidate(monthRecordsProvider);
      ref.invalidate(foodTotalsProvider);
      ref.invalidate(birdTodayViewModelProvider);
      state = const AsyncData(null);
      return saved;
    } catch (e, st) {
      state = AsyncError<void>(e, st);
      rethrow;
    }
  }
}

final mealAddViewModelProvider =
    AsyncNotifierProvider<MealAddViewModel, void>(MealAddViewModel.new);
