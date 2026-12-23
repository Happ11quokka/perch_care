import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../models/breed_standard.dart';
import '../../models/pet.dart';
import '../../models/pet_birth.dart';
import '../../providers/locale_provider.dart';
import '../../providers/repository_providers.dart';
import '../../services/analytics/analytics_service.dart';
import 'active_pet_view_model.dart';
import 'pet_list_view_model.dart';

enum BirdRegistrationStep { name, species, birth, gender, done }

/// 종 질문의 답.
sealed class SpeciesAnswer {
  const SpeciesAnswer();

  /// 등록·수정 요청에 넣는 값.
  ({String species, String? breed, String? breedId}) get fields =>
      switch (this) {
        KnownBreed(:final breedId, :final label) => (
            species: 'bird',
            breed: label,
            breedId: breedId,
          ),
        TypedSpecies(:final name) => (
            species: name,
            breed: name,
            breedId: null,
          ),
        UnknownSpecies() => (species: 'bird', breed: null, breedId: null),
      };
}

/// 품종 표에서 골랐다. [label]은 화면에 보인 이름이고 앱 언어에 따라 다르다.
class KnownBreed extends SpeciesAnswer {
  const KnownBreed(this.breedId, this.label);

  final String breedId;
  final String label;

  @override
  bool operator ==(Object other) =>
      other is KnownBreed && breedId == other.breedId;

  @override
  int get hashCode => breedId.hashCode;
}

/// 표에 없어 직접 적었다.
class TypedSpecies extends SpeciesAnswer {
  const TypedSpecies(this.name);

  final String name;

  @override
  bool operator ==(Object other) => other is TypedSpecies && name == other.name;

  @override
  int get hashCode => name.hashCode;
}

/// 잘 모르겠어요.
class UnknownSpecies extends SpeciesAnswer {
  const UnknownSpecies();
}

@immutable
class BirdRegistrationState {
  const BirdRegistrationState({
    this.step = BirdRegistrationStep.name,
    this.name = '',
    this.species,
    this.birthday,
    this.roughAge,
    this.usesRoughAge = false,
    this.adoptionDate,
    this.gender,
    this.saving = false,
    this.registered,
  });

  final BirdRegistrationStep step;
  final String name;
  final SpeciesAnswer? species;

  /// 직접 고른 생일.
  final PetBirth? birthday;

  /// 생일을 모를 때 고른 나이.
  final ApproximateAge? roughAge;

  /// 나이 단계에서 대략적인 나이를 고르는 중이다. 이때는 [birthday]를 쓰지 않는다.
  final bool usesRoughAge;

  final DateTime? adoptionDate;
  final String? gender;
  final bool saving;

  /// 등록을 마친 새. [step]이 done일 때 있다.
  final Pet? registered;

  String get trimmedName => name.trim();

  PetBirth? get birth {
    if (!usesRoughAge) return birthday;
    final age = roughAge;
    return age == null ? null : PetBirth.approximate(age, DateTime.now());
  }

  /// 태어나기 전에 가족이 되었다고 적었다.
  bool get adoptedBeforeBirth {
    final adopted = adoptionDate;
    return adopted != null && (birth?.isAfter(adopted) ?? false);
  }

  /// "다음"을 누를 수 있다.
  bool get canContinue =>
      !saving &&
      switch (step) {
        BirdRegistrationStep.name => trimmedName.isNotEmpty,
        BirdRegistrationStep.species => species != null,
        BirdRegistrationStep.birth => birth != null && !adoptedBeforeBirth,
        BirdRegistrationStep.gender => gender != null,
        BirdRegistrationStep.done => false,
      };

  BirdRegistrationState copyWith({
    BirdRegistrationStep? step,
    String? name,
    SpeciesAnswer? species,
    PetBirth? birthday,
    ApproximateAge? roughAge,
    bool? usesRoughAge,
    DateTime? Function()? adoptionDate,
    String? gender,
    bool? saving,
    Pet? registered,
  }) {
    return BirdRegistrationState(
      step: step ?? this.step,
      name: name ?? this.name,
      species: species ?? this.species,
      birthday: birthday ?? this.birthday,
      roughAge: roughAge ?? this.roughAge,
      usesRoughAge: usesRoughAge ?? this.usesRoughAge,
      adoptionDate: adoptionDate == null ? this.adoptionDate : adoptionDate(),
      gender: gender ?? this.gender,
      saving: saving ?? this.saving,
      registered: registered ?? this.registered,
    );
  }
}

