import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' show ClientException;

import '../models/pet.dart';
import '../models/pet_birth.dart';
import '../services/pet/bird_local_data.dart';
import '../services/pet/pet_service.dart';
import '../services/pet/pet_local_cache_service.dart';
import '../services/sync/sync_service.dart';

/// 연결이 끊겨 활성 새를 서버에 알리지 못했다.
class ActivePetNotSent implements Exception {}

/// Pet 도메인 Repository — ViewModel이 의존하는 단일 데이터 접근 지점.
///
/// ViewModel은 이 인터페이스만 바라보고 `PetService` / `PetLocalCacheService` 구현을
/// 직접 알지 못한다. 테스트에서는 Mock Repository를 주입하여 ViewModel만
/// 단위 테스트할 수 있다.
abstract class PetRepository {
  Future<List<Pet>> getMyPets({bool forceRefresh = false});
  Future<Pet?> getActivePet({bool forceRefresh = false});

  /// 생일은 [birth]로 준다. 같은 [id]로 다시 부르면 서버에는 한 마리만 있고 마지막 값이 남는다.
  Future<Pet> createPet({
    required String id,
    required String name,
    required String species,
    String? breed,
    String? breedId,
    DateTime? birthDate,
    PetBirth? birth,
    String? gender,
    String? growthStage,
    double? weight,
    DateTime? adoptionDate,
    String? profileImageUrl,
  });

  /// 준 값만 바꾼다. 생일은 [birth]로 준다.
  Future<Pet> updatePet({
    required String petId,
    String? name,
    String? species,
    String? breed,
    String? breedId,
    bool updateBreedFields = false,
    DateTime? birthDate,
    PetBirth? birth,
    String? gender,
    String? growthStage,
    double? weight,
    DateTime? adoptionDate,
    bool clearAdoptionDate = false,
    String? profileImageUrl,
  });

  /// 서버에서 지우고, 지웠다는 답을 받으면 이 휴대폰에 남은 그 새의 것도 치운다.
  /// 서버가 지우지 못했으면 아무것도 치우지 않고 예외를 던진다.
  Future<void> deletePet(String petId);

  /// 연결이 끊겨 보내지 못하면 [ActivePetNotSent].
  Future<void> setActivePet(String petId);

  /// 로컬 캐시(영속)에 upsert — 활성 펫 지정 포함.
  Future<void> upsertLocalCache(Pet pet, {bool setActive = true});

  /// 로컬 캐시에서 펫 제거.
  Future<void> removeLocalCache(String petId);

  /// 로컬 캐시 펫 목록(삭제 후 남은 펫 판단 등에 사용).
  Future<List<Pet>> getLocalPets();
}

/// 기본 구현 — 기존 `PetService` + `PetLocalCacheService`를 래핑한다.
class PetRepositoryImpl implements PetRepository {
  PetRepositoryImpl({
    PetService? service,
    PetLocalCacheService? cache,
    SyncService? sync,
  })  : _service = service ?? PetService.instance,
        _cache = cache ?? PetLocalCacheService.instance,
        _sync = sync ?? SyncService.instance;

  final PetService _service;
  final PetLocalCacheService _cache;
  final SyncService _sync;

  @override
  Future<List<Pet>> getMyPets({bool forceRefresh = false}) =>
      _service.getMyPets(forceRefresh: forceRefresh);

  @override
  Future<Pet?> getActivePet({bool forceRefresh = false}) =>
      _service.getActivePet(forceRefresh: forceRefresh);

  @override
  Future<Pet> createPet({
    required String id,
    required String name,
    required String species,
    String? breed,
    String? breedId,
    DateTime? birthDate,
    PetBirth? birth,
    String? gender,
    String? growthStage,
    double? weight,
    DateTime? adoptionDate,
    String? profileImageUrl,
  }) {
    return _service.createPet(
      id: id,
      name: name,
      species: species,
      breed: breed,
      breedId: breedId,
      birthDate: birthDate,
      birth: birth,
      gender: gender,
      growthStage: growthStage,
      weight: weight,
      adoptionDate: adoptionDate,
      profileImageUrl: profileImageUrl,
    );
  }

  @override
  Future<Pet> updatePet({
    required String petId,
    String? name,
    String? species,
    String? breed,
    String? breedId,
    bool updateBreedFields = false,
    DateTime? birthDate,
    PetBirth? birth,
    String? gender,
    String? growthStage,
    double? weight,
    DateTime? adoptionDate,
    bool clearAdoptionDate = false,
    String? profileImageUrl,
  }) {
    return _service.updatePet(
      petId: petId,
      name: name,
      species: species,
      breed: breed,
      breedId: breedId,
      updateBreedFields: updateBreedFields,
      birthDate: birthDate,
      birth: birth,
      gender: gender,
      growthStage: growthStage,
      weight: weight,
      adoptionDate: adoptionDate,
      clearAdoptionDate: clearAdoptionDate,
      profileImageUrl: profileImageUrl,
    );
  }

  @override
  Future<void> deletePet(String petId) async {
    // 서버는 지우는 순간까지 받은 체중으로 연속 기록을 남긴다. 아직 못 보낸 저장과
    // 삭제를 먼저 보내야 오늘이 빠지거나 손으로 지운 날이 남지 않는다.
    if (_sync
        .getPendingItems(SyncService.weightMeasurementType, petId)
        .isNotEmpty) {
      await _sync
          .processQueue()
          .timeout(const Duration(seconds: 5), onTimeout: () {});
    }
    await _service.deletePet(petId);
    await BirdLocalData.erase(petId);
  }

  @override
  Future<void> setActivePet(String petId) async {
    try {
      await _service.setActivePet(petId);
    } on SocketException {
      throw ActivePetNotSent();
    } on ClientException {
      throw ActivePetNotSent();
    } on TimeoutException {
      throw ActivePetNotSent();
    }
  }

  @override
  Future<void> upsertLocalCache(Pet pet, {bool setActive = true}) {
    return _cache.upsertPet(
      PetProfileCache(
        id: pet.id,
        name: pet.name,
        species: pet.breed ?? pet.species,
        gender: pet.gender,
        birthDate: pet.birthDate,
      ),
      setActive: setActive,
    );
  }

  @override
  Future<void> removeLocalCache(String petId) => _cache.removePet(petId);

  @override
  Future<List<Pet>> getLocalPets() async {
    final cached = await _cache.getPets();
    return cached.map(_petFromCache).toList();
  }

  /// `PetProfileCache` → `Pet` 최소 매핑.
  ///
  /// 로컬 캐시에는 id/name/species/gender/birthDate만 저장되므로 나머지 필드는
  /// 더미 값(userId='', createdAt/updatedAt=now)으로 채운다. 남은 펫 판단이나
  /// 오프라인 폴백 표시용으로만 쓰이고 서버에 재전송되지 않는다.
  Pet _petFromCache(PetProfileCache c) {
    final now = DateTime.now();
    return Pet(
      id: c.id,
      userId: '',
      name: c.name,
      species: c.species ?? '',
      gender: c.gender,
      birthDate: c.birthDate,
      createdAt: now,
      updatedAt: now,
    );
  }
}
