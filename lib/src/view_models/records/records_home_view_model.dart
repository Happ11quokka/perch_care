import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/day_progress.dart';
import '../../models/meal.dart';
import '../../models/pet.dart';
import '../../models/weight_history.dart';
import '../../models/weight_record.dart';
import '../../providers/repository_providers.dart';
import '../../providers/today_provider.dart';
import '../../repositories/daily_record_repository.dart';
import '../../repositories/meal_repository.dart';
import '../../repositories/weight_repository.dart';
import '../angbaksa/bird_today_view_model.dart';
import '../base/user_scoped.dart';
import '../pet/active_pet_view_model.dart';

/// 기록 탭 첫 화면의 상태. 새가 없으면 [pet]이 null이다.
class RecordsHomeState {
  const RecordsHomeState({
    required this.today,
    this.pet,
    this.weights = const WeightHistory(),
    this.meals = const MealHistory(),
    this.progress = const DayProgress(),
    this.breedWeight,
  });

  final DateTime today;

  final Pet? pet;
  final WeightHistory weights;
  final MealHistory meals;

  /// 오늘의 기운과 메모, 건너뛴 단계.
  final DayProgress progress;

  /// 품종의 알맞은 체중. 첫 기록을 하는 새에게만 불러온다.
  final double? breedWeight;

  /// [day]의 체중을 입력할 때 다이얼이 시작할 값.
  WeightStart startFor(DateTime day) =>
      weights.startFor(day, breedWeight: breedWeight);

  bool get weighedToday => weights.on(today) != null;

  /// 이 새에게 오늘 남은 첫 단계. 다 했거나 건너뛰었으면 null이다.
  RecordStep? get nextStep {
    if (!weighedToday) return RecordStep.weight;
    for (final (step, done) in [
      (RecordStep.food, meals.hasAny(today)),
      (RecordStep.memo, progress.note?.hasNote ?? false),
    ]) {
      if (!done && !progress.skipped.contains(step)) return step;
    }
    return null;
  }

  RecordsHomeState _with({
    WeightHistory? weights,
    MealHistory? meals,
    DayProgress? progress,
  }) =>
      RecordsHomeState(
        today: today,
        pet: pet,
        weights: weights ?? this.weights,
        meals: meals ?? this.meals,
        progress: progress ?? this.progress,
        breedWeight: breedWeight,
      );
}

