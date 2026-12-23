import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/pet.dart';
import '../../providers/repository_providers.dart';
import '../../repositories/pet_repository.dart';
import '../base/async_view_model.dart';
import '../base/user_scoped.dart';
import 'pet_list_view_model.dart';

/// 활성 펫(Active Pet) ViewModel — 앱 전역 SSOT.
///
/// - View: 홈/프로필/기록 등 거의 모든 화면이 `ref.watch(activePetViewModelProvider)`로 구독
/// - 건강 상태 등 파생 상태는 이 provider를 watch 하여 자동 재계산
class ActivePetViewModel extends AsyncViewModel<Pet?> with UserScoped<Pet?> {
  PetRepository get _repo => ref.read(petRepositoryProvider);

  /// 고른 새. 서버가 받으면 null이 된다. 연결이 끊겨 못 보냈으면 남아서, 앱을 켜 둔
  /// 동안에는 다시 읽어도 이 새를 지킨다.
  String? _chosen;

  /// 고른 새를 서버에 보내는 중이다. 그동안 다른 새를 고르면 이어서 보낸다.
  bool _sending = false;

  /// 로그인한 사용자가 바뀔 때마다 늘어난다. 앞 사람의 새를 되돌려 놓지 않기 위해서다.
  int _session = 0;

  @override
  Future<Pet?> build() => _load();

  /// 강제 새로고침 — 펫 정보 수정 직후 사용.
  Future<void> refresh() => runLoad(() => _load(forceRefresh: true));

  @override
  void forget() {
    _session++;
    _chosen = null;
    _sending = false;
    super.forget();
  }

  Future<Pet?> _load({bool forceRefresh = false}) async {
    final active = await _repo.getActivePet(forceRefresh: forceRefresh);
    if (_chosen == null || active == null || active.id == _chosen) return active;
    final pets = await _repo.getMyPets(forceRefresh: forceRefresh);
    return pets.where((pet) => pet.id == _chosen).firstOrNull ?? active;
  }

  /// 활성 펫 전환 — 낙관적 업데이트.
  ///
  /// 목록이나 기기에 있는 새면 서버를 기다리지 않고 바로 보여 준다. 그 뒤 서버에 보내고
  /// 다시 읽어 확정한다. 실패하면 서버가 마지막으로 받은 새로 되돌린다(AsyncError + 이전
  /// 값 유지). 연결이 끊겨 못 보냈으면 되돌리지 않는다 — 오프라인에서도 다음 새를 기록할
  /// 수 있어야 한다. 보내는 중에 다시 고르면 마지막에 고른 새가 남는다.
  Future<void> switchPet(String petId) async {
    if ((_chosen ?? state.valueOrNull?.id) == petId) return;
    _chosen = petId;
    var confirmed = state;
    if (_findPetLocally(petId) case final pet?) state = AsyncData(pet);
    if (_sending) return;

    _sending = true;
    final session = _session;
    bool isCurrent(String id) => session == _session && _chosen == id;
    try {
      while (session == _session && _chosen != null) {
        final id = _chosen!;
        final pet = _findPetLocally(id) ?? await _findPetInCache(id);
        if (!isCurrent(id)) continue;
        state = pet == null
            ? AsyncValue<Pet?>.loading().copyWithPrevious(state)
            : AsyncData(pet);
        try {
          await _repo.setActivePet(id);
          if (pet != null) confirmed = AsyncData(pet);
          if (!isCurrent(id)) continue;
          final fresh = await _repo.getActivePet(forceRefresh: true);
          if (!isCurrent(id)) continue;
          _chosen = null;
          // 다시 읽지 못해 앞의 새가 왔어도 서버는 이미 바꿨다.
          state = AsyncData(fresh?.id == id ? fresh : pet ?? fresh);
        } catch (e, st) {
          if (!isCurrent(id)) continue;
          if (pet != null && e is ActivePetNotSent) {
            // 앱을 다시 켜도 이 새에서 이어지게 기기에만 남긴다.
            await _repo.upsertLocalCache(pet);
            if (isCurrent(id)) return;
            continue;
          }
          _chosen = null;
          // AsyncNotifier의 state setter는 대입값을 '현재 state'와 병합하므로,
          // 고른 새가 남지 않도록 먼저 되돌린 뒤 에러를 얹는다.
          state = confirmed;
          state = AsyncError<Pet?>(e, st).copyWithPrevious(confirmed);
        }
      }
    } finally {
      if (session == _session) _sending = false;
    }
  }

