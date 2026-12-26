import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_feature.dart';
import '../../models/weight_history.dart';
import '../../providers/repository_providers.dart';
import '../../providers/today_provider.dart';
import '../../theme/durations.dart';
import '../feature_switch/feature_switch_view_model.dart';
import '../pet/active_pet_view_model.dart';
import '../streak/streak_view_model.dart';
import 'records_home_view_model.dart';

/// 기록 탭이 지금 축하하는 오늘 체중. 있는 동안 새가 반짝인다.
@immutable
class WeightCelebration {
  const WeightCelebration({
    required this.petId,
    required this.savedByHand,
    required this.gained,
  });

  final String petId;

  /// 보호자가 저장했는지. 아니면 쉼터가 잰 것이다.
  final bool savedByHand;

  /// 이 체중으로 연속 기록이 하루 늘어 `+1`도 보일지.
  final bool gained;
}

/// 오늘 체중의 축하. 축하하지 않으면 null이다.
///
/// 다음 단계를 이 휴대폰에서 저장하거나 건너뛸 때([finish]), 보는 새나 날이 바뀔 때, 오늘
/// 체중이 없어질 때 끝난다. 서버에서 뒤늦게 온 기록으로는 끝나지 않는다. 남은 단계가
/// 없으면 잠시 뒤 스스로 끝난다.
class WeightCelebrationViewModel extends Notifier<WeightCelebration?> {
  Timer? _ending;

  /// 오늘 체중을 봤다고 마지막으로 남긴(남기는 중인) 새와 날.
  (String, DateTime)? _seen;

  @override
  WeightCelebration? build() {
    ref.watch(todayProvider.select((day) => day));
    ref.watch(activePetViewModelProvider.select((pet) => pet.valueOrNull?.id));
    ref.listen(
      recordsHomeViewModelProvider,
      (before, after) => _follow(before?.valueOrNull, after.valueOrNull),
    );
    ref.onDispose(() => _ending?.cancel());
    return null;
  }

  /// 기록 탭에서 [petId]의 오늘 체중을 저장했다.
  Future<void> savedByHand(String petId) async {
    var gained =
        ref.read(streakViewModelProvider).valueOrNull?.justCounted ?? false;
    if (ref.read(featureEnabledProvider(AppFeature.shelter))) {
      // 쉼터가 다른 새를 먼저 쟀으면 저장해도 연속 기록이 늘지 않는다. 그래도 오늘의
      // 축하를 아직 보지 않았으면 지금 한다.
      try {
        gained = await ref.read(streakViewModelProvider.notifier).celebrateToday();
      } catch (e) {
        if (kDebugMode) debugPrint('[WeightCelebration] not shared: $e');
      }
    }
    _start(WeightCelebration(petId: petId, savedByHand: true, gained: gained));
  }

  bool hasSeen(String petId, DateTime day) => _seen == (petId, day);

  /// [petId]의 [today] 체중을 봤다고 이 휴대폰에 남기고, 쉼터가 잰 그날 첫 체중이면
  /// 축하한다. 손으로 저장한 것은 저장할 때 축하하므로 남기기만 한다.
  ///
  /// 읽거나 남기지 못하면 [hasSeen]이 다시 false가 된다. 또 부르면 다시 해 본다.
  Future<void> markSeen(
    String petId,
    WeightHistory weights,
    DateTime today,
  ) async {
    if (hasSeen(petId, today)) return;
    _seen = (petId, today);
    final shelter = ref.read(shelterRepositoryProvider);
    try {
      if (await shelter.sawFirstWeight(petId, today)) return;
      final byHand = weights.allOn(today).any((record) => !record.isShelter);
      // 봤다고 먼저 남기면, 축하를 준비하다 실패했을 때 그날 다시 하지 못한다.
      final gained = !byHand &&
          await ref.read(streakViewModelProvider.notifier).celebrateToday();
      await shelter.rememberFirstWeight(petId, today);
      if (!byHand) {
        _start(
          WeightCelebration(petId: petId, savedByHand: false, gained: gained),
        );
      }
    } catch (e) {
      _seen = null;
      if (kDebugMode) debugPrint('[WeightCelebration] not marked: $e');
    }
  }

  void finish() {
    _ending?.cancel();
    _ending = null;
    state = null;
  }

  void _start(WeightCelebration celebration) {
    finish();
    state = celebration;
    _follow(null, ref.read(recordsHomeViewModelProvider).valueOrNull);
  }

  void _follow(RecordsHomeState? before, RecordsHomeState? after) {
    final petId = state?.petId;
    if (petId == null || after?.pet?.id != petId) return;
    if (!after!.weighedToday) {
      // 방금 저장한 체중이 아직 화면에 없는 것과 지운 것을 구분한다.
      if (before?.pet?.id == petId && before!.weighedToday) finish();
    } else if (after.nextStep == null) {
      _ending ??= Timer(AppDurations.celebrationDisplay, finish);
    }
  }
}

final weightCelebrationViewModelProvider =
    NotifierProvider<WeightCelebrationViewModel, WeightCelebration?>(
      WeightCelebrationViewModel.new,
    );
