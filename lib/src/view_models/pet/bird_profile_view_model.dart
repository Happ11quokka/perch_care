import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/health_state.dart';
import '../../models/pet.dart';
import '../../models/pet_birth.dart';
import '../../providers/repository_providers.dart';
import '../../providers/service_providers.dart';
import '../../providers/today_provider.dart';
import '../../repositories/health_state_repository.dart';
import '../../services/analytics/analytics_service.dart';
import '../../services/storage/local_image_storage_service.dart';
import '../angbaksa/bird_today_view_model.dart';
import '../health_state/health_state_view_model.dart';
import '../records/records_calendar_view_model.dart';
import '../records/records_home_view_model.dart';
import '../shelter/shelter_readings_view_model.dart';
import '../shelter/shelters_view_model.dart';
import '../streak/streak_view_model.dart';
import 'active_pet_view_model.dart';
import 'bird_registration_view_model.dart';
import 'pet_list_view_model.dart';

/// 새 사진. 서버에 올릴 곳이 없어 이 휴대폰에만 있다. 인자는 새 ID다.
class BirdPhotoViewModel
    extends AutoDisposeFamilyAsyncNotifier<Uint8List?, String> {
  LocalImageStorageService get _images =>
      ref.read(localImageStorageServiceProvider);

  @override
  Future<Uint8List?> build(String arg) =>
      _images.getImage(ownerType: ImageOwnerType.petProfile, ownerId: arg);

  Future<void> save(Uint8List bytes) async {
    await _images.saveImage(
      ownerType: ImageOwnerType.petProfile,
      ownerId: arg,
      imageBytes: bytes,
    );
    state = AsyncData(bytes);
  }
}

final birdPhotoViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<BirdPhotoViewModel, Uint8List?, String>(BirdPhotoViewModel.new);

/// 오늘 고른 기운. 아직 이것을 넣고 계산하지 않은 건강 상태를 가리는 데 쓴다.
final birdMoodTodayProvider = FutureProvider.autoDispose
    .family<String?, String>((ref, petId) async {
      final today = ref.watch(todayProvider.select((day) => day));
      ref.watch(birdTodayViewModelProvider(petId));
      final progress = await ref
          .read(dailyRecordRepositoryProvider)
          .fetchLocal(petId, today);
      return progress.note?.mood;
    });

/// 정보 수정 화면의 값.
@immutable
class BirdInfo {
  const BirdInfo({
    required this.name,
    required this.species,
    required this.birth,
    required this.adoptionDate,
    required this.gender,
  });

  factory BirdInfo.of(Pet pet) {
    // species에는 적은 종 이름이 있거나, 종을 모른다는 뜻의 두 값 중 하나가 있다.
    final typed = pet.breed ?? pet.species;
    return BirdInfo(
      name: pet.name,
      species: switch (pet.breedId) {
        final id? => KnownBreed(id, typed),
        null when const {'', 'bird', 'default'}.contains(typed) =>
          const UnknownSpecies(),
        null => TypedSpecies(typed),
      },
      birth: pet.birth,
      adoptionDate: pet.adoptionDate,
      gender: pet.gender ?? 'unknown',
    );
  }

  final String name;
  final SpeciesAnswer species;

  /// 모르면 null. 한번 적은 생일은 비울 수 없고 바꾸기만 한다.
  final PetBirth? birth;
  final DateTime? adoptionDate;

  /// `male`, `female`, `unknown`.
  final String gender;

  /// 태어나기 전에 가족이 되었다고 적었다.
  bool get adoptedBeforeBirth {
    final adopted = adoptionDate;
    return adopted != null && (birth?.isAfter(adopted) ?? false);
  }

  bool get canSave => name.trim().isNotEmpty && !adoptedBeforeBirth;

  BirdInfo copyWith({
    String? name,
    SpeciesAnswer? species,
    PetBirth? birth,
    DateTime? Function()? adoptionDate,
    String? gender,
  }) => BirdInfo(
    name: name ?? this.name,
    species: species ?? this.species,
    birth: birth ?? this.birth,
    adoptionDate: adoptionDate == null ? this.adoptionDate : adoptionDate(),
    gender: gender ?? this.gender,
  );
}

