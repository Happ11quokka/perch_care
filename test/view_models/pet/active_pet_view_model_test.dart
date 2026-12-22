import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:perch_care/src/models/pet.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/pet_repository.dart';
import 'package:perch_care/src/view_models/pet/active_pet_view_model.dart';
import 'package:perch_care/src/view_models/pet/pet_list_view_model.dart';

class MockPetRepository extends Mock implements PetRepository {}

Pet _pet(String id, {String name = 'Test'}) => Pet(
      id: id,
      userId: 'user-1',
      name: name,
      species: 'bird',
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );

/// Mock Repository를 주입한 ProviderContainer를 반환 (테스트 종료 시 자동 dispose).
ProviderContainer _container(PetRepository repo) {
  final container = ProviderContainer(overrides: [
    petRepositoryProvider.overrideWithValue(repo),
  ]);
  addTearDown(container.dispose);
  return container;
}

void main() {
  setUpAll(() => registerFallbackValue(_pet('p')));

  late MockPetRepository repo;

  setUp(() {
    repo = MockPetRepository();
  });

  group('ActivePetViewModel', () {
    test('build()는 Repository.getActivePet()을 호출하고 결과를 노출한다', () async {
      when(() => repo.getActivePet(forceRefresh: false))
          .thenAnswer((_) async => _pet('p1'));

      final container = _container(repo);
      final pet = await container.read(activePetViewModelProvider.future);

      expect(pet?.id, 'p1');
      verify(() => repo.getActivePet(forceRefresh: false)).called(1);
    });

    // 기록 탭 펫 전환 버그(2026-07) 회귀 테스트:
    // 선택기 탭 경로는 반드시 이 switchPet을 경유해야 하며,
    // 영속화(setActivePet) → forceRefresh 재조회 → provider 상태 갱신 순서를 보장한다.
    test('switchPet()은 setActivePet 영속화 후 forceRefresh 재조회로 상태를 갱신한다',
        () async {
      when(() => repo.getActivePet(forceRefresh: false))
          .thenAnswer((_) async => _pet('p1'));
      when(() => repo.getMyPets())
          .thenAnswer((_) async => [_pet('p1'), _pet('p2', name: 'Second')]);
      when(() => repo.getLocalPets())
          .thenAnswer((_) async => [_pet('p1'), _pet('p2', name: 'Second')]);
      when(() => repo.setActivePet('p2')).thenAnswer((_) async {});
      when(() => repo.getActivePet(forceRefresh: true))
          .thenAnswer((_) async => _pet('p2', name: 'Second'));

      final container = _container(repo);
      await container.read(activePetViewModelProvider.future); // 초기 로드 p1

      await container
          .read(activePetViewModelProvider.notifier)
          .switchPet('p2');

      final pet = container.read(activePetViewModelProvider).valueOrNull;
      expect(pet?.id, 'p2');
      verifyInOrder([
        () => repo.setActivePet('p2'),
        () => repo.getActivePet(forceRefresh: true),
      ]);
    });

    // 낙관적 업데이트(2026-07 성능 개선) 회귀 테스트:
    // 서버 왕복이 끝나기 전에 로컬 데이터 기반으로 상태가 즉시 전환되어야 한다.
    test('switchPet()은 서버 응답 전에 상태를 타겟 펫으로 즉시 전환한다(낙관적 업데이트)',
        () async {
      when(() => repo.getActivePet(forceRefresh: false))
          .thenAnswer((_) async => _pet('p1'));
      when(() => repo.getMyPets())
          .thenAnswer((_) async => [_pet('p1'), _pet('p2', name: 'Second')]);

      final setActivePetGate = Completer<void>();
      when(() => repo.setActivePet('p2'))
          .thenAnswer((_) => setActivePetGate.future);
      when(() => repo.getActivePet(forceRefresh: true))
          .thenAnswer((_) async => _pet('p2', name: 'Second'));

      final container = _container(repo);
      await container.read(activePetViewModelProvider.future); // 초기 로드 p1
      // 펫 목록 provider를 미리 로드 (프로필 화면 진입 상태 재현)
      await container.read(petListViewModelProvider.future);

      final switching = container
          .read(activePetViewModelProvider.notifier)
          .switchPet('p2');

      // 서버 PUT이 완료되기 전에 이미 상태가 p2
      expect(
        container.read(activePetViewModelProvider).valueOrNull?.id,
        'p2',
        reason: '낙관적 업데이트로 서버 응답 전에 상태가 전환되어야 함',
      );

      setActivePetGate.complete();
      await switching;

      expect(
        container.read(activePetViewModelProvider).valueOrNull?.id,
        'p2',
      );
    });

    test('바꾸는 중에 다른 새를 누르면 마지막에 누른 새로 이어서 바꾼다', () async {
      when(() => repo.getActivePet(forceRefresh: false))
          .thenAnswer((_) async => _pet('p1'));
      when(() => repo.getMyPets())
          .thenAnswer((_) async => [_pet('p1'), _pet('p2'), _pet('p3')]);

      final setActivePetGate = Completer<void>();
      when(() => repo.setActivePet(any()))
          .thenAnswer((_) => setActivePetGate.future);
      when(() => repo.getActivePet(forceRefresh: true))
          .thenAnswer((_) async => _pet('p3'));

      final container = _container(repo);
      await container.read(activePetViewModelProvider.future);
      await container.read(petListViewModelProvider.future);

      final notifier = container.read(activePetViewModelProvider.notifier);
      final first = notifier.switchPet('p2');
      final second = notifier.switchPet('p3');
      expect(container.read(activePetViewModelProvider).valueOrNull?.id, 'p3');

      setActivePetGate.complete();
      await first;
      await second;

      verifyInOrder([
        () => repo.setActivePet('p2'),
        () => repo.setActivePet('p3'),
      ]);
      expect(
        container.read(activePetViewModelProvider).valueOrNull?.id,
        'p3',
      );
    });

    test('이어서 바꾼 새를 서버가 거절하면 서버가 마지막으로 받은 새로 돌아간다', () async {
      when(() => repo.getActivePet(forceRefresh: false))
          .thenAnswer((_) async => _pet('p1'));
      when(() => repo.getMyPets())
          .thenAnswer((_) async => [_pet('p1'), _pet('p2'), _pet('p3')]);
      final gate = Completer<void>();
      when(() => repo.setActivePet('p2')).thenAnswer((_) => gate.future);
      when(() => repo.setActivePet('p3')).thenThrow(Exception('500'));

      final container = _container(repo);
      await container.read(activePetViewModelProvider.future);
      await container.read(petListViewModelProvider.future);
      final notifier = container.read(activePetViewModelProvider.notifier);
      final switching = notifier.switchPet('p2');
      unawaited(notifier.switchPet('p3'));
      gate.complete();
      await switching;

      final state = container.read(activePetViewModelProvider);
      expect((state.hasError, state.valueOrNull?.id), (true, 'p2'));
      // 끝난 뒤에는 다시 고를 수 있다.
      when(() => repo.setActivePet('p3')).thenAnswer((_) async {});
      when(() => repo.getActivePet(forceRefresh: true))
          .thenAnswer((_) async => _pet('p3'));
      await notifier.switchPet('p3');
      expect(container.read(activePetViewModelProvider).valueOrNull?.id, 'p3');
    });

    test('바꾸는 중에 사용자가 바뀌면 앞 사람의 새를 되돌려 놓지 않는다', () async {
      when(() => repo.getActivePet(forceRefresh: false))
          .thenAnswer((_) async => _pet('p1'));
      when(() => repo.getMyPets())
          .thenAnswer((_) async => [_pet('p1'), _pet('p2')]);
      final gate = Completer<void>();
      when(() => repo.setActivePet('p2')).thenAnswer((_) => gate.future);

      final container = _container(repo);
      await container.read(activePetViewModelProvider.future);
      await container.read(petListViewModelProvider.future);
      final notifier = container.read(activePetViewModelProvider.notifier);
      final switching = notifier.switchPet('p2');

      when(() => repo.getActivePet(forceRefresh: false))
          .thenAnswer((_) async => _pet('n1'));
      notifier.forget();
      await container.read(activePetViewModelProvider.future);
      gate.completeError(Exception('401'));
      await switching;

      final state = container.read(activePetViewModelProvider);
      expect((state.hasError, state.valueOrNull?.id), (false, 'n1'));
    });

    test('switchPet() 동일 펫 재선택은 서버 호출 없이 무시된다', () async {
      when(() => repo.getActivePet(forceRefresh: false))
          .thenAnswer((_) async => _pet('p1'));

      final container = _container(repo);
      await container.read(activePetViewModelProvider.future);

      await container
          .read(activePetViewModelProvider.notifier)
          .switchPet('p1');

      verifyNever(() => repo.setActivePet(any()));
      verifyNever(() => repo.getActivePet(forceRefresh: true));
    });

    test('switchPet() 연결이 끊겨도 바꾼 펫에 머물고 기기에 남긴다', () async {
      when(() => repo.getActivePet(forceRefresh: false))
          .thenAnswer((_) async => _pet('p1'));
      when(() => repo.getMyPets())
          .thenAnswer((_) async => [_pet('p1'), _pet('p2')]);
      when(() => repo.setActivePet('p2'))
          .thenThrow(ActivePetNotSent());
      when(() => repo.upsertLocalCache(any())).thenAnswer((_) async {});

      final container = _container(repo);
      await container.read(activePetViewModelProvider.future);
      await container.read(petListViewModelProvider.future);
      await container
          .read(activePetViewModelProvider.notifier)
          .switchPet('p2');

      final state = container.read(activePetViewModelProvider);
      expect((state.hasError, state.valueOrNull?.id), (false, 'p2'));
      final cached =
          verify(() => repo.upsertLocalCache(captureAny())).captured.single;
      expect((cached as Pet).id, 'p2');

      // 새 정보를 고치는 등으로 다시 읽어도, 서버가 모르는 이 새를 지킨다.
      when(() => repo.getActivePet(forceRefresh: true))
          .thenAnswer((_) async => _pet('p1'));
      when(() => repo.getMyPets(forceRefresh: true))
          .thenAnswer((_) async => [_pet('p1'), _pet('p2', name: '새 이름')]);
      await container.read(activePetViewModelProvider.notifier).refresh();
      expect(
        container.read(activePetViewModelProvider).valueOrNull?.name,
        '새 이름',
      );
    });

    test('switchPet() 실패 시 AsyncError 상태로 전파되고 이전 펫으로 롤백된다', () async {
      when(() => repo.getActivePet(forceRefresh: false))
          .thenAnswer((_) async => _pet('p1'));
      when(() => repo.getMyPets())
          .thenAnswer((_) async => [_pet('p1'), _pet('p2')]);
      when(() => repo.setActivePet('p2'))
          .thenThrow(Exception('network error'));

      final container = _container(repo);
      await container.read(activePetViewModelProvider.future);
      await container.read(petListViewModelProvider.future);

      await container
          .read(activePetViewModelProvider.notifier)
          .switchPet('p2');

      final state = container.read(activePetViewModelProvider);
      expect(state.hasError, isTrue);
      expect(state.valueOrNull?.id, 'p1',
          reason: '실패 시 낙관적 상태가 이전 펫으로 롤백되어야 함');
    });

    test('switchPet() 확정 재조회가 다른 펫을 반환하면(스테일 캐시 폴백) 낙관적 상태를 유지한다',
        () async {
      when(() => repo.getActivePet(forceRefresh: false))
          .thenAnswer((_) async => _pet('p1'));
      when(() => repo.getMyPets())
          .thenAnswer((_) async => [_pet('p1'), _pet('p2')]);
      when(() => repo.setActivePet('p2')).thenAnswer((_) async {});
      // PUT은 성공했지만 확정 GET이 오프라인 폴백으로 이전 펫을 반환하는 상황
      when(() => repo.getActivePet(forceRefresh: true))
          .thenAnswer((_) async => _pet('p1'));

      final container = _container(repo);
      await container.read(activePetViewModelProvider.future);
      await container.read(petListViewModelProvider.future);

      await container
          .read(activePetViewModelProvider.notifier)
          .switchPet('p2');

      expect(
        container.read(activePetViewModelProvider).valueOrNull?.id,
        'p2',
        reason: '서버 PUT이 성공했으므로 낙관적 상태가 유지되어야 함',
      );
    });

    group('deletePet', () {
      late ProviderContainer container;

      Future<void> delete(String id, {required List<Pet>? remaining}) async {
        when(() => repo.getActivePet(forceRefresh: false))
            .thenAnswer((_) async => _pet('p1'));
        when(() => repo.deletePet(any())).thenAnswer((_) async {});
        when(() => repo.removeLocalCache(any())).thenAnswer((_) async {});
        when(() => repo.upsertLocalCache(any())).thenAnswer((_) async {});
        when(() => repo.getMyPets(forceRefresh: any(named: 'forceRefresh')))
            .thenAnswer((_) async => remaining ?? (throw Exception('network')));
        when(() => repo.getLocalPets()).thenAnswer((_) async => [_pet('p4')]);
        container = _container(repo);
        await container.read(activePetViewModelProvider.future);
        await container.read(activePetViewModelProvider.notifier).deletePet(id);
      }

      String? active() =>
          container.read(activePetViewModelProvider).valueOrNull?.id;

      test('보던 새를 지우면 서버가 활성으로 바꾼 새로 간다', () async {
        await delete(
          'p1',
          remaining: [_pet('p2').copyWith(isActive: false), _pet('p3')],
        );
        verify(() => repo.deletePet('p1')).called(1);
        verify(() => repo.removeLocalCache('p1')).called(1);
        expect(active(), 'p3');
        // 서버가 이미 바꿨으므로 다시 부탁하지 않는다.
        verifyNever(() => repo.setActivePet(any()));
      });

      test('보고 있지 않은 새를 지우면 보던 새 그대로다', () async {
        await delete('p2', remaining: [_pet('p3'), _pet('p1')]);
        verify(() => repo.removeLocalCache('p2')).called(1);
        expect(active(), 'p1');
      });

      test('마지막 새를 지우면 보는 새가 없다', () async {
        await delete('p1', remaining: []);
        expect(container.read(activePetViewModelProvider).hasValue, isTrue);
        expect(active(), isNull);
      });

      test('지운 뒤 목록을 받지 못하면 기기에 있는 새로 간다', () async {
        await delete('p1', remaining: null);
        expect(active(), 'p4');
      });

      test('목록을 받지 못해도 보고 있던 목록의 다른 새로 간다', () async {
        when(() => repo.getActivePet(forceRefresh: false))
            .thenAnswer((_) async => _pet('p1'));
        when(() => repo.getMyPets())
            .thenAnswer((_) async => [_pet('p1'), _pet('p2')]);
        when(() => repo.getMyPets(forceRefresh: true))
            .thenThrow(Exception('network'));
        when(() => repo.deletePet(any())).thenAnswer((_) async {});
        when(() => repo.removeLocalCache(any())).thenAnswer((_) async {});
        when(() => repo.upsertLocalCache(any())).thenAnswer((_) async {});
        when(() => repo.getLocalPets()).thenAnswer((_) async => const []);
        container = _container(repo);
        await container.read(activePetViewModelProvider.future);
        await container.read(petListViewModelProvider.future);
        await container.read(activePetViewModelProvider.notifier).deletePet('p1');
        expect(active(), 'p2');
      });

      test('서버가 지우지 못하면 아무것도 바뀌지 않는다', () async {
        when(() => repo.getActivePet(forceRefresh: false))
            .thenAnswer((_) async => _pet('p1'));
        when(() => repo.deletePet(any())).thenThrow(Exception('offline'));
        container = _container(repo);
        await container.read(activePetViewModelProvider.future);
        await expectLater(
          container.read(activePetViewModelProvider.notifier).deletePet('p1'),
          throwsException,
        );
        expect(active(), 'p1');
        verifyNever(() => repo.removeLocalCache(any()));
      });
    });
  });
}
