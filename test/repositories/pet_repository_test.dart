import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:perch_care/src/repositories/pet_repository.dart';
import 'package:perch_care/src/services/pet/pet_service.dart';
import 'package:perch_care/src/services/sync/sync_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Pets extends Mock implements PetService {}

class _Sync extends Mock implements SyncService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('새를 지우기 전에 못 보낸 체중을 보내 연속 기록에 남긴다', () async {
    SharedPreferences.setMockInitialValues({});
    final service = _Pets();
    final sync = _Sync();
    when(() => service.deletePet(any())).thenAnswer((_) async {});
    when(sync.processQueue).thenAnswer((_) async {});
    when(() => sync.getPendingItems(any(), any())).thenReturn([]);
    final repo = PetRepositoryImpl(service: service, sync: sync);

    await repo.deletePet('p1');
    verifyNever(sync.processQueue);

    when(
      () => sync.getPendingItems(SyncService.weightMeasurementType, 'p2'),
    ).thenReturn([
      SyncItem(
        type: SyncService.weightMeasurementType,
        petId: 'p2',
        date: '2026-12-09',
        entityId: 'w1',
        payload: const {},
      ),
    ]);
    await repo.deletePet('p2');
    verifyInOrder([sync.processQueue, () => service.deletePet('p2')]);
  });
}