/// 새 하나를 고치고 지운다. 인자는 새 ID다. 활성 새가 아니어도 된다.
class BirdProfileViewModel extends AutoDisposeFamilyNotifier<void, String> {
  @override
  void build(String arg) {}

  /// [before]와 달라진 것만 보낸다. 이 화면이 모르는 값은 서버에 있던 대로 남는다.
  Future<void> save(BirdInfo before, BirdInfo after) async {
    final link = ref.keepAlive();
    try {
      final species = after.species == before.species
          ? null
          : after.species.fields;
      final adopted = after.adoptionDate;
      final adoptionChanged = adopted != before.adoptionDate;
      final name = after.name.trim();
      if (name == before.name &&
          species == null &&
          after.birth == before.birth &&
          !adoptionChanged &&
          after.gender == before.gender) {
        return; // 사진만 바꿨다. 사진은 서버에 보내지 않는다.
      }
      await ref
          .read(petRepositoryProvider)
          .updatePet(
            petId: arg,
            name: name == before.name ? null : name,
            species: species?.species,
            breed: species?.breed,
            breedId: species?.breedId,
            updateBreedFields: species != null,
            birth: after.birth == before.birth ? null : after.birth,
            adoptionDate: adoptionChanged ? adopted : null,
            clearAdoptionDate: adoptionChanged && adopted == null,
            gender: after.gender == before.gender ? null : after.gender,
          );
      ref.invalidate(petListViewModelProvider);
      ref.invalidate(activePetViewModelProvider);
      // 종과 생일이 바뀌면 체형을 볼 수 있는지도 바뀐다.
      ref.invalidate(birdTodayViewModelProvider(arg));
      ref.invalidate(healthStateViewModelProvider);
    } finally {
      link.close();
    }
  }

  /// 새의 상태를 바꾼다. null이면 앞의 상태가 [since]에 끝났다. 못 바꾸면 예외를 던진다.
  Future<void> setCare(CareState? state, DateTime since) => _mark(
    (health) => health.setCare(arg, state, since),
  );

  /// 진료받았다고 표시한다. 못 하면 예외를 던진다.
  Future<void> markVetVisit(DateTime day) =>
      _mark((health) => health.markVetVisit(arg, day));

  /// 잘못 누른 상태와 진료 표시를 거둔다. 못 하면 예외를 던진다.
  Future<void> forgetCare({DateTime? since}) =>
      _mark((health) => health.forgetCare(arg, since: since));
  Future<void> forgetVetVisit(DateTime day) =>
      _mark((health) => health.forgetVetVisit(arg, day));

  Future<void> _mark(Future<void> Function(HealthStateRepository) send) async {
    final link = ref.keepAlive();
    try {
      await send(ref.read(healthStateRepositoryProvider));
      // 앞선 판정이 남아 있으면 끝낸 알림이 그대로 보인다.
      ref.invalidate(birdTodayViewModelProvider(arg));
      ref.invalidate(healthStateViewModelProvider);
    } finally {
      link.close();
    }
  }

  /// 새와 그 기록을 모두 지운다. 지우지 못했으면 예외를 던지고 아무것도 바뀌지 않는다.
  Future<void> delete() async {
    final link = ref.keepAlive();
    try {
      await ref.read(activePetViewModelProvider.notifier).deletePet(arg);
      AnalyticsService.instance.logPetDeleted();
      if (ref.read(recordsRequestProvider)?.petId == arg) {
        ref.read(recordsRequestProvider.notifier).state = null;
      }
      ref.invalidate(birdPhotoViewModelProvider(arg));
      ref.invalidate(monthRecordsProvider);
      ref.invalidate(foodTotalsProvider);
      ref.invalidate(sheltersViewModelProvider);
      ref.invalidate(shelterQuestionsProvider);
      ref.invalidate(shelterReadingsProvider);
      // 일수는 줄지 않지만(birdDelete_streak) 새마다 마지막으로 잰 날이 함께 있다.
      ref.invalidate(streakViewModelProvider);
    } finally {
      link.close();
    }
  }
}

final birdProfileViewModelProvider = NotifierProvider.autoDispose
    .family<BirdProfileViewModel, void, String>(BirdProfileViewModel.new);
