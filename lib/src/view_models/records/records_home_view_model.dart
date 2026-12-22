import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/pet.dart';
import '../../models/weight_history.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/weight_repository.dart';
import '../pet/active_pet_view_model.dart';

/// 기록 탭 첫 화면의 상태. 새가 없으면 [pet]이 null이다.
class RecordsHomeState {
  const RecordsHomeState({
    this.pet,
    this.weights = const WeightHistory(),
    this.breedWeight,
  });

  final Pet? pet;
  final WeightHistory weights;

  /// 품종의 알맞은 체중. 첫 기록을 하는 새에게만 불러온다.
  final double? breedWeight;

  /// [day]의 체중을 입력할 때 다이얼이 시작할 값.
  WeightStart startFor(DateTime day) =>
      weights.startFor(day, breedWeight: breedWeight);
}

/// 기록 탭 첫 화면. 기기에 있는 기록을 바로 보여 주고 서버 기록은 뒤에서 받는다.
///
/// 체중을 저장하면 `WeightAddViewModel`이 이 provider를 무효화해 다시 읽는다.
class RecordsHomeViewModel extends AsyncNotifier<RecordsHomeState> {
  WeightRepository get _repo => ref.read(weightRepositoryProvider);

  @override
  Future<RecordsHomeState> build() async {
    ref.watch(activePetViewModelProvider.select(activePetContentKey));
    final pet = ref.read(activePetViewModelProvider).valueOrNull;
    if (pet == null) return const RecordsHomeState();

    var records = await _repo.fetchLocal(petId: pet.id);
    if (records.isNotEmpty) {
      // build가 끝난 뒤에 시작해야 결과가 덮이지 않는다.
      unawaited(Future(() => _refresh(pet.id)));
      return RecordsHomeState(pet: pet, weights: WeightHistory(records));
    }

    // 기기에 없으면 첫 기록인지 알 수 없으니 서버 답을 기다린다.
    try {
      records = await _repo.fetchAll(petId: pet.id);
    } catch (e) {
      if (kDebugMode) debugPrint('[RecordsHome] fetch failed: $e');
    }
    final breedId = pet.breedId;
    return RecordsHomeState(
      pet: pet,
      weights: WeightHistory(records),
      breedWeight: records.isEmpty && breedId != null
          ? await _repo.breedStartWeight(breedId)
          : null,
    );
  }

  /// 서버 기록을 다시 받는다. 실패하면 보던 기록을 그대로 둔다.
  Future<void> refresh() async {
    final petId = state.valueOrNull?.pet?.id;
    if (petId != null) await _refresh(petId);
  }

  Future<void> _refresh(String petId) async {
    try {
      final records = await _repo.fetchAll(petId: petId);
      final current = state.valueOrNull;
      if (current == null || current.pet?.id != petId) return;
      state = AsyncData(
        RecordsHomeState(
          pet: current.pet,
          weights: WeightHistory(records),
          breedWeight: current.breedWeight,
        ),
      );
    } catch (e) {
      if (kDebugMode) debugPrint('[RecordsHome] refresh failed: $e');
    }
  }
}

/// 기록 탭이 열리면 바로 체중 시트를 보여 줄 새의 ID. 시트를 열면 비운다.
final weightSheetRequestProvider = StateProvider<String?>((ref) => null);

final recordsHomeViewModelProvider =
    AsyncNotifierProvider<RecordsHomeViewModel, RecordsHomeState>(
      RecordsHomeViewModel.new,
    );
