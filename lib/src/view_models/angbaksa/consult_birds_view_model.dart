import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/pet.dart';
import '../pet/active_pet_view_model.dart';
import '../pet/pet_list_view_model.dart';

/// 대화 하나에 연결하는 새의 최대 수.
const int maxConsultBirds = 2;

/// 앵박사와 이야기할 새. 새가 있으면 [selected]는 한두 마리이고 [all]의 순서를 따른다.
@immutable
class ConsultBirds {
  const ConsultBirds({
    this.all = const [],
    this.selected = const [],
    this.known = true,
  });

  final List<Pet> all;
  final List<Pet> selected;

  /// false면 새가 있는지 아직 모른다. [all]이 비었어도 새가 없다고 말하지 않는다.
  final bool known;

  List<String> get selectedIds => [for (final bird in selected) bird.id];
}

/// 상담할 새 고르기. 여기서 골라도 앱의 활성 새는 바뀌지 않는다.
///
/// 활성 새로 시작하고, 다른 탭에서 활성 새를 바꾸면 그 새로 바뀐다. 이미 고른 새로
/// 바뀐 것이면 고른 두 마리를 그대로 둔다.
class ConsultBirdsViewModel extends Notifier<ConsultBirds> {
  String? _activeId;
  List<String> _ids = const [];

  @override
  ConsultBirds build() {
    final active = ref.watch(activePetViewModelProvider).valueOrNull;
    final listAsync = ref.watch(petListViewModelProvider);
    final pets = listAsync.valueOrNull ?? const <Pet>[];

    if (active?.id != _activeId) {
      _activeId = active?.id;
      if (active == null) {
        _ids = const [];
      } else if (!_ids.contains(active.id)) {
        _ids = [active.id];
      }
    }

    // 목록을 못 읽었어도(오프라인) 활성 새와는 이야기할 수 있다.
    final all = [
      ...pets,
      if (active != null && pets.every((p) => p.id != active.id)) active,
    ];
    return _state(
      all,
      known: all.isNotEmpty || listAsync is AsyncData<List<Pet>>,
    );
  }

  /// 고르거나 뺀다. 이미 [maxConsultBirds]마리라서 더 고르지 못했으면 false.
  /// 마지막 한 마리는 빠지지 않는다.
  bool toggle(String petId) {
    final ids = state.selectedIds; // 지운 새는 빠진 목록이다.
    if (ids.contains(petId)) {
      if (ids.length > 1) _ids = [...ids]..remove(petId);
    } else if (ids.length < maxConsultBirds) {
      _ids = [...ids, petId];
    } else {
      return false;
    }
    state = _state(state.all);
    return true;
  }

  ConsultBirds _state(List<Pet> all, {bool known = true}) {
    var selected = [
      for (final bird in all)
        if (_ids.contains(bird.id)) bird,
    ];
    if (selected.isEmpty) selected = all.take(1).toList();
    return ConsultBirds(all: all, selected: selected, known: known);
  }
}

final consultBirdsViewModelProvider =
    NotifierProvider<ConsultBirdsViewModel, ConsultBirds>(
  ConsultBirdsViewModel.new,
);
