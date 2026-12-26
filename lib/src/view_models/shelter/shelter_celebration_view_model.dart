import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/weight_history.dart';
import '../../providers/repository_providers.dart';
import '../pet/pet_list_view_model.dart';

/// 쉼터가 잰 그날 첫 체중을 기록 탭에서 처음 볼 때 한 번 축하한다. 손으로 저장한 것은
/// 저장할 때 축하하므로 여기서는 하지 않는다.
class ShelterCelebrationViewModel extends Notifier<void> {
  @override
  void build() {}

  /// 이 새의 오늘([day]) 체중을 보여 준 뒤 부른다. 축하하지 않으면 null이다.
  ///
  /// [gained]는 `+1`도 보일지다. 하루에 한 번이라, 다른 새로 이미 늘었으면 false다.
  Future<({bool gained})?> firstSeen(
    String petId,
    WeightHistory weights,
    DateTime day,
  ) async {
    final shelter = ref.read(shelterRepositoryProvider);
    try {
      if (await shelter.sawFirstWeight(petId, day)) return null;
      await shelter.rememberFirstWeight(petId, day);
      if (_weighedByHand(weights, day)) return null;

      final pets = ref.read(petListViewModelProvider).valueOrNull ?? const [];
      for (final pet in pets.where((pet) => pet.id != petId)) {
        if (await shelter.sawFirstWeight(pet.id, day) ||
            _weighedByHand(
              WeightHistory(
                await ref
                    .read(weightRepositoryProvider)
                    .fetchLocal(petId: pet.id),
              ),
              day,
            )) {
          return (gained: false);
        }
      }
      return (gained: true);
    } catch (e) {
      if (kDebugMode) debugPrint('[Shelter] celebration skipped: $e');
      return null;
    }
  }

  static bool _weighedByHand(WeightHistory weights, DateTime day) =>
      weights.allOn(day).any((record) => !record.isShelter);
}

final shelterCelebrationViewModelProvider =
    NotifierProvider<ShelterCelebrationViewModel, void>(
      ShelterCelebrationViewModel.new,
    );