/// 새 등록 흐름: 이름 → 종 → 나이 → 성별 → 완료.
///
/// 답을 단계마다 모으고 마지막 단계에서 한 번에 저장한다. 어디서 들어와 어디로
/// 나가는지는 화면을 여는 쪽이 정한다.
class BirdRegistrationViewModel
    extends AutoDisposeNotifier<BirdRegistrationState> {
  /// 등록할 새의 ID. 답을 못 받아 다시 보내도 서버에 한 마리만 생긴다.
  late String _id;

  @override
  BirdRegistrationState build() {
    _id = const Uuid().v4();
    return const BirdRegistrationState();
  }

  void setName(String name) => state = state.copyWith(name: name);

  void selectSpecies(SpeciesAnswer species) =>
      state = state.copyWith(species: species);

  void setBirthday(PetBirth birthday) =>
      state = state.copyWith(birthday: birthday);

  /// 대략적인 나이를 고르는 화면과 생일을 고르는 화면을 오간다.
  void useRoughAge(bool value) => state = state.copyWith(usesRoughAge: value);

  void selectRoughAge(ApproximateAge age) =>
      state = state.copyWith(roughAge: age);

  void setAdoptionDate(DateTime? date) =>
      state = state.copyWith(adoptionDate: () => date);

  void selectGender(String gender) => state = state.copyWith(gender: gender);

  /// 다음 단계로 간다. 성별 단계에서는 저장하며, 실패하면 예외를 던지고 그 단계에
  /// 머문다.
  Future<void> next() async {
    if (!state.canContinue) return;
    if (state.step == BirdRegistrationStep.gender) {
      await _register(gender: state.gender);
    } else {
      _moveBy(1);
    }
  }

  /// 성별을 남기지 않고 등록한다.
  Future<void> skipGender() async {
    if (state.step != BirdRegistrationStep.gender || state.saving) return;
    await _register(gender: null);
  }

  /// 앞 단계로 간다. 더 돌아갈 곳이 없으면 false.
  bool back() {
    if (state.saving) return true;
    if (state.step == BirdRegistrationStep.birth && state.usesRoughAge) {
      useRoughAge(false);
      return true;
    }
    if (state.step == BirdRegistrationStep.name ||
        state.step == BirdRegistrationStep.done) {
      return false;
    }
    _moveBy(-1);
    return true;
  }

  void _moveBy(int offset) {
    state = state.copyWith(
      step: BirdRegistrationStep.values[state.step.index + offset],
    );
  }

  Future<void> _register({required String? gender}) async {
    final repo = ref.read(petRepositoryProvider);
    final (:species, :breed, :breedId) = state.species!.fields;

    // 저장하는 동안 화면이 사라져도 끝까지 마친다.
    final link = ref.keepAlive();
    state = state.copyWith(saving: true);
    try {
      final pet = await repo.createPet(
        id: _id,
        name: state.trimmedName,
        species: species,
        breed: breed,
        breedId: breedId,
        birth: state.birth,
        gender: gender,
        adoptionDate: state.adoptionDate,
      );
      try {
        await repo.upsertLocalCache(pet);
      } catch (e) {
        // 서버에는 등록됐다. 실패로 알리면 같은 새를 한 번 더 등록하게 된다.
        debugPrint('[BirdRegistration] local cache failed: $e');
      }
      AnalyticsService.instance.logPetRegistered(switch (state.species!) {
        KnownBreed(:final label) => label,
        TypedSpecies() => 'other',
        UnknownSpecies() => 'unknown',
      });
      ref.invalidate(petListViewModelProvider);
      ref.read(activePetViewModelProvider.notifier).showRegistered(pet);
      state = state.copyWith(
        step: BirdRegistrationStep.done,
        saving: false,
        registered: pet,
      );
    } catch (_) {
      state = state.copyWith(saving: false);
      rethrow;
    } finally {
      link.close();
    }
  }
}

final birdRegistrationViewModelProvider = NotifierProvider.autoDispose<
    BirdRegistrationViewModel,
    BirdRegistrationState>(BirdRegistrationViewModel.new);

/// 지금 앱 언어의 품종 목록.
final breedListProvider =
    FutureProvider.autoDispose<List<BreedStandard>>((ref) {
  ref.watch(localeNotifierProvider);
  return ref.read(breedRepositoryProvider).getBreeds();
});

/// 검색어에 맞는 품종. 검색어가 없으면 자주 찾는 종만 정해진 순서로 준다.
/// 띄어쓰기와 대소문자는 보지 않는다.
List<BreedStandard> searchBreeds(List<BreedStandard> breeds, String query) {
  final needle = _searchKey(query);
  if (needle.isEmpty) {
    final popular = breeds.where((b) => b.popularRank != null).toList()
      ..sort((a, b) => a.popularRank!.compareTo(b.popularRank!));
    return popular.isEmpty ? breeds : popular;
  }
  return [
    for (final breed in breeds)
      if ([breed.displayName, ...breed.searchNames]
          .any((name) => _searchKey(name).contains(needle)))
        breed,
  ];
}

/// [query]와 이름이 똑같은 품종이 있는지.
bool hasExactBreed(List<BreedStandard> breeds, String query) {
  final key = _searchKey(query);
  return breeds.any(
    (b) => [b.baseName, ...b.searchNames].any((n) => _searchKey(n) == key),
  );
}

String _searchKey(String text) =>
    text.toLowerCase().replaceAll(RegExp(r'\s'), '');
