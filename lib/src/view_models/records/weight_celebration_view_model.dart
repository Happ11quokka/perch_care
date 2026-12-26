import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/weight_history.dart';
import '../../providers/repository_providers.dart';
import '../../providers/today_provider.dart';
import '../../theme/durations.dart';
import '../pet/active_pet_view_model.dart';
import '../pet/pet_list_view_model.dart';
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
  void savedByHand(String petId) => _start(
    WeightCelebration(
      petId: petId,
      savedByHand: true,
      gained: ref.read(streakViewModelProvider).valueOrNull?.justCounted ?? false,
    ),
  );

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
      final byHand = _weighedByHand(weights, today);
      // 남긴 뒤에 읽다가 실패하면 그날의 축하를 잃는다. 먼저 다 읽는다.
      final gained = !byHand && !await _countedByOthers(petId, today);
      await shelter.rememberFirstWeight(petId, today);
      if (!byHand) {
        _start(
          WeightCelebration(petId: petId, savedByHand: false, gained: gained),
        );
        if (gained) {
          await ref.read(streakViewModelProvider.notifier).shelterWeightSeen();
        }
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

  /// `+1`은 하루에 한 번이다. 다른 새의 오늘 체중으로 이미 늘었는지.
  Future<bool> _countedByOthers(String petId, DateTime day) async {
    final shelter = ref.read(shelterRepositoryProvider);
    final weights = ref.read(weightRepositoryProvider);
    final pets = ref.read(petListViewModelProvider).valueOrNull ?? const [];
    for (final pet in pets.where((pet) => pet.id != petId)) {
      if (await shelter.sawFirstWeight(pet.id, day) ||
          _weighedByHand(
            WeightHistory(await weights.fetchLocal(petId: pet.id)),
            day,
          )) {
        return true;
      }
    }
    return false;
  }

  static bool _weighedByHand(WeightHistory weights, DateTime day) =>
      weights.allOn(day).any((record) => !record.isShelter);
}

final weightCelebrationViewModelProvider =
    NotifierProvider<WeightCelebrationViewModel, WeightCelebration?>(
      WeightCelebrationViewModel.new,
    );
