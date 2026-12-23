import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/pet.dart';
import 'bird_registration_view_model.dart';

/// 화면에 보일 종 이름. 없으면 null이다.
///
/// 등록할 때의 앱 언어로 저장된 이름이 있어도, 품종 표에서 고른 종이면 지금 앱 언어의
/// 이름을 쓴다. 목록을 받지 못했거나 직접 적은 종이면 저장된 글자 그대로다.
extension BreedNames on WidgetRef {
  String? watchBreedName(Pet pet) =>
      watch(breedNameProvider((id: pet.breedId, saved: pet.breed)));
}

final breedNameProvider = Provider.autoDispose
    .family<String?, ({String? id, String? saved})>((ref, breed) {
  if (breed.id != null) {
    for (final known in ref.watch(breedListProvider).valueOrNull ?? const []) {
      if (known.id == breed.id) return known.displayName as String;
    }
  }
  return breed.saved == '' ? null : breed.saved;
});
