import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/day_record.dart';
import '../../models/meal.dart';
import '../../models/pet.dart';
import '../../models/weight_history.dart';
import '../../models/weight_record.dart';
import '../../providers/repository_providers.dart';
import '../angbaksa/bird_today_view_model.dart';
import '../health_state/health_state_view_model.dart';
import '../pet/pet_list_view_model.dart';
import '../streak/streak_view_model.dart';
import 'records_calendar_view_model.dart';
import 'records_home_view_model.dart';

/// 사료와 메모를 얼마나 아는지. 못 받은 날을 기록이 없는 날로 보이지 않게 한다.
enum DayKnowledge { complete, loading, failed }

/// 보고 있는 새의 하루.
class DayDetail {
  const DayDetail({
    required this.day,
    required this.today,
    required this.weights,
    required this.record,
    required this.knowledge,
  });

  final DateTime day;
  final DateTime today;

  /// 이 새의 모든 체중. 앞선 날과 비교할 때 쓴다.
  final WeightHistory weights;

  /// 그날의 사료, 기운, 메모. [knowledge]가 complete가 아니면 아는 것만 들어 있다.
  final DayRecord record;
  final DayKnowledge knowledge;

  bool get isToday => day == today;

  /// 그날의 모든 측정. 시각 순이고 시각 모름은 맨 뒤다.
  List<WeightRecord> get measurements => weights.allOn(day);

  /// 그날을 대표하는 측정.
  WeightRecord? get representative => weights.on(day);

  bool get isEmpty =>
      representative == null &&
      record.isEmpty &&
      knowledge == DayKnowledge.complete;
}

/// [DateTime]은 그날의 현지 자정이다. 기록을 읽기 전이면 null.
final dayDetailProvider =
    Provider.autoDispose.family<DayDetail?, DateTime>((ref, day) {
  final home = ref.watch(recordsHomeViewModelProvider).valueOrNull;
  final pet = home?.pet;
  if (home == null || pet == null) return null;
  final month = ref.watch(
    monthRecordsProvider(
      (petId: pet.id, month: DateTime(day.year, day.month)),
    ),
  );

  final isToday = day == home.today;
  // 달을 받지 못했으면 기기에 있는 것을 보여 준다. 오늘 것은 모두 기기에 있고,
  // 지난 날은 최근 끼니만 있다.
  final record = month.hasValue
      ? month.requireValue[day]
      : DayRecord.from(
          home.meals.on(day),
          isToday ? home.progress.note : null,
        );
  return DayDetail(
    day: day,
    today: home.today,
    weights: home.weights,
    record: record ?? const DayRecord(),
    knowledge: month.hasValue || isToday
        ? DayKnowledge.complete
        : month.isLoading
            ? DayKnowledge.loading
            : DayKnowledge.failed,
  );
});

/// 지난 기록의 수정과 삭제. 기기에 남으면 성공이고, 서버 전송은 Repository가 뒤에서 한다.
///
/// 더하기는 `WeightAddViewModel`, `MealAddViewModel`이, 기운과 메모는
/// `DailyNoteViewModel`이 한다.
class DayEditViewModel extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> editWeight(
    WeightRecord record, {
    required double weight,
    required ({int hour, int minute})? time,
  }) =>
      _change(() async {
        await ref
            .read(weightRepositoryProvider)
            .editRecord(record, weight: weight, time: time);
        unawaited(ref.read(streakViewModelProvider.notifier).refresh());
      });

  /// 측정을 지운다. 쉼터 측정이면 목록과 대표값에서 뺀다.
  Future<void> deleteWeight(WeightRecord record) => _change(() async {
        final repo = ref.read(weightRepositoryProvider);
        await repo.deleteRecord(record);
        final streak = ref.read(streakViewModelProvider.notifier);
        Future<bool> isWeighed(String petId) async =>
            WeightHistory(await repo.fetchLocal(petId: petId))
                .on(record.date) !=
            null;
        if (await isWeighed(record.petId)) {
          unawaited(streak.refresh());
          return;
        }
        // 이 휴대폰에 체중이 없는 새는 연 적이 없어서일 수 있다. 하루를 빼지 않고 서버가
        // 다시 센 값을 기다린다.
        var someoneWeighed = false;
        for (final pet
            in ref.read(petListViewModelProvider).valueOrNull ?? const <Pet>[]) {
          if (pet.id == record.petId || someoneWeighed) continue;
          someoneWeighed = (await repo.fetchLocal(petId: pet.id)).isEmpty ||
              await isWeighed(pet.id);
        }
        await streak.dayForgotten(
          record.petId,
          record.date,
          someoneWeighed: someoneWeighed,
        );
      });

  Future<void> editMeal(
    Meal meal, {
    required String? foodId,
    required String foodName,
    required double grams,
  }) =>
      _change(
        () => ref
            .read(mealRepositoryProvider)
            .edit(meal, foodId: foodId, foodName: foodName, grams: grams),
      );

  Future<void> deleteMeal(Meal meal) =>
      _change(() => ref.read(mealRepositoryProvider).delete(meal));

  Future<void> _change(Future<void> Function() change) async {
    state = const AsyncLoading<void>();
    try {
      await change();
      ref.invalidate(recordsHomeViewModelProvider);
      ref.invalidate(monthRecordsProvider);
      ref.invalidate(foodTotalsProvider);
      ref.invalidate(birdTodayViewModelProvider);
      unawaited(
        ref.read(healthStateViewModelProvider.notifier).recordsChanged(),
      );
      state = const AsyncData(null);
    } catch (e, st) {
      state = AsyncError<void>(e, st);
      rethrow;
    }
  }
}

final dayEditViewModelProvider =
    AsyncNotifierProvider<DayEditViewModel, void>(DayEditViewModel.new);
