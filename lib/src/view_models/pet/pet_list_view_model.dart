import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/pet.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/pet_repository.dart';
import '../base/async_view_model.dart';
import '../base/user_scoped.dart';

/// 내 펫 목록 ViewModel.
///
/// View: `ProfileScreen`(펫 목록 섹션) · `SplashScreen`(초기 라우팅 판단)
/// Repository: `PetRepository`
class PetListViewModel extends AsyncViewModel<List<Pet>>
    with UserScoped<List<Pet>> {
  PetRepository get _repo => ref.read(petRepositoryProvider);

  @override
  Future<List<Pet>> build() => _repo.getMyPets();

  /// 서버에서 강제 재조회.
  Future<void> refresh() => runLoad(() => _repo.getMyPets(forceRefresh: true));
}

final petListViewModelProvider =
    AsyncNotifierProvider<PetListViewModel, List<Pet>>(PetListViewModel.new);