  /// 방금 등록한 [pet]을 지금 새로 보여 준다. 서버는 등록하면서 이미 활성으로 바꿨다.
  ///
  /// 전에 고르고 못 보낸 새는 잊는다. 보내는 중이었으면 이 새를 이어서 보내, 늦게
  /// 도착한 요청이 서버의 활성 새를 되돌려도 이 새로 끝난다.
  void showRegistered(Pet pet) {
    _chosen = _sending ? pet.id : null;
    state = AsyncData(pet);
    ref.invalidateSelf();
  }

  /// 펫 목록 provider가 이미 들고 있는 전체 Pet 객체에서 동기 조회.
  Pet? _findPetLocally(String petId) {
    final pets = ref.read(petListViewModelProvider).valueOrNull;
    if (pets == null) return null;
    for (final pet in pets) {
      if (pet.id == petId) return pet;
    }
    return null;
  }

  /// 로컬 영속 캐시 폴백 — 목록 provider가 아직 로드 전인 화면(체중 탭 등)용.
  Future<Pet?> _findPetInCache(String petId) async {
    try {
      final pets = await _repo.getLocalPets();
      for (final pet in pets) {
        if (pet.id == petId) return pet;
      }
    } catch (_) {/* 캐시 조회 실패는 낙관적 단계만 스킵 */}
    return null;
  }

  /// 새 삭제. 서버가 지우지 못했으면 예외를 던지고 아무것도 바꾸지 않는다.
  ///
  /// 다른 새를 보고 있었으면 그 새 그대로다. 보던 새를 지웠으면 서버가 활성으로 바꾼
  /// 새로 가고, 남은 새가 없으면 null이 된다.
  Future<void> deletePet(String petId) async {
    await _repo.deletePet(petId);
    await _repo.removeLocalCache(petId);
    List<Pet> remaining;
    try {
      remaining = await _repo.getMyPets(forceRefresh: true);
    } catch (_) {
      // 기기에는 한 번이라도 활성이었던 새만 있다. 보고 있던 목록이 더 온전하다.
      final shown = ref.read(petListViewModelProvider).valueOrNull;
      remaining = shown?.where((pet) => pet.id != petId).toList() ??
          await _repo.getLocalPets();
    }
    ref.invalidate(petListViewModelProvider);

    if (_chosen == petId) _chosen = null;
    final active = state.valueOrNull;
    if (active != null && active.id != petId) return;
    if (remaining.isEmpty) {
      state = const AsyncData(null);
      return;
    }
    final next =
        remaining.firstWhere((p) => p.isActive, orElse: () => remaining.first);
    await _repo.upsertLocalCache(next);
    state = AsyncData(next);
  }
}

final activePetViewModelProvider =
    AsyncNotifierProvider<ActivePetViewModel, Pet?>(ActivePetViewModel.new);

/// 활성 펫의 '화면 표시 내용' select 키.
///
/// 파생 ViewModel(home/weight_detail 등)이
/// `ref.watch(activePetViewModelProvider.select(activePetContentKey))`로 구독하면:
/// - runLoad의 AsyncLoading 재발행(내용 불변)에는 재빌드하지 않음
///   → 펫 전환 1회당 구 펫 대상 낭비 리로드 제거
/// - 펫 전환(id 변경)·프로필 수정(name 등 변경) 시에만 정확히 1회 재로드
///
/// Pet의 `==`는 id 기반이라 Pet 객체 자체를 select 키로 쓰면 프로필 수정이
/// 전파되지 않는다 — 표시에 영향을 주는 필드를 record로 펼쳐 비교한다.
({
  String id,
  String name,
  String? breed,
  DateTime? birthDate,
  String? gender,
  double? weight,
  String? profileImageUrl,
  DateTime updatedAt,
})? activePetContentKey(AsyncValue<Pet?> async) {
  final pet = async.valueOrNull;
  if (pet == null) return null;
  return (
    id: pet.id,
    name: pet.name,
    breed: pet.breed,
    birthDate: pet.birthDate,
    gender: pet.gender,
    weight: pet.weight,
    profileImageUrl: pet.profileImageUrl,
    updatedAt: pet.updatedAt,
  );
}