/// 기록 탭 첫 화면. 기기에 있는 기록을 바로 보여 주고 서버 기록은 뒤에서 받는다.
///
/// 저장하면 `WeightAddViewModel`, `MealAddViewModel`, `DailyNoteViewModel`이 이 provider를
/// 무효화해 다시 읽는다.
class RecordsHomeViewModel extends AsyncNotifier<RecordsHomeState>
    with UserScoped<RecordsHomeState> {
  WeightRepository get _repo => ref.read(weightRepositoryProvider);
  MealRepository get _meals => ref.read(mealRepositoryProvider);
  DailyRecordRepository get _daily => ref.read(dailyRecordRepositoryProvider);

  /// 체중 이력을 서버에서 한 번이라도 받은 새. 저장하고 다시 읽어도 남는다.
  final _received = <String>{};

  @override
  Future<RecordsHomeState> build() async {
    // 쌓아 둔 기록이 서버에 도착하면 서버 ID를 받아야 고치거나 지울 수 있다.
    final arrived = ref.watch(healthStateRepositoryProvider).recordsArrived;
    arrived.addListener(refresh);
    ref.onDispose(() => arrived.removeListener(refresh));
    ref.watch(activePetViewModelProvider.select(activePetContentKey));
    final today = ref.watch(todayProvider.select((day) => day));
    final pet = ref.read(activePetViewModelProvider).valueOrNull;
    if (pet == null) return RecordsHomeState(today: today);

    var records = await _repo.fetchLocal(petId: pet.id);
    var meals = await _meals.fetchLocal(petId: pet.id);
    var progress = await _daily.fetchLocal(pet.id, today);
    if (records.isNotEmpty) {
      // build가 끝난 뒤에 시작해야 결과가 덮이지 않는다.
      unawaited(Future(() => _refresh(pet.id)));
      return RecordsHomeState(
        today: today,
        pet: pet,
        weights: WeightHistory(records, _received.contains(pet.id)),
        meals: MealHistory(meals),
        progress: progress,
      );
    }

    // 기기에 없으면 첫 기록인지 알 수 없으니 서버 답을 기다린다.
    await Future.wait([
      _orKeep(() async => records = await _fetchWeights(pet.id)),
      _orKeep(() async => meals = await _meals.fetchRecent(petId: pet.id)),
      _orKeep(() async => progress = await _fetchProgress(pet.id, today)),
    ]);
    final breedId = pet.breedId;
    return RecordsHomeState(
      today: today,
      pet: pet,
      weights: WeightHistory(records, _received.contains(pet.id)),
      meals: MealHistory(meals),
      progress: progress,
      breedWeight: records.isEmpty && breedId != null
          ? await _repo.breedStartWeight(breedId)
          : null,
    );
  }

  /// 이 새는 [day]에 [step]을 건너뛴다. 앱을 다시 켜도 그대로다.
  Future<void> skip(String petId, DateTime day, RecordStep step) async {
    await _daily.skipStep(petId, day, step);
    ref.invalidateSelf();
    ref.invalidate(birdTodayViewModelProvider);
  }

  Future<List<WeightRecord>> _fetchWeights(String petId) async {
    final records = await _repo.fetchAll(petId: petId);
    _received.add(petId);
    return records;
  }

  Future<DayProgress> _fetchProgress(String petId, DateTime day) async {
    await _daily.getByDate(petId, day);
    return _daily.fetchLocal(petId, day);
  }

  /// 서버 기록을 다시 받는다. 실패하면 보던 기록을 그대로 둔다.
  Future<void> refresh() async {
    final petId = state.valueOrNull?.pet?.id;
    if (petId != null) await _refresh(petId);
  }

  Future<void> _refresh(String petId) => Future.wait([
        _orKeep(() async {
          final records = await _fetchWeights(petId);
          _show(petId, (s) => s._with(weights: WeightHistory(records, true)));
        }),
        _orKeep(() async {
          final meals = await _meals.fetchRecent(petId: petId);
          _show(petId, (s) => s._with(meals: MealHistory(meals)));
        }),
        _orKeep(() async {
          final today = ref.read(todayProvider);
          final progress = await _fetchProgress(petId, today);
          _show(
            petId,
            (s) => s.today == today ? s._with(progress: progress) : s,
          );
        }),
      ]);

  /// 그사이 새를 바꿨으면 버린다.
  void _show(String petId, RecordsHomeState Function(RecordsHomeState) change) {
    final current = state.valueOrNull;
    if (current?.pet?.id == petId) state = AsyncData(change(current!));
  }

  /// 서버에서 못 받으면 있던 것을 그대로 둔다. 한쪽이 실패해도 다른 쪽은 보여 준다.
  Future<void> _orKeep(Future<void> Function() load) async {
    try {
      await load();
    } catch (e) {
      if (kDebugMode) debugPrint('[RecordsHome] fetch failed: $e');
    }
  }
}

/// 다른 화면이 기록 탭에 부탁하는 일.
enum RecordsTask {
  /// 체중 시트를 연다.
  weigh,

  /// 오늘 남은 첫 단계의 시트를 연다.
  nextStep,

  /// 주간 요약 알림의 그래프를 펼친다. 오늘 체중을 재지 않았어도 잠기지 않는다.
  graph,
}

/// 기록 탭이 [petId]를 보여 주면 바로 할 일. 하고 나면 비운다.
///
/// [entryPoint]는 이용 통계에 남기는 입력의 시작점이다.
typedef RecordsRequest = ({
  String petId,
  RecordsTask task,
  String entryPoint,
});

final recordsRequestProvider = StateProvider<RecordsRequest?>((ref) => null);

final recordsHomeViewModelProvider =
    AsyncNotifierProvider<RecordsHomeViewModel, RecordsHomeState>(
      RecordsHomeViewModel.new,
    );
