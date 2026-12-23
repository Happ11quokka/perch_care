import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:perch_care/src/models/breed_standard.dart';
import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/models/pet_birth.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/pet_repository.dart';
import 'package:perch_care/src/view_models/pet/active_pet_view_model.dart';
import 'package:perch_care/src/view_models/pet/bird_registration_view_model.dart';
import 'package:perch_care/src/view_models/pet/pet_list_view_model.dart';

class MockPetRepository extends Mock implements PetRepository {}

final _saved = Pet(
  id: 'new',
  userId: 'user-1',
  name: '망고',
  species: 'bird',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

final _now = DateTime.now();
final _today = DateTime(_now.year, _now.month, _now.day);

DateTime _yearsAgo(int years) =>
    DateTime(_today.year - years, _today.month, _today.day);

BreedStandard _breed(
  String id,
  String name, {
  List<String> search = const [],
  int? rank,
  String? variant,
}) =>
    BreedStandard(
      id: id,
      displayName: name,
      speciesCategory: 'parrot',
      breedVariant: variant,
      weightMinG: 1,
      weightIdealMinG: 2,
      weightIdealMaxG: 3,
      weightMaxG: 4,
      searchNames: search,
      popularRank: rank,
    );

void main() {
  late MockPetRepository repo;
  late ProviderContainer container;
  late List<Map<Symbol, dynamic>> requests;
  late Future<Pet> Function() respond;

  setUpAll(() => registerFallbackValue(_saved));

  setUp(() {
    repo = MockPetRepository();
    requests = [];
    respond = () async => _saved;
    when(
      () => repo.createPet(
        id: any(named: 'id'),
        name: any(named: 'name'),
        species: any(named: 'species'),
        breed: any(named: 'breed'),
        breedId: any(named: 'breedId'),
        birth: any(named: 'birth'),
        gender: any(named: 'gender'),
        adoptionDate: any(named: 'adoptionDate'),
      ),
    ).thenAnswer((call) {
      requests.add(call.namedArguments);
      return respond();
    });
    when(() => repo.upsertLocalCache(any())).thenAnswer((_) async {});
    when(() => repo.getMyPets()).thenAnswer((_) async => [_saved]);
    when(() => repo.getActivePet()).thenAnswer((_) async => _saved);
    container = ProviderContainer(
      overrides: [petRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    container.listen(birdRegistrationViewModelProvider, (_, _) {});
  });

  BirdRegistrationViewModel viewModel() =>
      container.read(birdRegistrationViewModelProvider.notifier);
  BirdRegistrationState state() =>
      container.read(birdRegistrationViewModelProvider);

  Future<void> toBirth({SpeciesAnswer species = const UnknownSpecies()}) async {
    viewModel().setName(' 망고 ');
    await viewModel().next();
    viewModel().selectSpecies(species);
    await viewModel().next();
  }

  Future<void> toGender({
    SpeciesAnswer species = const UnknownSpecies(),
  }) async {
    await toBirth(species: species);
    viewModel().setBirthday(PetBirth.month(2025, 8));
    await viewModel().next();
  }

  Object? sent(String field) => requests.single[Symbol(field)];

  test('답을 못 받아 다시 보내면 같은 새로 보낸다', () async {
    await toGender();
    respond = () async => throw Exception('timeout');
    await expectLater(viewModel().skipGender(), throwsException);
    respond = () async => _saved;
    await viewModel().skipGender();
    final ids = {for (final r in requests) r[#id]};
    expect(requests, hasLength(2));
    expect(ids.single, hasLength(36));
  });

  test('답해야 다음 단계로 간다', () async {
    expect(state().canContinue, isFalse);
    viewModel().setName('   ');
    await viewModel().next();
    expect(state().step, BirdRegistrationStep.name);

    viewModel().setName('망고');
    await viewModel().next();
    expect(state().step, BirdRegistrationStep.species);
    expect(state().canContinue, isFalse);

    viewModel().selectSpecies(const UnknownSpecies());
    await viewModel().next();
    expect(state().step, BirdRegistrationStep.birth);
    expect(state().canContinue, isFalse);

    viewModel().setBirthday(PetBirth.month(2025, 8));
    await viewModel().next();
    expect(state().step, BirdRegistrationStep.gender);
    expect(state().canContinue, isFalse);
    expect(requests, isEmpty);
  });

  test('고른 종·연월·가족이 된 날·성별을 저장하고 끝난다', () async {
    await toBirth(species: const KnownBreed('breed-1', '왕관앵무'));
    viewModel()
      ..setBirthday(PetBirth.month(2025, 8))
      ..setAdoptionDate(DateTime(2025, 10, 3));
    await viewModel().next();
    viewModel().selectGender('female');
    await viewModel().next();

    expect(sent('name'), '망고');
    expect(sent('species'), 'bird');
    expect(sent('breed'), '왕관앵무');
    expect(sent('breedId'), 'breed-1');
    expect(sent('birth'), PetBirth.month(2025, 8));
    expect(sent('adoptionDate'), DateTime(2025, 10, 3));
    expect(sent('gender'), 'female');
    expect(state().step, BirdRegistrationStep.done);
    expect(state().registered, _saved);
  });

  test('종을 모르거나 성별을 건너뛰어도 등록된다', () async {
    await toGender();
    await viewModel().skipGender();

    expect(sent('species'), 'bird');
    expect(sent('breed'), isNull);
    expect(sent('breedId'), isNull);
    expect(sent('gender'), isNull);
    expect(sent('adoptionDate'), isNull);
    expect(state().step, BirdRegistrationStep.done);
  });

  test('표에 없는 종은 적은 이름을 남긴다', () async {
    await toGender(species: const TypedSpecies('금강앵무'));
    await viewModel().skipGender();
    expect(sent('species'), '금강앵무');
    expect(sent('breed'), '금강앵무');
    expect(sent('breedId'), isNull);
  });

  test('생일을 모르면 대략적인 나이를 태어났을 수 있는 기간으로 저장한다', () async {
    await toBirth();
    viewModel()
      ..setBirthday(PetBirth.month(2025, 8))
      ..useRoughAge(true);
    expect(state().canContinue, isFalse, reason: '아직 나이를 고르지 않았다');

    viewModel().selectRoughAge(ApproximateAge.oneToThree);
    await viewModel().next();
    await viewModel().skipGender();

    final birth = sent('birth')! as PetBirth;
    expect(birth.precision, BirthPrecision.approximate);
    expect(birth.earliest, _yearsAgo(3));
    expect(birth.latest, _yearsAgo(1));
  });

  test('대략적인 나이에서 돌아오면 먼저 고른 생일을 쓴다', () async {
    await toBirth();
    viewModel()
      ..setBirthday(PetBirth.month(2025, 8))
      ..useRoughAge(true)
      ..selectRoughAge(ApproximateAge.threeOrMore);
    expect(viewModel().back(), isTrue);
    expect(state().step, BirdRegistrationStep.birth);
    expect(state().birth, PetBirth.month(2025, 8));
  });

  test('태어나기 전에 가족이 되었다고 하면 넘어가지 않는다', () async {
    await toBirth();
    viewModel()
      ..setAdoptionDate(_yearsAgo(2))
      ..useRoughAge(true)
      ..selectRoughAge(ApproximateAge.underOne);
    expect(state().adoptedBeforeBirth, isTrue);
    await viewModel().next();
    expect(state().step, BirdRegistrationStep.birth);

    viewModel().selectRoughAge(ApproximateAge.threeOrMore);
    expect(state().canContinue, isTrue);

    viewModel()
      ..selectRoughAge(ApproximateAge.underOne)
      ..setAdoptionDate(null);
    expect(state().canContinue, isTrue);
  });

  test('뒤로 가도 답이 남고, 첫 단계에서는 나간다', () async {
    await toGender();
    expect(viewModel().back(), isTrue);
    expect(viewModel().back(), isTrue);
    expect(viewModel().back(), isTrue);
    expect(state().step, BirdRegistrationStep.name);
    expect(state().name, ' 망고 ');
    expect(state().species, isA<UnknownSpecies>());
    expect(state().birthday, isNotNull);
    expect(viewModel().back(), isFalse);
  });

  test('저장에 실패하면 그 단계에 남아 다시 시도할 수 있다', () async {
    await toGender();
    respond = () async => throw TimeoutException('offline');
    await expectLater(
      viewModel().skipGender(),
      throwsA(isA<TimeoutException>()),
    );
    expect(state().step, BirdRegistrationStep.gender);
    expect(state().saving, isFalse);

    respond = () async => _saved;
    await viewModel().skipGender();
    expect(state().step, BirdRegistrationStep.done);
  });

  test('저장하는 동안 두 번 눌러도 한 번만 등록하고 뒤로 가지 않는다', () async {
    await toGender();
    final response = Completer<Pet>();
    respond = () => response.future;
    viewModel().selectGender('male');
    final first = viewModel().next();
    await viewModel().next();
    await viewModel().skipGender();
    expect(viewModel().back(), isTrue);
    expect(state().step, BirdRegistrationStep.gender);
    response.complete(_saved);
    await first;
    expect(requests, hasLength(1));
  });

  test('서버에 등록됐으면 로컬 저장이 실패해도 완료로 본다', () async {
    await toGender();
    when(() => repo.upsertLocalCache(any())).thenThrow(Exception('disk'));
    await viewModel().skipGender();
    expect(state().step, BirdRegistrationStep.done);
  });

  test('등록하면 새 목록과 활성 새를 다시 읽는다', () async {
    await container.read(petListViewModelProvider.future);
    await container.read(activePetViewModelProvider.future);
    await toGender();
    await viewModel().skipGender();
    await container.read(petListViewModelProvider.future);
    await container.read(activePetViewModelProvider.future);
    verify(() => repo.getMyPets()).called(2);
    verify(() => repo.getActivePet()).called(2);
  });

  test('다른 새로 바꾸는 요청이 가는 중에 등록해도 등록한 새로 끝난다', () async {
    Pet other(String id) => Pet(
          id: id,
          userId: 'user-1',
          name: id,
          species: 'bird',
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        );
    var onServer = other('p1');
    when(() => repo.getActivePet(forceRefresh: any(named: 'forceRefresh')))
        .thenAnswer((_) async => onServer);
    when(() => repo.getMyPets())
        .thenAnswer((_) async => [other('p1'), other('p2'), _saved]);
    final arrived = Completer<void>();
    when(() => repo.setActivePet(any())).thenAnswer((call) async {
      final id = call.positionalArguments.single as String;
      if (id == 'p2') await arrived.future;
      onServer = id == 'new' ? _saved : other(id);
    });
    await container.read(petListViewModelProvider.future);
    await container.read(activePetViewModelProvider.future);
    final switching =
        container.read(activePetViewModelProvider.notifier).switchPet('p2');

    await toGender();
    onServer = _saved;
    await viewModel().skipGender();
    arrived.complete();
    await switching;

    expect(onServer, _saved);
    expect(container.read(activePetViewModelProvider).valueOrNull, _saved);
  });

  group('종 검색', () {
    final breeds = [
      _breed('grey', '아프리칸그레이', search: ['African Grey']),
      _breed('conure', '녹색볼코뉴어', search: ['그린칙 코뉴어'], rank: 2),
      _breed('budgie', '사랑앵무 (standard)',
          search: ['사랑앵무'], rank: 1, variant: 'standard'),
    ];
    List<String> ids(String query) =>
        [for (final b in searchBreeds(breeds, query)) b.id];

    test('검색 전에는 자주 찾는 종만 순서대로 보인다', () {
      expect(ids('  '), ['budgie', 'conure']);
    });

    test('흔히 부르는 이름과 다른 언어로도 찾는다', () {
      expect(ids('그린칙코뉴어'), ['conure']);
      expect(ids('african'), ['grey']);
      expect(ids('금강앵무'), isEmpty);
    });

    test('이름이 똑같은 종이 있으면 직접 적지 않아도 된다', () {
      expect(hasExactBreed(breeds, '사랑앵무'), isTrue);
      expect(hasExactBreed(breeds, '앵무'), isFalse);
    });
  });
}
