import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/breed_standard.dart';
import '../../models/pet.dart';
import 'bird_registration_view_model.dart';

/// 화면에 보일 종 이름. 없으면 null이다.
///
/// 등록할 때의 앱 언어로 저장된 이름이 있어도, 품종 표에서 고른 종이면 지금 앱 언어의
/// 이름을 쓴다. 목록을 받지 못했거나 직접 적은 종이면 저장된 글자 그대로다.
extension BreedNames on WidgetRef {
  String? watchBreedName(Pet pet) =>
      watch(breedNameProvider((
        id: pet.breedId,
        saved: pet.breed,
        l10n: AppLocalizations.of(context),
      )));
}

extension BreedLabel on BreedStandard {
  /// 앱 언어로 적은 종 이름. 서버의 이름은 형태가 영어다(`사랑앵무 (exhibition)`).
  String nameIn(AppLocalizations l10n) => switch (breedVariant) {
        'standard' => baseName,
        'exhibition' => l10n.birdRegister_speciesExhibition(baseName),
        _ => displayName,
      };
}

final breedNameProvider = Provider.autoDispose
    .family<String?, ({String? id, String? saved, AppLocalizations l10n})>((ref, breed) {
  if (breed.id != null) {
    for (final known
        in ref.watch(breedListProvider).valueOrNull ?? const <BreedStandard>[]) {
      if (known.id == breed.id) return known.nameIn(breed.l10n);
    }
  }
  return breed.saved == '' ? null : breed.saved;
});
