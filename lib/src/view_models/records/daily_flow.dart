import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/day_progress.dart';
import '../../models/pet.dart';
import '../../models/weight_history.dart';
import '../../providers/repository_providers.dart';
import '../../providers/today_provider.dart';
import '../pet/pet_list_view_model.dart';
import '../streak/streak_view_model.dart';
import 'records_home_view_model.dart';

/// 이 기기에 오늘 체중이 있는 새들의 ID. 연속 기록을 받은 적이 없을 때만 쓴다.
final _weighedOnDeviceProvider =
    FutureProvider.autoDispose<Set<String>>((ref) async {
  ref.watch(recordsHomeViewModelProvider); // 체중을 저장하면 다시 읽는다
  final today = ref.watch(todayProvider.select((day) => day));
  final pets = await ref.watch(petListViewModelProvider.future);
  final repo = ref.read(weightRepositoryProvider);
  return {
    for (final pet in pets)
      if (WeightHistory(await repo.fetchLocal(petId: pet.id)).on(today) != null)
        pet.id,
  };
});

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

  final pets = ref.watch(petListViewModelProvider).valueOrNull ?? const [];
  // 배지가 세는 것과 같은 값이라 다른 기기와 쉼터의 기록도 안다.
  final streak = ref.watch(streakViewModelProvider).valueOrNull;
  final weighed = streak == null
      ? {...?ref.watch(_weighedOnDeviceProvider).valueOrNull}
      : {
          for (final pet in pets)
            if (streak.weighedToday(pet.id)) pet.id,
        };
  // 보고 있는 새는 화면에 보이는 체중을 따른다.
  home.nextStep == RecordStep.weight
      ? weighed.remove(pet.id)
      : weighed.add(pet.id);

  final at = pets.indexWhere((p) => p.id == pet.id);
  final following = [...pets.skip(at + 1), ...pets.take(at < 0 ? 0 : at)];
  return DailyFlow(
    step: home.nextStep,
    nextBird: following.where((p) => !weighed.contains(p.id)).firstOrNull,
    weighed: weighed,
  );
});
